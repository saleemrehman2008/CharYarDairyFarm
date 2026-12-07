import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../util/money.dart';
import 'bill_repo.dart';
import 'db.dart';
import 'log_service.dart';
import 'rider_repo.dart';

/// The daily milk round.
///
/// One record per customer per milking, keyed by all three, so the same
/// milking marked twice from two phones settles on one answer instead of
/// billing the milk twice — and morning and evening stay two lots of milk,
/// because that is what they are.
class DeliveryRepo {
  DeliveryRepo._();

  /// Records one milking's milk for one khaata customer. Passing zero
  /// litres removes it — that is how a missed delivery is undone.
  ///
  /// [shift] is the milking: "morning" or "evening". Left out, this marks
  /// the day the way the round did before it counted milkings, which is
  /// what an old record already on the books is.
  static Future<void> mark(
    Actor actor,
    UdhaarAccount account, {
    required num litres,
    required DateTime date,
    String? shift,
  }) async {
    final id = Delivery.idFor(account.uid, date, shift);

    // What was already marked, so a correction moves the tally by the
    // difference rather than counting the milk twice.
    Delivery? before;
    try {
      final snap = await Db.deliveries.doc(id).get();
      if (snap.exists) before = Delivery.fromDoc(snap);
    } catch (_) {
      // Nothing there, or unreadable — treat it as a first mark.
    }

    if (litres <= 0) {
      // A day already on a bill cannot be cleared from here. The customer
      // has been asked for that milk and his khaata carries it; taking the
      // day away would leave both standing with nothing behind them.
      if (before != null && before.isBilled) {
        throw StateError(
          'That day is already on a bill, so it cannot be cleared here. '
          'Correct the bill instead.',
        );
      }
      await Db.deliveries.doc(id).delete();
      await RiderRepo.countDelivery(
        actor,
        dayKey: dayKeyOf(date),
        litres: -(before?.litres ?? 0),
      );
      await Log.write(
        actor,
        LogKind.udhaar,
        'cleared ${account.name}\'s delivery for ${fmtDate(date)}',
        refType: 'delivery',
        refId: id,
      );
      return;
    }

    await Db.deliveries.doc(id).set({
      'customerId': account.uid,
      'customerName': account.name,
      'date': Timestamp.fromDate(date),
      // The customer's month, not the farm's accounting period. Khaata runs
      // on its own calendar and always has: milk is billed at the end of the
      // customer's month whatever the partners are doing about profit, and a
      // household must never get an extra bill because the founders settled
      // up on the 14th.
      'monthId': monthIdOf(date),
      'litres': litres,
      // No rate. Milk goes out before anybody has agreed what it is
      // worth — that is settled every ten days, afterwards — and a day
      // stamped with the standing rate would be the app putting a figure
      // on the books that nobody said. [setRateOver] writes the agreed
      // one onto these days when the two of them settle, and until then
      // the day is worth nothing on paper, which is the truth.
      'slot': account.slot,
      if (shift != null && shift.isNotEmpty) 'shift': shift,
      'deliveredBy': actor.uid,
      'deliveredByName': actor.name,
      'billed': false,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // The milk leaves the van whoever marks it, so the day's tally follows
    // the delivery rather than waiting to be typed in at the end. Khaata milk
    // is not paid for at the door, so no cash is counted here.
    await RiderRepo.countDelivery(
      actor,
      dayKey: dayKeyOf(date),
      litres: litres - (before?.litres ?? 0),
    );

    await Log.write(
      actor,
      LogKind.udhaar,
      'delivered ${qty(litres)} L to ${account.name}'
      '${shift == null ? '' : ' ($shift)'}',
      refType: 'delivery',
      refId: id,
    );

    // The last can of the month. Bill this customer there and then, so they
    // know what they owe the same evening instead of waiting on somebody to
    // remember. Anyone missed tonight is picked up by the 11 o'clock run.
    if (isLastDayOfMonth(date)) {
      try {
        await BillRepo.raiseForCustomer(
          actor,
          account: account,
          monthId: monthIdOf(date),
        );
      } catch (_) {
        // The milk is recorded, which is the part that matters. The bill is
        // raised by the next run either way.
      }
    }
  }

  /// What a customer has taken so far in one month.
  static num litresIn(List<Delivery> deliveries, String customerId) =>
      deliveries
          .where((d) => d.customerId == customerId)
          .fold<num>(0, (a, d) => a + d.litres);

  static num amountIn(List<Delivery> deliveries, String customerId) =>
      deliveries
          .where((d) => d.customerId == customerId)
          .fold<num>(0, (a, d) => a + d.amount);

  /// Settling on a rate for days that have already gone out.
  ///
  /// The farm's own way of trading, and the app had no answer for it. Milk
  /// goes every morning and evening at whatever rate stands; every ten days
  /// the two of them add up the litres and agree what it was worth, and
  /// *that* is the rate those ten days are paid at. Until now the rate was
  /// fixed the moment the milk left, and the only way to put it right was
  /// to open ten days one at a time.
  ///
  /// So: hand it the days and the rate, and each one is written again at
  /// that rate. What it comes to changes with it, because the litres have
  /// not moved — only what a litre was worth.
  ///
  /// **Only days nobody has been billed for.** A day already on a bill has
  /// been asked for, and in a customer's hand there may be a paper with
  /// that figure on it. Re-rating it behind him would make the farm's copy
  /// and his disagree, and the farm would be the one that changed. Those
  /// days are returned untouched and counted, so the page can say so.
  ///
  /// Written in one batch: ten days either all take the new rate or none
  /// of them do. Half a stretch at one rate and half at another is a
  /// conversation nobody can have.
  static Future<({int changed, int billed, num was, num now})> setRateOver(
    Actor actor,
    List<Delivery> days, {
    required num rate,
  }) async {
    if (rate <= 0) throw StateError('What is the rate a litre?');

    final open = days.where((d) => !d.isBilled).toList();
    final billed = days.length - open.length;
    if (open.isEmpty) {
      return (changed: 0, billed: billed, was: 0, now: 0);
    }

    final was = open.fold<num>(0, (a, d) => a + d.amount);
    final now = open.fold<num>(0, (a, d) => a + d.litres * rate);

    final batch = Db.fs.batch();
    for (final d in open) {
      batch.update(Db.deliveries.doc(d.id), {'rate': rate});
    }
    await batch.commit();

    await Log.write(
      actor,
      LogKind.udhaar,
      'set ${open.length} day${open.length == 1 ? '' : 's'} of '
      '"${open.first.customerName}" to ${rs(rate)} / L — '
      '${rs(was)} becomes ${rs(now)}'
      '${billed == 0 ? '' : ', $billed already billed and left alone'}',
      refType: 'udhaar',
      refId: open.first.customerId,
    );

    return (changed: open.length, billed: billed, was: was, now: now);
  }
}
