import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../util/money.dart';
import 'db.dart';
import 'log_service.dart';
import 'txn_repo.dart';

/// The other farm's running account.
///
/// Every line is written here and nowhere else, so there is one list to add up
/// and one place to look when the two farms disagree. Nothing keeps a running
/// total — see [FarmAccount], which works the balance out from the lines every
/// time. A stored total that has drifted from its own lines is the one fault
/// these books cannot survive, and it has already happened once on the cash.
class PartnerFarmRepo {
  PartnerFarmRepo._();

  /// Writes a line somebody typed.
  static Future<String> add(
    Actor actor, {
    required DateTime date,
    required FarmSide side,
    required FarmReason reason,
    required num amount,
    String note = '',
    String buyerName = '',
    String? txnId,
    String? billId,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('An entry needs an amount.');
    }

    final entry = FarmEntry(
      id: '',
      date: date,
      side: side,
      reason: reason,
      amount: amount,
      note: note.trim(),
      txnId: txnId,
      billId: billId,
      buyerName: buyerName.trim(),
      byName: actor.name,
      createdAt: DateTime.now(),
    );

    final ref = await Db.farmEntries.add(entry.toMap());
    await Log.write(
      actor,
      LogKind.transaction,
      '${side.label.toLowerCase()} ${amount.round()} — ${reason.label}',
      refType: 'partnerFarm',
      refId: ref.id,
    );
    return ref.id;
  }

  /// The id this day of the round keeps on his account, for good.
  ///
  /// One line per delivery, named after it, so the same milking can be
  /// re-rated, corrected and re-rated again and his account still carries
  /// one line for it. An auto-id would have given him a fresh line every
  /// time the two farms settled on a rate, which is the one way this
  /// account can quietly double.
  static String khaataLineId(String deliveryId) => 'khaata_$deliveryId';

  /// His part of a day of khaata milk, once a rate has been agreed.
  ///
  /// The round records whose litres were whose on the day — see
  /// [Delivery.otherLitres] — but a day of khaata milk is worth nothing
  /// until the two of them settle on a rate, every ten days, afterwards.
  /// So his account cannot be written on the day: there is no figure to
  /// write. It is written when the rate lands on the days, and rewritten
  /// if that rate is ever settled again.
  ///
  /// Nothing is written while [rate] or [litres] is nothing. A day that
  /// had his milk on it and now has none is struck off rather than erased
  /// — these books do not erase, and a line that vanished is the one thing
  /// neither farm could check afterwards.
  static Future<void> forKhaataDay(
    Actor actor, {
    required String deliveryId,
    required DateTime date,
    required String buyerName,
    required num litres,
    required num rate,
  }) async {
    final id = khaataLineId(deliveryId);
    final ref = Db.farmEntries.doc(id);
    final snap = await ref.get();
    final there = snap.exists;

    if (litres <= 0 || rate <= 0) {
      // Nothing of his on this day. Only an entry that is actually
      // standing needs taking down.
      if (!there || FarmEntry.fromDoc(snap).isDeleted) return;
      await ref.update({
        'isDeleted': true,
        'deletedByName': actor.name,
        'deletedAt': Timestamp.fromDate(DateTime.now()),
      });
      await Log.write(
        actor,
        LogKind.transaction,
        'khaata milk of ${fmtDate(date)} is no longer his — line taken off',
        refType: 'partnerFarm',
        refId: id,
      );
      return;
    }

    final amount = (litres * rate).round();
    final note = '${qty(litres)} L at ${rate.round()}';

    if (there) {
      // Re-rated, or the litres corrected. The line keeps its place and
      // its date and takes the new figure, and comes back if somebody had
      // struck it off before putting the milk back.
      await ref.update({
        'amount': amount,
        'note': note,
        'buyerName': buyerName.trim(),
        'date': Timestamp.fromDate(date),
        'side': FarmSide.weOweHim.id,
        'reason': FarmReason.milkMoney.id,
        'isDeleted': false,
        'deletedByName': null,
        'deletedAt': null,
      });
    } else {
      await ref.set(
        FarmEntry(
          id: id,
          date: date,
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: amount,
          note: note,
          buyerName: buyerName.trim(),
          byName: actor.name,
          createdAt: DateTime.now(),
        ).toMap(),
      );
    }

    await Log.write(
      actor,
      LogKind.transaction,
      'his khaata milk of ${fmtDate(date)} — $note = ${rs(amount)}',
      refType: 'partnerFarm',
      refId: id,
    );
  }

  /// Settling up: rupees changing hands, written in both places.
  ///
  /// Every other line on his account is a record of what the two farms owe
  /// each other and moves no money. This one moves money, so it writes a row
  /// in the farm's own books too — otherwise the account could only grow,
  /// because the cash going to him would be nowhere in the books at all.
  ///
  /// The farm's row goes first. If the line on his account then fails, the
  /// farm's cash is right and his account is behind, which a person can see
  /// and put straight. The other way round his account would say he had been
  /// paid out of cash the farm still has — and that is the disagreement these
  /// books exist to prevent.
  ///
  /// Neither a cost nor income. His milk left the month's sales and his feed
  /// left its costs on the day each happened, so this is cash and nothing
  /// else — see [otherFarmOutCategory].
  static Future<void> settle(
    Actor actor, {
    required String monthId,
    required String name,
    required num amount,
    required bool handingOver,
    PayVia payVia = PayVia.cash,
    String handledBy = '',
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Settling up needs an amount.');
    }

    final txnId = await TxnRepo.add(
      actor: actor,
      monthId: monthId,
      type: handingOver ? TxnType.payment : TxnType.receipt,
      party: name,
      category: handingOver ? otherFarmOutCategory : otherFarmInCategory,
      amount: amount,
      paid: true,
      note: handingOver ? 'Settled up with $name' : 'Taken back from $name',
      payVia: payVia,
      handledBy: handledBy,
      date: DateTime.now(),
    );

    await add(
      actor,
      date: DateTime.now(),
      // Money handed to him is money he has had, which cancels what the
      // farm owed. Money taken from him is the farm holding his cash
      // again. Each is the opposite of the debt it settles.
      side: handingOver ? FarmSide.heOwesUs : FarmSide.weOweHim,
      reason: handingOver ? FarmReason.handedOver : FarmReason.tookFromHim,
      amount: amount,
      txnId: txnId,
    );
  }

  /// Changes a line that is already there.
  ///
  /// Written down as a correction rather than an entry, because the farm reads
  /// that list on its own: who has gone back over the books, and what they
  /// moved. What it was before goes in the note of the log, so the old figure
  /// is still readable afterwards — which is the only thing that makes a
  /// correction answerable instead of merely recorded.
  static Future<void> correct(
    Actor actor,
    FarmEntry was, {
    DateTime? date,
    FarmSide? side,
    FarmReason? reason,
    num? amount,
    String? note,
    String? buyerName,
  }) async {
    if (amount != null && amount <= 0) {
      throw ArgumentError('An entry needs an amount.');
    }

    final now = was.copyWith(
      date: date,
      side: side,
      reason: reason,
      amount: amount,
      note: note,
      buyerName: buyerName,
    );

    await Db.farmEntries.doc(was.id).set(now.toMap(), SetOptions(merge: true));
    await Log.write(
      actor,
      LogKind.correction,
      'the other farm: ${was.amount.round()} ${was.side.label.toLowerCase()} '
      '(${was.reason.label}) became ${now.amount.round()} '
      '${now.side.label.toLowerCase()} (${now.reason.label})',
      refType: 'partnerFarm',
      refId: was.id,
    );
  }

  /// Brings his side of one corrected entry back into step with it.
  ///
  /// A shared entry is one act written as two rows: the farm's own, and his
  /// share on his account. Adding one wrote both. Correcting one wrote only
  /// the farm's, so his share could be typed into a correction and land
  /// nowhere — which is how an entry comes to say Samad is owed ten
  /// thousand on a page where his account has never heard of it.
  ///
  /// The row to put right is found by the entry it came out of, which is
  /// why [FarmEntry.txnId] is written in the first place. Three cases, and
  /// the farm meets all three: a share that was there and changed, one that
  /// was never there, and one that has been taken back to nothing.
  ///
  /// Taking it back to nothing strikes the row out rather than erasing it.
  /// Nothing on this account is ever erased — a figure that can leave
  /// without a reason beside it is the whole reason these books exist.
  static Future<void> matchTo(
    Actor actor, {
    required String txnId,
    required num share,
    required DateTime date,
    required FarmSide side,
    required FarmReason reason,
    String note = '',
    String buyerName = '',
  }) async {
    final found = await Db.farmEntries
        .where('txnId', isEqualTo: txnId)
        .get()
        .then((s) => s.docs.map(FarmEntry.fromDoc).toList());
    final live = found.where((e) => !e.isDeleted).toList();

    if (share <= 0) {
      for (final e in live) {
        await remove(actor, e);
      }
      return;
    }

    if (live.isEmpty) {
      // Nothing live to correct. A row that was struck off and is being
      // typed back in comes back rather than being written twice, so his
      // page does not grow a second copy of one act.
      final struck = found.where((e) => e.isDeleted).toList();
      if (struck.isEmpty) {
        await add(
          actor,
          date: date,
          side: side,
          reason: reason,
          amount: share,
          note: note,
          buyerName: buyerName,
          txnId: txnId,
        );
        return;
      }
      await restore(actor, struck.first);
      await correct(
        actor,
        struck.first,
        date: date,
        side: side,
        reason: reason,
        amount: share,
        note: note,
        buyerName: buyerName,
      );
      return;
    }

    // Already there. Corrected in place, and the extra copies of one act —
    // which these books should never hold — struck off rather than left to
    // double his balance.
    await correct(
      actor,
      live.first,
      date: date,
      side: side,
      reason: reason,
      amount: share,
      note: note,
      buyerName: buyerName,
    );
    for (final e in live.skip(1)) {
      await remove(actor, e);
    }
  }

  /// Takes a line out of the figures without taking it off the page.
  ///
  /// Nothing here is ever erased. The line stays, struck through, with the
  /// name of whoever took it off beside it — the four of them are keeping
  /// books precisely so that a figure cannot leave without a reason attached.
  static Future<void> remove(Actor actor, FarmEntry entry) async {
    await Db.farmEntries.doc(entry.id).set({
      'isDeleted': true,
      'deletedByName': actor.name,
      'deletedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await Log.write(
      actor,
      LogKind.entryDeleted,
      'the other farm: took off ${entry.amount.round()} '
      '${entry.side.label.toLowerCase()} — ${entry.reason.label}',
      refType: 'partnerFarm',
      refId: entry.id,
    );
  }

  /// Puts back a line that was taken off.
  static Future<void> restore(Actor actor, FarmEntry entry) async {
    await Db.farmEntries.doc(entry.id).set({
      'isDeleted': false,
      'deletedByName': FieldValue.delete(),
      'deletedAt': FieldValue.delete(),
    }, SetOptions(merge: true));

    await Log.write(
      actor,
      LogKind.correction,
      'the other farm: put back ${entry.amount.round()} '
      '${entry.side.label.toLowerCase()} — ${entry.reason.label}',
      refType: 'partnerFarm',
      refId: entry.id,
    );
  }

  /// Everything on the account, newest first.
  static Stream<List<FarmEntry>> watch() => Db.farmEntries
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(FarmEntry.fromDoc).toList());

  /// Takes off every line the app wrote for itself, leaving the typed ones.
  ///
  /// The way out of a trial. The master switches the other farm on, puts a few
  /// days of milk through it to see whether the figures come out right, and
  /// then wants the books as they were — and hunting those lines down one at a
  /// time, in the same list as the ones he meant to keep, is how a real figure
  /// gets taken off by mistake.
  ///
  /// Only the lines with an entry or a bill behind them go: those are the ones
  /// the app can make again from the books. A line somebody typed is never
  /// something the app can put back, so it is left alone and said so.
  static Future<int> clearWhatTheAppWrote(Actor actor) async {
    final snap = await Db.farmEntries.get();
    final mine = snap.docs
        .map(FarmEntry.fromDoc)
        .where((e) => !e.byHand && !e.isDeleted)
        .toList();
    if (mine.isEmpty) return 0;

    // In chunks, because a batch takes five hundred writes and a trial can
    // leave more lines than that behind.
    for (var i = 0; i < mine.length; i += 400) {
      final batch = Db.fs.batch();
      for (final e in mine.skip(i).take(400)) {
        batch.set(Db.farmEntries.doc(e.id), {
          'isDeleted': true,
          'deletedByName': actor.name,
          'deletedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    }

    await Log.write(
      actor,
      LogKind.entryDeleted,
      'the other farm: took off ${mine.length} lines the app had written',
      refType: 'partnerFarm',
    );
    return mine.length;
  }
}
