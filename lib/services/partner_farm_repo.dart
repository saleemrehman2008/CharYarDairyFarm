import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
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
