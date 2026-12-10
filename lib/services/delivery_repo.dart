import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../util/money.dart';
import 'bill_repo.dart';
import 'db.dart';
import 'log_service.dart';
import 'partner_farm_repo.dart';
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
    num otherLitres = 0,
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
      // If any of that day was his and it had been priced, his account
      // says so. The day has gone, so the line goes with it — struck
      // through rather than erased.
      if ((before?.otherLitres ?? 0) > 0) {
        await PartnerFarmRepo.forKhaataDay(
          actor,
          deliveryId: id,
          date: date,
          buyerName: account.name,
          litres: 0,
          rate: 0,
        );
      }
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
      // How many of them are the other farm's, inside the day's litres and
      // never more than them. Written every time, zero included, so
      // correcting a day back down to none of his clears the old figure
      // rather than leaving it standing.
      'otherLitres': otherLitres <= 0
          ? 0
          : (otherLitres > litres ? litres : otherLitres),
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

    // A day the two farms have already settled a rate on, marked again
    // with his litres changed. The rate stands — only whose milk it was
    // has moved — so his line moves with it. On a day with no rate yet
    // there is nothing to write, and [setRateOver] will write it when
    // the rate comes.
    final rateOnIt = before?.rate ?? 0;
    if (rateOnIt > 0 && (otherLitres > 0 || (before?.otherLitres ?? 0) > 0)) {
      await PartnerFarmRepo.forKhaataDay(
        actor,
        deliveryId: id,
        date: date,
        buyerName: account.name,
        litres: otherLitres > litres ? litres : otherLitres,
        rate: rateOnIt,
      );
    }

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

    // And the other farm's part of these days, now that there is a figure
    // to put on it.
    //
    // This is the moment his milk becomes money. The round knew whose
    // litres were whose on the day it went out, but a day of khaata milk
    // is worth nothing until the two of them settle, so until now his
    // account heard nothing about it at all — his milk went to the buyer
    // through the farm's own khaata and never landed anywhere he could
    // read. One line a day, named after the day, so settling the same
    // stretch twice rewrites them instead of writing them again.
    //
    // After the rates, not with them: the days either all take the rate
    // or none of them do, and his account should never carry a figure for
    // a day the batch did not manage to write.
    for (final d in open) {
      try {
        await PartnerFarmRepo.forKhaataDay(
          actor,
          deliveryId: d.id,
          date: d.date,
          buyerName: d.customerName,
          litres: d.otherLitres,
          rate: rate,
        );
      } catch (_) {
        // The rate is on the days, which is what the farm asked for. A
        // line of his that did not land is put right by settling the
        // stretch again, and leaving the rate half-written to chase it
        // would be the worse of the two.
      }
    }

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

  /// Correcting a day of the round: its litres, or the day it belongs to.
  ///
  /// The farm walked into this one straight away — "mene entry kr di per
  /// date select krna bhool gaya". A day of milk could be marked and never
  /// touched again, and the one thing most likely to be wrong about it was
  /// the only thing nothing could change: which day it was.
  ///
  /// Moving it is a delete and a write, because the day *is* the id — one
  /// record a customer a milking a day, which is what stops two phones
  /// billing the same milk twice. Everything else on it comes across
  /// unchanged, the rate included: moving a day to the right date is not
  /// agreeing a new price for it.
  ///
  /// Never a day already on a bill. The customer has been asked for that
  /// figure and may be holding a paper with it on; a day that moved or
  /// changed its litres underneath a bill would leave the farm's copy and
  /// his saying different things, with the farm the one that changed.
  static Future<void> correct(
    Actor actor,
    Delivery day, {
    num? litres,
    DateTime? date,
  }) async {
    if (day.isBilled) {
      throw StateError(
        'That day is already on a bill, so it cannot be changed here. '
        'Correct the bill instead.',
      );
    }

    final toLitres = litres ?? day.litres;
    if (toLitres <= 0) throw StateError('How many litres?');

    final on = date == null
        ? day.date
        : DateTime(date.year, date.month, date.day);
    if (on.isAfter(DateTime.now())) {
      throw StateError('The round cannot be walked in advance.');
    }

    final moved = Delivery.dayKey(on) != Delivery.dayKey(day.date);
    if (!moved && toLitres == day.litres) return;

    if (moved) {
      // The same milk, on the day it actually went out.
      final to = Delivery.idFor(day.customerId, on, day.shift);
      await Db.deliveries.doc(to).set({
        'customerId': day.customerId,
        'customerName': day.customerName,
        'date': Timestamp.fromDate(on),
        'monthId': monthIdOf(on),
        'litres': toLitres,
        // Whose milk it was does not change because the date was typed
        // wrong. Left out, the other farm's litres fell off the day the
        // moment somebody put its date right.
        'otherLitres': day.otherLitres > toLitres ? toLitres : day.otherLitres,
        if (day.rateAgreed) 'rate': day.rate,
        'slot': day.slot,
        if (day.shift != null) 'shift': day.shift,
        'deliveredBy': actor.uid,
        'deliveredByName': day.deliveredByName,
        'billed': false,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await Db.deliveries.doc(day.id).delete();
    } else {
      await Db.deliveries.doc(day.id).update({'litres': toLitres});
    }

    // And his part of it follows the milk too, where the day has a rate
    // on it already. A day with no rate yet has nothing on his account to
    // move.
    if (day.rateAgreed && day.otherLitres > 0) {
      final his = day.otherLitres > toLitres ? toLitres : day.otherLitres;
      if (moved) {
        final to = Delivery.idFor(day.customerId, on, day.shift);
        await PartnerFarmRepo.forKhaataDay(
          actor,
          deliveryId: day.id,
          date: day.date,
          buyerName: day.customerName,
          litres: 0,
          rate: 0,
        );
        await PartnerFarmRepo.forKhaataDay(
          actor,
          deliveryId: to,
          date: on,
          buyerName: day.customerName,
          litres: his,
          rate: day.rate,
        );
      } else {
        await PartnerFarmRepo.forKhaataDay(
          actor,
          deliveryId: day.id,
          date: on,
          buyerName: day.customerName,
          litres: his,
          rate: day.rate,
        );
      }
    }

    // The round's own tally follows the milk: off the day it was on, onto
    // the day it turned out to be.
    if (moved) {
      await RiderRepo.countDelivery(
        actor,
        dayKey: dayKeyOf(day.date),
        litres: -day.litres,
      );
      await RiderRepo.countDelivery(
        actor,
        dayKey: dayKeyOf(on),
        litres: toLitres,
      );
    } else if (toLitres != day.litres) {
      await RiderRepo.countDelivery(
        actor,
        dayKey: dayKeyOf(day.date),
        litres: toLitres - day.litres,
      );
    }

    await Log.write(
      actor,
      LogKind.udhaar,
      'corrected ${day.customerName} — '
      '${qty(day.litres)} L on ${fmtDate(day.date)} becomes '
      '${qty(toLitres)} L on ${fmtDate(on)}',
      refType: 'delivery',
      refId: moved ? Delivery.idFor(day.customerId, on, day.shift) : day.id,
    );
  }

  /// Taking a day off the round altogether.
  ///
  /// The master's, because it is milk leaving the books: a day removed is
  /// milk the customer will never be asked to pay for. Whoever marked it
  /// can correct it; only the master can say it never happened.
  ///
  /// A day on a bill stays — the customer has already been asked for it.
  static Future<void> remove(Actor actor, Delivery day) async {
    if (day.isBilled) {
      throw StateError(
        'That day is already on a bill, so it cannot be taken off here. '
        'Correct the bill instead.',
      );
    }

    await Db.deliveries.doc(day.id).delete();
    // Milk that never happened was never his either.
    if (day.otherLitres > 0) {
      await PartnerFarmRepo.forKhaataDay(
        actor,
        deliveryId: day.id,
        date: day.date,
        buyerName: day.customerName,
        litres: 0,
        rate: 0,
      );
    }
    await RiderRepo.countDelivery(
      actor,
      dayKey: dayKeyOf(day.date),
      litres: -day.litres,
    );

    await Log.write(
      actor,
      LogKind.udhaar,
      'took ${qty(day.litres)} L off ${day.customerName}\'s round — '
      '${fmtDate(day.date)}${day.shift == null ? '' : ' (${day.shift})'}',
      refType: 'delivery',
      refId: day.id,
    );
  }
}
