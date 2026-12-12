import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../util/money.dart';
import 'allocation.dart';
import 'db.dart';
import 'month_repo.dart';
import 'photo_store.dart';
import 'log_service.dart';

/// Whether this person may put an entry on this day, and why not.
///
/// Null means yes; anything else is a sentence to put in front of somebody.
/// It lives out here, apart from the writing, because three different things
/// ask the same question: the form, deciding what the date picker may offer;
/// the repo, before it writes; and a test, which has neither.
///
/// Two rules, and both of them are about days other people have already read:
///
///  * Nothing is dated forward of today. Milk that has not been sold is not
///    an entry, and a date in the future leaves every figure short until it
///    arrives.
///  * Nobody but the master goes back past the day the open period began.
///    Inside the period is the ordinary correction — the 8th that was the
///    6th — and the farm is still writing those days. The day before it is a
///    period whose figures have been sent round, agreed and shared out.
/// Why this entry's paid figure may not be corrected, or null if it may.
///
/// A paid flag is something a person typed and can be typed wrong. A
/// receipt is money that moved and is vouched for by a row of its own. The
/// first may be put right by saying it was written wrong; the second may
/// not, and the app has its own doors for correcting or removing a payment.
///
/// [takenAgainst] is what the receipts against this entry come to, and -1
/// when they could not be read. An unreadable answer refuses too: a
/// correction let through on a figure nobody could read is how two books
/// stop agreeing.
String? settledChangeRefusal({
  required Txn txn,
  required num takenAgainst,
  bool periodIsOpen = true,
}) {
  if (!periodIsOpen) {
    return 'That entry belongs to a period that is already settled. Put the '
        'correction in the open period instead.';
  }
  if (txn.type.isSettlement) {
    return 'This row is the money. It settles nothing else.';
  }
  if (takenAgainst != 0) {
    return 'There is money taken against this entry already. Correct that '
        'payment instead, or say the money never came.';
  }
  return null;
}

/// What an entry reads once somebody says how much of it has been paid.
///
/// Clamped to the entry at both ends — nothing is owed below nought and
/// nothing is paid above what the entry is worth — and `paidOnCreate` goes
/// with `paid`, because the cash book reads that rather than the flag and
/// a corrected entry's money moved on its own day, not on the day somebody
/// noticed.
///
/// [khaataBy] is what a credit customer's running balance moves by: paying
/// a sale takes it off what he owes, and putting it back on the account
/// puts it back on.
({num paidSoFar, bool paid, bool paidOnCreate, num khaataBy}) settledPatch({
  /// What the entry is worth — the corrected figure where one is being
  /// corrected in the same breath, so an entry whose amount and paid flag
  /// both move ends up settled for what it is now worth.
  required num amount,
  required num alreadyPaid,
  required num want,
}) {
  final paidSoFar = want < 0
      ? 0 as num
      : want > amount
      ? amount
      : want;
  final full = paidSoFar >= amount && amount > 0;
  return (
    paidSoFar: paidSoFar,
    paid: full,
    paidOnCreate: full,
    khaataBy: alreadyPaid - paidSoFar,
  );
}

String? dateMoveRefusal({
  required bool isMaster,
  required DateTime to,
  DateTime? periodStart,
  DateTime? now,
}) {
  final day = DateTime(to.year, to.month, to.day);
  final today = now ?? DateTime.now();
  if (day.isAfter(DateTime(today.year, today.month, today.day))) {
    return 'An entry cannot be dated later than today.';
  }
  if (!isMaster && periodStart != null) {
    final floor = DateTime(
      periodStart.year,
      periodStart.month,
      periodStart.day,
    );
    if (day.isBefore(floor)) {
      return 'That is before this period started. Only the master can move '
          'an entry out of the period it was written in.';
    }
  }
  return null;
}

/// Writes to the ledger. Cloud Functions mirror every change to the
/// Transactions tab of the Google Sheet, so nothing here talks to Sheets.
class TxnRepo {
  TxnRepo._();

  static Future<String> add({
    required Actor actor,
    required String monthId,
    required TxnType type,
    required String party,
    required String category,
    required num amount,
    required bool paid,

    /// How much of [amount] is the other farm's — see [Txn.otherAmount].
    num otherAmount = 0,
    bool? capital,
    MilkShift? shift,
    num? qty,
    String? unit,
    num? rate,
    String note = '',
    String? customerId,
    String? orderId,
    String? settlesTxnId,

    /// The other half of a handover, which is one act written as two rows.
    ///
    /// The pair used to be told apart by nothing but day, amount and the
    /// two names. Correct one row's amount and the key stopped matching:
    /// both halves appeared in the ledger as two trades, and the farm's
    /// cash went out by the difference. Delete one half and the cash went
    /// out by the whole handover. A shared id is the pair saying so itself.
    String? pairId,

    /// One handful of money, spread over the entries it reached. See
    /// [Txn.takeId].
    String? takeId,

    /// How much of a man's standing advance this wage recovered. See
    /// [Txn.advanceCut].
    num? advanceCut,
    String? wageFor,
    PayVia payVia = PayVia.cash,
    String handledBy = '',
    DateTime? date,

    /// The receipt that came with the money, already picked. The small copy
    /// goes on the entry and the full one into its own document.
    File? receipt,
  }) async {
    final now = date ?? DateTime.now();
    final settled = type.isSettlement || paid;
    final doc = await Db.transactions.add({
      'date': Timestamp.fromDate(now),
      'monthId': monthId,
      'type': type.name,
      'party': party,
      'customerId': ?customerId,
      'category': category,
      // Only written when somebody typed the category, because only then is
      // there no list to read the answer off.
      'capital': ?capital,
      // Only on milk, and only when somebody said. See [MilkShift].
      if (shift != null) 'shift': shift.name,
      if (!type.isSettlement && qty != null) 'qty': qty,
      if (!type.isSettlement && unit != null) 'unit': unit,
      if (!type.isSettlement && rate != null) 'rate': rate,
      'amount': amount,
      // Only written when there is some, so a farm with no second farm
      // keeps writing the rows it always wrote.
      if (otherAmount > 0)
        'otherAmount': otherAmount > amount ? amount : otherAmount,
      'paid': settled,
      // Nothing has been taken against a credit entry yet; the whole of a
      // settled one moved as it was written.
      'paidSoFar': settled ? amount : 0,
      if (settled) 'paidAt': Timestamp.fromDate(now),
      'note': note,
      'orderId': ?orderId,
      'settlesTxnId': ?settlesTxnId,
      'pairId': ?pairId,
      'takeId': ?takeId,
      // Always written on a wage, zero included: a wage that says it took
      // nothing off is the farm's record that the advance is still owed,
      // and a wage that says nothing at all is read as one of the old ones
      // that swallowed its whole month. See [advanceOwed].
      'advanceCut': ?advanceCut,
      // Which month's wage this is. See [Txn.wageFor].
      'wageFor': ?wageFor,
      // Whether the money moved as this row was written. Cash reads this
      // rather than the paid flag, so an entry settled months later is
      // counted on the day it was actually settled.
      'paidOnCreate': settled,
      'payVia': payVia.name,
      'handledBy': handledBy,
      'createdBy': actor.uid,
      'createdByName': actor.name,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // The photograph of the paper, which is the only thing that settles an
    // argument about a bank transfer three months later.
    if (receipt != null) {
      try {
        final photo = await Photos.prepare(receipt, kind: PhotoKind.receipt);
        await Db.txnPhotos.doc(doc.id).set({
          'data': photo.full,
          'at': FieldValue.serverTimestamp(),
        });
        await doc.update({'receipt': photo.thumb});
      } catch (_) {
        // An entry with no picture is worth more than no entry at all.
      }
    }

    await Log.write(
      actor,
      LogKind.transaction,
      'added ${type.label.toLowerCase()} "$party" ${rs(amount)}'
      '${settled ? '' : ' (unpaid)'}',
      refType: 'transaction',
      refId: doc.id,
    );
    return doc.id;
  }

  /// Settles one entry in full — the button on a single row.
  static Future<void> markPaid(
    Actor actor,
    Txn txn, {
    PayVia payVia = PayVia.cash,
    String handledBy = '',
  }) => settle(
    actor,
    [txn],
    amount: txn.outstanding,
    payVia: payVia,
    handledBy: handledBy,
  );

  /// Takes one lump of money against a stack of entries, oldest first.
  ///
  /// This is what actually happens on a milk round: sold on credit twice a
  /// day, paid in one handful on a Friday, and the handful rarely lands on an
  /// entry boundary. A customer hands over 100,000 against 120,000 of milk and
  /// the odd 20,000 has to live somewhere — so the money fills each entry in
  /// turn and stops part way through the last one it reaches.
  ///
  /// Oldest first, which is the only order that needs no explaining: the
  /// entry left part settled is then the oldest one still owing, so the next
  /// payment picks up exactly where this one stopped.
  ///
  /// Each entry gets its own receipt or payment row, for the part of the money
  /// that landed on it. One lump against twelve entries is twelve rows, not
  /// one — because in a month's time the question is never "what did he pay on
  /// Friday", it is "which days has he paid for".
  ///
  /// Returns how many entries this finished off.
  static Future<int> settle(
    Actor actor,
    List<Txn> entries, {
    required num amount,
    PayVia payVia = PayVia.cash,
    String handledBy = '',

    /// The day the money came, where it is not today — a payment being
    /// laid out again keeps the day it was handed over on.
    DateTime? on,

    /// The handful this belongs to, where it is one being written again.
    String? takeId,
  }) async {
    final now = on ?? DateTime.now();
    // Where the money goes is worked out apart from the writing of it, so the
    // rule can be tested on its own — see `allocation.dart`.
    final landings = allocate(entries, amount);
    if (landings.isEmpty) return 0;

    // What the farm handed over, as one thing. Every receipt this writes
    // carries it, so the ledger can draw the handful rather than only the
    // days it was spread across, and taking it back off is one act again
    // instead of twenty-three.
    final handful = takeId ?? Db.transactions.doc().id;

    var taken = 0 as num;
    var finished = 0;

    // All of it in one write.
    //
    // This used to be a loop of awaits: the entry, then its receipt, then
    // the log, one network trip each, one entry at a time. Twenty-three
    // days of milk was seventy trips in a row — half a minute of spinner on
    // a phone in a shed, and the Sheet rewriting itself behind all of it.
    //
    // A batch is one trip however many entries are in it, and it is all or
    // nothing: the old way could stop halfway and leave eleven days settled
    // against a payment that was never finished, with no way to tell which
    // eleven.
    final batch = Db.fs.batch();

    // What each customer's khaata moves by, added up first so one customer
    // with nine unpaid days is one change to his balance and not nine.
    final khaata = <String, num>{};

    for (final landing in landings) {
      final txn = landing.entry;
      final take = landing.take;
      taken += take;

      final nowPaid = landing.paidAfter;
      final settledInFull = landing.finishes;
      if (settledInFull) finished++;

      batch.update(Db.transactions.doc(txn.id), {
        'paidSoFar': nowPaid,
        // The flag still says "nothing more to collect", which is what the
        // unpaid query asks. A part-settled entry is still outstanding.
        'paid': settledInFull,
        if (settledInFull) 'paidAt': Timestamp.fromDate(now),
        'payVia': payVia.name,
        'handledBy': handledBy,
      });

      final isSale = txn.type == TxnType.sale;
      batch.set(Db.transactions.doc(), {
        'date': Timestamp.fromDate(now),
        'monthId': MonthRepo.bookingId,
        'type': (isSale ? TxnType.receipt : TxnType.payment).name,
        'party': txn.party,
        'customerId': ?txn.customerId,
        'category': isSale ? khaataReceiptCategory : _paymentCategory(txn),
        'amount': take,
        'paid': true,
        'paidSoFar': take,
        'paidAt': Timestamp.fromDate(now),
        'paidOnCreate': true,
        'note': settledInFull
            ? 'Settles ${txn.type.label.toLowerCase()} of '
                  '${fmtDate(txn.date)}'
            : 'Part of ${txn.type.label.toLowerCase()} of '
                  '${fmtDate(txn.date)} — ${rs(txn.amount - nowPaid)} still '
                  'to come',
        // The entry above carrying what it has taken is what moved the cash.
        // Tagging this row keeps it in the ledger and the Sheet without the
        // balance counting the same rupees twice.
        'settlesTxnId': txn.id,
        'takeId': handful,
        'payVia': payVia.name,
        'handledBy': handledBy,
        'createdBy': actor.uid,
        'createdByName': actor.name,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // An udhaar customer's balance drops by whatever just landed on it.
      final customerId = txn.customerId;
      if (isSale && customerId != null && customerId.isNotEmpty) {
        khaata[customerId] = (khaata[customerId] ?? 0) - take;
      }
    }

    await batch.commit();

    // The khaata balances after it, and not inside it.
    //
    // Most milk goes to shops with no khaata account at all, and a write to
    // a document that is not there either fails the whole batch or quietly
    // creates a stub account for somebody who never had one. Neither is
    // worth having. Out here each one can fail on its own and be ignored,
    // exactly as it always could — and it is still one write a customer
    // rather than one a day of milk.
    for (final e in khaata.entries) {
      if (e.value == 0) continue;
      await _moveKhaataById(e.key, e.value);
    }

    await Log.write(
      actor,
      LogKind.transaction,
      landings.length == 1
          ? 'took ${rs(taken)} from "${landings.first.entry.party}"'
          : 'took ${rs(taken)} from "${landings.first.entry.party}" '
                'against ${landings.length} entries, settling $finished of '
                'them',
      refType: 'transaction',
      refId: landings.first.entry.id,
    );
    return finished;
  }

  /// Gives up on what is still owed on an entry.
  ///
  /// The farm's own case: a shop pays a year of milk bills and leaves a
  /// thousand rupees of the last one unpaid. Everybody knows it is not
  /// coming. Chasing it costs more than it is worth — and leaving it on the
  /// books is worse than either, because the account then says a thousand is
  /// owed for ever and the next co-founder to read it goes and asks for it.
  ///
  /// So the entry is marked settled and the shortfall is booked as a cost of
  /// the period it was given up in. That is what it is: a sale that is never
  /// paid for is a sale the farm did not make, and the profit has to know.
  /// No cash moves — see [badDebtCategory] — so the balance check stays
  /// level: the receivable comes off one side and the cost off the other.
  ///
  /// The master's alone. Every other correction can be argued about
  /// afterwards; this one hands somebody else the farm's money.
  /// Gives up on a wage advance that is not coming back.
  ///
  /// A man leaves owing one. There is nothing to settle — the money went
  /// the day the advance went — so this is not [giveUpOn], which works on
  /// an entry somebody still owes against. It is the same act all the
  /// same, and reads the same way: a cost on the day the farm decides,
  /// no rupee moving, and the debt closed.
  ///
  /// Part of it may be given up on and the rest left standing, for a man
  /// who has promised to bring some of it back.
  static Future<void> giveUpOnAdvance(
    Actor actor, {
    required String who,
    required num amount,
    String note = '',
  }) async {
    final said = who.trim();
    if (said.isEmpty) throw StateError('Whose advance?');
    if (amount <= 0) throw StateError('There is nothing to give up on.');

    await add(
      actor: actor,
      monthId: MonthRepo.bookingId,
      type: TxnType.expense,
      party: said,
      category: advanceGivenUpCategory,
      amount: amount,
      paid: true,
      note: note.isEmpty ? 'Advance not coming back' : note,
    );

    await Log.write(
      actor,
      LogKind.correction,
      'gave up on ${rs(amount)} of "$said" advance — not coming back',
      refType: 'employee',
      refId: said,
    );
  }

  static Future<void> giveUpOn(
    Actor actor,
    Txn txn, {
    num? amount,
    String note = '',
  }) async {
    final left = txn.outstanding;
    if (left <= 0) throw StateError('Nothing is outstanding on that entry.');
    final given = amount == null || amount > left ? left : amount;
    if (given <= 0) throw StateError('There is nothing to give up on.');

    final now = DateTime.now();
    final settledInFull = txn.paidSoFar + given >= txn.amount;

    await Db.transactions.doc(txn.id).update({
      'paidSoFar': txn.paidSoFar + given,
      'paid': settledInFull,
      if (settledInFull) 'paidAt': Timestamp.fromDate(now),
    });

    // Written off is written off. Left on his khaata the farm takes the
    // loss and then asks him for the money anyway on the next bill, and
    // takes the loss a second time when he does not pay it.
    if (txn.type == TxnType.sale) await _moveKhaata(txn, -given);

    await add(
      actor: actor,
      monthId: MonthRepo.bookingId,
      type: TxnType.expense,
      party: txn.party,
      category: badDebtCategory,
      amount: given,
      paid: true,
      note: note.isEmpty
          ? 'Given up on — ${txn.type.label.toLowerCase()} of '
                '${fmtDate(txn.date)}'
          : note,
      settlesTxnId: txn.id,
      customerId: txn.customerId,
      date: now,
    );

    await Log.write(
      actor,
      LogKind.correction,
      'gave up on ${rs(given)} owed by "${txn.party}" on the '
      '${txn.type.label.toLowerCase()} of ${fmtDateFull(txn.date)}',
      refType: 'transaction',
      refId: txn.id,
    );
  }

  /// Cash passing from one co-founder's hands to another's.
  ///
  /// Not a rupee enters or leaves the farm. Jalbani takes the money from
  /// Urooj Dairy at the gate and hands it to Rafeeq that evening because
  /// Rafeeq keeps the cash; the farm has exactly as much before and after.
  /// What changes is who is answerable for it, and that was the one thing
  /// the books could not say.
  ///
  /// Written as a pair, both rows at once, so it can never be half recorded:
  /// one hands over, the other takes in. The two cancel in the cash, neither
  /// touches the profit — see [handoverOutCategory] — and the only figures
  /// that move are what each of them is holding.
  /// Returns the id the two rows share, so whoever asked for the handover
  /// can find them again. Taking one back used to mean hunting for them by
  /// day, amount and two names — the same guesswork that let a corrected
  /// handover read as two separate trades.
  static Future<String> handOver(
    Actor actor, {
    required String from,
    required String to,
    required num amount,
    PayVia payVia = PayVia.cash,
    String note = '',
    DateTime? date,
  }) async {
    if (amount <= 0) throw StateError('How much is being handed over?');
    if (partyKey(from) == partyKey(to)) {
      throw StateError('Those are the same person.');
    }
    final on = date ?? DateTime.now();
    final monthId = MonthRepo.bookingId;

    // One act, two rows, and they say so. Firestore hands out an id for a
    // document that does not exist yet, which is all this needs to be.
    final pair = Db.transactions.doc().id;

    await add(
      actor: actor,
      monthId: monthId,
      type: TxnType.payment,
      party: to,
      category: handoverOutCategory,
      amount: amount,
      paid: true,
      note: note.isEmpty ? 'Handed to $to' : note,
      pairId: pair,
      payVia: payVia,
      handledBy: from,
      date: on,
    );

    await add(
      actor: actor,
      monthId: monthId,
      type: TxnType.receipt,
      party: from,
      category: handoverInCategory,
      amount: amount,
      paid: true,
      note: note.isEmpty ? 'Taken from $from' : note,
      pairId: pair,
      payVia: payVia,
      handledBy: to,
      date: on,
    );

    await Log.write(
      actor,
      LogKind.transaction,
      '$from handed ${rs(amount)} to $to',
      refType: 'handover',
    );
    return pair;
  }

  /// Master only. Soft delete keeps the row in the Sheet marked `deleted`.
  ///
  /// Any receipt or payment that "Mark paid" posted against this entry goes
  /// with it — leaving that behind would keep taking the money out of the
  /// balance for an entry that no longer exists.
  /// Correct an entry that was written wrong.
  ///
  /// Two people may do this and they may do different amounts of it. Anybody
  /// who keeps the books can fix what was typed — a name, a heading, a
  /// quantity, a rate, the figure, the note — and can move the date anywhere
  /// inside the period that is open, back or forward, as far as today. Only
  /// the master may take it out of that period, because an earlier day has
  /// already been read and printed on somebody's statement.
  ///
  /// Neither may touch two things. The period it was booked into never
  /// changes: that is the field closed months are built on, and an entry that
  /// could walk between periods could take profit out of one that has already
  /// been shared. And an entry in a period that is sealed or closed cannot be
  /// corrected at all — its month's figures were frozen on the day and four
  /// people were paid out of them. A correction to one of those is a fresh
  /// entry in the period that is open, which is what a book of accounts has
  /// always done.
  ///
  /// What changed is kept on the entry itself, in the words it was shown as,
  /// so that opening the entry answers "has this been touched, and by whom"
  /// without going to look anywhere else.
  static Future<void> edit({
    required Actor actor,
    required Txn txn,
    required bool isMaster,
    required bool periodIsOpen,
    String? party,
    String? category,
    bool? capital,
    MilkShift? shift,
    num? qty,
    String? unit,
    num? rate,
    num? amount,
    String? note,
    PayVia? payVia,
    String? handledBy,

    /// Whether the money moved as the entry was written. Null leaves it as
    /// it stands, which is what every caller but the correction sheet wants.
    bool? settled,

    /// How much of the entry is the other farm's — see [Txn.otherAmount].
    ///
    /// Null leaves it as it stands, which is what every caller but the
    /// correction sheet wants. Zero clears it: the entry was marked shared
    /// and is not.
    ///
    /// The entry form has asked for this since the two farms started
    /// sending milk out on one round; the correction sheet never did. So a
    /// share typed wrong, or left off on the day, had no door back — and
    /// the farm was writing "Samad 50" into the note box instead, where no
    /// figure can be added up. His own account is brought into step by
    /// [PartnerFarmRepo.matchTo], which the sheet calls with this.
    num? otherAmount,

    /// Which month's wage this is, as '2026-11'.
    ///
    /// A salary entry said what it was and what it cost and never which
    /// month it was for — so a wage typed against the wrong month could
    /// not be moved to the right one, and the balance on the form counted
    /// it under a month nobody was paying.
    String? wageFor,

    /// A new photograph of the paper, replacing whatever was there.
    ///
    /// The farm's rule is that everything it is asked at the gate it can
    /// correct at the desk, and the receipt was the one thing that could
    /// only ever be attached once — a slip photographed out of focus, or
    /// forgotten on the day, had no way back.
    File? receipt,
    DateTime? date,

    /// The first day somebody who is not the master may date this entry to —
    /// the day the open period began. Null leaves the date unguarded at this
    /// end, which is what the tests of the other rules want.
    DateTime? earliest,
  }) async {
    if (!periodIsOpen) {
      throw StateError(
        'That entry belongs to a period that is already settled. Put the '
        'correction in the open period instead.',
      );
    }
    if (date != null && !_sameDay(date, txn.date)) {
      final refused = dateMoveRefusal(
        isMaster: isMaster,
        to: date,
        periodStart: earliest,
      );
      if (refused != null) throw StateError(refused);
    }

    // Half of a handover cannot be corrected on its own.
    //
    // It is one act written as two rows, and the two have to agree about
    // what passed and on what day or the farm's cash changes without a
    // rupee going anywhere: a handover of 8,600 entered as 8,000 and
    // corrected on one side left the books 600 out and the two men 600
    // apart in opposite directions, with both rows then showing in the
    // ledger as separate trades.
    //
    // Correcting both from here would mean deciding which fields mirror and
    // which swap — the names do swap — and getting that wrong is the same
    // bug wearing a hat. Deleting it takes both halves now, so the way to
    // fix one is to take it off and hand the money over again, which is
    // also the plainest thing to tell somebody standing in the shed.
    if (txn.hasPair &&
        ((amount != null && amount != txn.amount) ||
            (date != null && !_sameDay(date, txn.date)))) {
      throw StateError(
        'This is one half of money handed between two of you, and the two '
        'halves have to agree. Delete it — both halves go together — and '
        'hand it over again with the right figure.',
      );
    }

    final fresh = <String, dynamic>{};
    final changes = <({String field, String from, String to})>[];

    void moved(String field, Object? was, Object? now, String key) {
      if (was == now) return;
      fresh[key] = now;
      changes.add((field: field, from: _said(was), to: _said(now)));
    }

    moved('Party', txn.party, party?.trim(), 'party');
    moved('What for', txn.category, category, 'category');
    moved('Quantity', txn.qty, qty, 'qty');
    moved('Unit', txn.unit, unit, 'unit');
    moved('Rate', txn.rate, rate, 'rate');
    moved('Note', txn.note, note?.trim(), 'note');
    moved('Handled by', txn.handledBy, handledBy?.trim(), 'handledBy');

    if (amount != null && amount != txn.amount) {
      if (amount <= 0) throw StateError('An entry needs an amount.');
      fresh['amount'] = amount;
      // What has been settled against it cannot be more than it is worth.
      // Lowering a part-paid entry below what has already come in would
      // leave the farm owing money on something it has been overpaid for.
      if (txn.paidSoFar > amount) {
        throw StateError(
          'Rs ${amount.round()} is less than the Rs ${txn.paidSoFar.round()} '
          'already settled against this entry.',
        );
      }

      // Nor below what the co-founders have between them put into it.
      //
      // [ContributionRepo.setSplit] refuses a split bigger than the entry,
      // and then the entry could be shrunk underneath one. A purchase of
      // 10,000 paid half by Jalbani and half by Rafeeq, corrected to
      // 3,000, left the two of them credited with 10,000 of their own
      // money put into a 3,000 load of feed — so the farm owed them 7,000
      // that never left anybody's pocket, and every profit share after
      // that was worked out on it.
      final putIn = await _splitAgainst(txn.id);
      if (putIn > amount) {
        throw StateError(
          'Rs ${amount.round()} is less than the Rs ${putIn.round()} the '
          'co-founders have put into this entry. Change who paid for it '
          'first, then the amount.',
        );
      }
      // What was actually received does not change because the entry's
      // figure was corrected. `paidSoFar` is money that came in and is
      // vouched for by a receipt; the correction says the milk was worth
      // more or less than first written, not that more or less was paid.
      //
      // This used to write `paidSoFar = amount` on a settled entry. A sale
      // of 20,000 settled in full and then corrected up to 25,000 came out
      // saying 25,000 had been paid, against a receipt for 20,000 — the
      // farm was owed five thousand rupees and not one figure anywhere
      // said so, so nobody would ever have asked for it.
      //
      // So the money stands and `paid` is worked out again from it, the
      // same rule as everywhere else: an entry is settled when nothing is
      // left owing on it. Lowering it below what has come in is refused
      // above, which is the other half of the same thought.
      final settledInFull = txn.paidSoFar >= amount;
      if (settledInFull != txn.paid) {
        fresh['paid'] = settledInFull;
        if (!settledInFull) fresh['paidAt'] = FieldValue.delete();
      }
      changes.add((
        field: 'Amount',
        from: _said(txn.amount),
        to: _said(amount),
      ));
    }

    // Whether the money moved as the entry was written — corrected, not
    // settled.
    //
    // The farm found a feed bill typed onto the account that had been paid
    // in cash at the gate, and had no way to say so. Settling it writes a
    // receipt dated today for money that moved a week ago, and deleting the
    // entry to type it again loses everything hanging off it. So the flag
    // itself is correctable, exactly like the amount or the day: this says
    // what was written down was wrong, not that anything has just happened.
    //
    // Refused the moment anything has actually been taken against the
    // entry, because then there are real receipts in the ledger and the
    // truthful fix is to correct or remove those — the app has its own
    // doors for both.
    if (settled != null && settled != txn.paid) {
      final refused = settledChangeRefusal(
        txn: txn,
        takenAgainst: await _settlementsAgainst(txn.id),
      );
      if (refused != null) throw StateError(refused);

      // Against the corrected amount, not the old one: changing both at
      // once must leave the entry settled for what it is now worth.
      final worth = amount ?? txn.amount;
      final patch = settledPatch(
        amount: worth,
        alreadyPaid: txn.paidSoFar,
        want: settled ? worth : 0,
      );
      fresh['paid'] = patch.paid;
      fresh['paidSoFar'] = patch.paidSoFar;
      // The cash book reads this rather than the flag, so an entry put
      // right keeps the day the money actually moved — its own.
      fresh['paidOnCreate'] = patch.paidOnCreate;
      fresh['paidAt'] = settled
          ? Timestamp.fromDate(date ?? txn.date)
          : FieldValue.delete();
      // A khaata customer's running balance goes the other way: a sale
      // marked paid comes off what he owes, and one put back on the
      // account goes on it.
      await _moveKhaata(txn, patch.khaataBy);
      changes.add((
        field: 'Settled',
        from: txn.paid ? 'Paid' : 'On the account',
        to: settled ? 'Paid' : 'On the account',
      ));
    }

    // The other farm's share of this entry.
    //
    // Never more than the entry itself: a share larger than the bill would
    // put a figure on his account that no paper backs. Taken off the
    // document altogether when it goes to nothing, rather than stored as a
    // zero — the field's absence is what the rest of the app reads as "not
    // shared", and a stored 0 would read as shared for nothing.
    if (otherAmount != null) {
      final worth = amount ?? txn.amount;
      final his = otherAmount <= 0
          ? 0
          : (otherAmount > worth ? worth : otherAmount);
      if (his != txn.otherAmount) {
        fresh['otherAmount'] = his <= 0 ? FieldValue.delete() : his;
        changes.add((
          field: 'The other farm\'s share',
          from: txn.otherAmount <= 0 ? '—' : '${txn.otherAmount.round()}',
          to: his <= 0 ? '—' : '${his.round()}',
        ));
      }
    }

    if (wageFor != null && wageFor != txn.wageFor) {
      fresh['wageFor'] = wageFor;
      changes.add((
        field: 'Which month',
        from: txn.wageFor ?? '—',
        to: wageFor,
      ));
    }

    if (capital != null && capital != txn.capital) {
      fresh['capital'] = capital;
      changes.add((
        field: 'What kind of thing',
        from: txn.isCapitalAsset ? 'The farm keeps it' : 'Cost',
        to: capital ? 'The farm keeps it' : 'Cost',
      ));
    }

    if (shift != null && shift != txn.shift) {
      fresh['shift'] = shift.name;
      changes.add((
        field: 'Which milking',
        from: txn.shift?.label ?? '—',
        to: shift.label,
      ));
    }

    if (payVia != null && payVia != txn.payVia) {
      fresh['payVia'] = payVia.name;
      changes.add((field: 'How', from: txn.payVia.label, to: payVia.label));
    }

    if (date != null && !_sameDay(date, txn.date)) {
      fresh['date'] = Timestamp.fromDate(date);
      changes.add((
        field: 'Date',
        from: fmtDateFull(txn.date),
        to: fmtDateFull(date),
      ));
    }

    if (changes.isEmpty) return;

    final record = TxnEdit(
      at: DateTime.now(),
      byUid: actor.uid,
      byName: actor.name,
      changes: changes,
    );
    fresh['edits'] = FieldValue.arrayUnion([record.toMap()]);

    await Db.transactions.doc(txn.id).update(fresh);

    // The picture last, and never at the cost of the correction. A wrong
    // figure put right matters more than a photograph that would not
    // upload, so a failure here leaves the rest of it standing.
    if (receipt != null) {
      try {
        final photo = await Photos.prepare(receipt, kind: PhotoKind.receipt);
        await Db.txnPhotos.doc(txn.id).set({
          'data': photo.full,
          'at': FieldValue.serverTimestamp(),
        });
        await Db.transactions.doc(txn.id).update({'receipt': photo.thumb});
      } catch (_) {
        // An entry put right with no picture is worth more than neither.
      }
    }

    // A settlement corrected has to move the entry it settled, by whatever
    // the correction moved it.
    //
    // This is the deleting bug reached through the other door. A receipt of
    // 20,000 typed for a sale of 20,000, corrected down to 4,000: the
    // receipt said four and the sale went on saying paid in full, so the
    // farm was owed sixteen thousand that nothing on the books mentioned.
    // The same rupees, one row apart, and the two rows disagreeing.
    if (amount != null && amount != txn.amount && txn.settlesAnotherEntry) {
      await _moveSettled(txn, amount);
    }

    await Log.write(
      actor,
      LogKind.correction,
      // Which entry, and every field that moved, written out. The entry's
      // own date is in here because the log is read long after the entry
      // has scrolled away — "corrected Urooj Dairy Shop" names a man the
      // farm deals with every day and no particular trade.
      'corrected ${txn.party} · ${txn.category} of ${fmtDateFull(txn.date)} — '
      '${changes.map((c) => '${c.field} ${c.from} to ${c.to}').join(', ')}',
      refType: 'txn',
      refId: txn.id,
    );
  }

  /// A value as it should read in a record somebody opens years from now.
  static String _said(Object? v) {
    if (v == null) return '—';
    if (v is num) return groupPk(v);
    final text = v.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Takes an entry off the books.
  ///
  /// [periodIsOpen] is held to for everybody, the master included, the same
  /// as [edit] is. A settled period's figures are what four people were paid
  /// out of, and the sheet this button sits on says so in as many words —
  /// while the button worked. It did not move the period's frozen figures,
  /// which are written once; it moved every all-time figure built on the
  /// ledger instead. A cattle purchase of twelve lakh taken out of a closed
  /// month left what the farm owns twelve lakh lighter against shares
  /// already paid, and the check that says the books add up quietly stopped
  /// saying it.
  ///
  /// So a mistake in a settled period is answered the way a book of accounts
  /// has always answered one: an entry in the period that is open.
  static Future<void> softDelete(
    Actor actor,
    Txn txn, {
    bool periodIsOpen = true,
  }) async {
    if (!periodIsOpen) {
      throw StateError(
        'That entry belongs to a period that is already settled, and four '
        'people have been paid out of its figures. Put a correcting entry '
        'in the open period instead.',
      );
    }
    // Taking a settlement off the books has to take back what it settled.
    //
    // This is the bug that cost the farm six real sales. A receipt carries
    // the money it put onto the entry it was paying; deleting the receipt
    // used to leave that money sitting on the entry, so the sale went on
    // saying "paid in full" with nothing on the books that had paid it. The
    // balance read short, the farm assumed it had typed a figure wrong, and
    // deleted the sales themselves trying to put it right.
    //
    // A row and the figures that row moved go together, both ways. See
    // [restore], which is the same thing in reverse.
    await _unsettle(txn);

    await Db.transactions.doc(txn.id).update({
      'deletedAt': FieldValue.serverTimestamp(),
    });

    try {
      final settlements = await Db.transactions
          .where('settlesTxnId', isEqualTo: txn.id)
          .get();
      for (final doc in settlements.docs) {
        final row = Txn.fromDoc(doc);
        if (row.isDeleted) continue;
        // Each of these carries money it put onto this entry, and each has
        // to give it back — the same rule as above, applied to the rows
        // being taken down with it rather than to the row itself.
        //
        // Left out, delete and undo stopped being each other's opposite:
        // the money stayed on the entry while it was gone and [restore]
        // added it a second time on the way back, so a sale part settled
        // by 10,000 came back owing 10,000 less than it did. A fully
        // settled one was saved only by the clamp in [_moveSettled], which
        // is luck, not a rule.
        await _unsettle(row);
        await doc.reference.update({
          'deletedAt': FieldValue.serverTimestamp(),
          // Which deletion took it, so undoing that one brings back exactly
          // the rows it took and not a settlement deleted separately an
          // hour earlier for a reason of its own.
          'deletedWith': txn.id,
        });
      }
    } catch (_) {
      // Worst case the settlement row stays; the master can delete it too.
    }

    await _moveSplit(txn, keep: false);
    await _movePair(txn, keep: false);
    await _moveTake(txn, keep: false);
    // What he owes goes down by a sale taken off the books, and up again
    // by a payment taken off — the receipts of this sale came down with
    // it just above, so only the sale itself is counted here.
    if (txn.type == TxnType.sale) {
      await _moveKhaata(txn, -txn.outstanding);
    } else if (txn.settlesAnotherEntry) {
      await _moveKhaata(txn, txn.amount);
    }

    await Log.write(
      actor,
      LogKind.entryDeleted,
      'deleted ${txn.type.label.toLowerCase()} "${txn.party}" '
      '${rs(txn.amount)} of ${fmtDateFull(txn.date)}',
      refType: 'transaction',
      refId: txn.id,
    );
  }

  /// Changes what one handful of money came to, and lays it out again.
  ///
  /// A payment is one act and the farm wants to correct it as one: "single
  /// entry me edit ka option hona chahiye, agar us me change ho to auto me
  /// us se related sub entry bhi update ho jani chahiye." Correcting the
  /// slices one at a time is the thing that cannot be done — twenty-four
  /// figures that have to come to the new total between them, and the money
  /// landing in a different place once the total moves.
  ///
  /// So it is taken off and handed over again. Every receipt of it comes
  /// down, each putting its money back on the day it had paid for; what the
  /// party owes is then what it owed before the payment; and the new figure
  /// is laid across that, oldest first, under the same id. A payment raised
  /// reaches further down the days, one lowered stops sooner, and neither
  /// is anybody's arithmetic.
  ///
  /// The day it was handed over does not move: this is a correction to what
  /// was written, not a claim that the money came on some other day.
  static Future<int> editTake(
    Actor actor, {
    required String takeId,
    required num amount,
    required List<Txn> ledger,
  }) async {
    if (amount <= 0) throw StateError('How much was handed over?');

    final slices = ledger
        .where((t) => !t.isDeleted && t.takeId == takeId)
        .toList();
    if (slices.isEmpty) throw StateError('That payment is no longer there.');

    final party = slices.first.party;
    final on = slices
        .map((t) => t.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final payVia = slices.first.payVia;
    final handledBy = slices.first.handledBy;

    // Off the books, each slice giving back what it had paid.
    for (final slice in slices) {
      await _unsettle(slice);
      await Db.transactions.doc(slice.id).update({
        'deletedAt': FieldValue.serverTimestamp(),
      });
      await _moveKhaata(slice, slice.amount);
    }

    // What he owes now, which is what he owed before the payment. Read from
    // the register rather than from the copy this phone is holding, which
    // still has the slices on it.
    final owing = <Txn>[];
    try {
      final his = await Db.transactions
          .where('party', isEqualTo: party)
          .where('paid', isEqualTo: false)
          .get();
      for (final doc in his.docs) {
        final t = Txn.fromDoc(doc);
        if (!t.isDeleted && t.outstanding > 0) owing.add(t);
      }
    } catch (_) {
      // Falling back to what this phone knows. The slices above are off it
      // by now, so the entries read as owing again.
      for (final t in ledger) {
        if (t.isDeleted || partyKey(t.party) != partyKey(party)) continue;
        if (t.outstanding > 0) owing.add(t);
      }
    }

    await Log.write(
      actor,
      LogKind.correction,
      'changed the payment from "$party" to ${rs(amount)}',
      refType: 'transaction',
      refId: slices.first.id,
    );

    return settle(
      actor,
      owing,
      amount: amount,
      payVia: payVia,
      handledBy: handledBy,
      on: on,
      takeId: takeId,
    );
  }

  /// Says the money never came, and takes back everything that said it had.
  ///
  /// The farm's own words, looking at the correction sheet: "ab batao is me
  /// unpaid kahan hai — ye paid hi nahi hui to paid kyun dikha raha hai?"
  /// Every way of marking an entry settled was there and no way back out of
  /// it. An entry wrongly settled — by a payment that landed on it, or by a
  /// thumb on Mark paid — stayed settled for good, and the only cure anybody
  /// could find was deleting the entry, which is what cost the farm six real
  /// sales.
  ///
  /// Whether it is settled is not a flag to be flipped. It is what its
  /// receipts come to, so this takes the receipts down — marked as taken by
  /// this, so an undo brings every one of them back — and counts again. An
  /// entry settled on the spot has no receipt to take down; for that one the
  /// figure itself is what said so, and it is what is put right.
  ///
  /// The master's alone. It rewrites what the farm has been paid.
  static Future<void> unsettle(
    Actor actor,
    Txn txn, {
    bool periodIsOpen = true,
  }) async {
    if (!periodIsOpen) {
      throw StateError(
        'That entry belongs to a period that is already settled. Put a '
        'correcting entry in the open period instead.',
      );
    }
    if (txn.paidSoFar <= 0 && !txn.paid) {
      throw StateError('Nothing has been taken against that entry.');
    }

    try {
      final rows = await Db.transactions
          .where('settlesTxnId', isEqualTo: txn.id)
          .get();
      for (final doc in rows.docs) {
        if (Txn.fromDoc(doc).isDeleted) continue;
        await doc.reference.update({
          'deletedAt': FieldValue.serverTimestamp(),
          'deletedWith': txn.id,
        });
      }
    } catch (_) {
      // The entry is put right below either way; a receipt left standing
      // shows in the ledger, where it can be taken off on its own.
    }

    await Db.transactions.doc(txn.id).update({
      'paidSoFar': 0,
      'paid': false,
      'paidAt': FieldValue.delete(),
      // What this said about the day the money moved is no longer true of
      // any day, and the cash book reads this rather than the flag.
      'paidOnCreate': false,
    });

    // What he owes goes back up by it.
    if (txn.type == TxnType.sale) await _moveKhaata(txn, txn.amount);

    await Log.write(
      actor,
      LogKind.correction,
      'said the money never came on ${txn.type.label.toLowerCase()} '
      '"${txn.party}" ${rs(txn.amount)} of ${fmtDateFull(txn.date)}',
      refType: 'transaction',
      refId: txn.id,
    );
  }

  /// Puts a deleted entry back, and everything it had done with it.
  ///
  /// The farm asked for this the hour it lost six sales, and the asking was
  /// exact: "agar entry undo ho rahi hy to sab kuch us entry ke hisaab se
  /// hona chahiye" — if an entry comes back, everything it did comes back
  /// with it. A row returned without its effects is the same half-a-job that
  /// deleting used to do, pointing the other way.
  ///
  /// So: the row itself; the money it had put onto the entry it settled, if
  /// it was a settlement; and the settlements that were taken down with it,
  /// each with the money they had put on. Nothing is hard-deleted in these
  /// books, which is the only reason any of this can be undone at all.
  static Future<void> restore(Actor actor, Txn txn) async {
    await Db.transactions.doc(txn.id).update({
      'deletedAt': FieldValue.delete(),
      'deletedWith': FieldValue.delete(),
    });
    await _resettle(txn);

    try {
      final taken = await Db.transactions
          .where('deletedWith', isEqualTo: txn.id)
          .get();
      for (final doc in taken.docs) {
        await doc.reference.update({
          'deletedAt': FieldValue.delete(),
          'deletedWith': FieldValue.delete(),
        });
        await _resettle(Txn.fromDoc(doc));
      }
    } catch (_) {
      // The entry is back either way; a settlement left down can be undone
      // on its own line in the log.
    }

    // Receipts taken down by a build that never said which deletion took
    // them.
    //
    // Everything deleted before this was written carries no mark, so the
    // query above finds nothing and the sale comes home alone — settled in
    // full against receipts that are not there. The farm met exactly that
    // undoing the ninth and the eleventh of October.
    //
    // A deleted receipt with no mark on it and nothing else to belong to
    // came off with this entry, because that is the only way it could have
    // got that way. It is a one-time kindness to the books as they stand,
    // and it costs nothing once every deletion marks its own.
    if (!txn.settlesAnotherEntry) {
      try {
        final orphans = await Db.transactions
            .where('settlesTxnId', isEqualTo: txn.id)
            .get();
        for (final doc in orphans.docs) {
          final row = Txn.fromDoc(doc);
          if (!row.isDeleted) continue;
          if (s(doc.data()['deletedWith']).isNotEmpty) continue;
          await doc.reference.update({'deletedAt': FieldValue.delete()});
        }
      } catch (_) {
        // The entry is back; a receipt left down shows on its own log line.
      }

      // And whatever came back, the entry is told what it adds up to.
      await _resync(txn.id);
    }

    await _moveSplit(txn, keep: true);
    await _movePair(txn, keep: true);
    await _moveTake(txn, keep: true);
    if (txn.type == TxnType.sale) {
      await _moveKhaata(txn, txn.outstanding);
    } else if (txn.settlesAnotherEntry) {
      await _moveKhaata(txn, -txn.amount);
    }

    await Log.write(
      actor,
      LogKind.entryDeleted,
      'brought back ${txn.type.label.toLowerCase()} "${txn.party}" '
      '${rs(txn.amount)} of ${fmtDateFull(txn.date)}',
      refType: 'transaction',
      refId: txn.id,
    );
  }

  /// Takes the split written against an entry down with it, or puts it back.
  ///
  /// "Who paid for this?" writes a line per man against a purchase, and each
  /// line is money of his own that went in — it moves his capital, his share
  /// ratio and what the farm is worth. Deleting the purchase used to leave
  /// every one of those standing: a duplicate cattle entry of 15,09,000
  /// taken off the books left two co-founders credited with having paid for
  /// it, the farm's cash reading fifteen lakh high, and nothing on the page
  /// to say which fifteen lakh.
  ///
  /// The purchase is the reason those lines exist. It goes, they go; it
  /// comes back, they come back — and each takes its capital with it, the
  /// same way [ContributionRepo.remove] does when a line is taken off on
  /// its own.
  static Future<void> _moveSplit(Txn txn, {required bool keep}) async {
    try {
      final lines = await Db.contributions
          .where('txnId', isEqualTo: txn.id)
          .get();

      for (final doc in lines.docs) {
        final line = Contribution.fromDoc(doc);
        // Only the ones this deletion is answerable for. A line taken off
        // by hand before any of this stays off.
        if (keep ? s(doc.data()['deletedWith']) != txn.id : line.isDeleted) {
          continue;
        }

        await doc.reference.update(
          keep
              ? {
                  'deletedAt': FieldValue.delete(),
                  'deletedWith': FieldValue.delete(),
                }
              : {
                  'deletedAt': FieldValue.serverTimestamp(),
                  'deletedWith': txn.id,
                },
        );

        // Opening lines are the difference between what a card says and
        // what the lines come to; they are not money anybody put in, so
        // they move no capital. See [ContributionSource.opening].
        if (!line.isInvestment ||
            line.source == ContributionSource.opening ||
            line.partnerId.isEmpty) {
          continue;
        }
        await Db.partners.doc(line.partnerId).update({
          'invested': FieldValue.increment(keep ? line.amount : -line.amount),
        });
      }
    } catch (_) {
      // The entry is off the books either way. A split left standing shows
      // on the co-founder's own card, where it can be taken off by hand.
    }
  }

  /// Takes the other half of a handover down with this one, or brings it back.
  ///
  /// Money passing between two of them is one act written as two rows, and
  /// half an act is not a smaller version of it — it is a farm whose cash
  /// has changed by the whole handover without a rupee going anywhere.
  /// Delete the "Taken from" row and the books lose the amount; delete the
  /// "Handed to" row and they gain it. One of them goes, both go.
  static Future<void> _movePair(Txn txn, {required bool keep}) async {
    if (!txn.hasPair) return;
    try {
      final rows = await Db.transactions
          .where('pairId', isEqualTo: txn.pairId)
          .get();
      for (final doc in rows.docs) {
        if (doc.id == txn.id) continue;
        final other = Txn.fromDoc(doc);
        if (keep ? s(doc.data()['deletedWith']) != txn.id : other.isDeleted) {
          continue;
        }
        await doc.reference.update(
          keep
              ? {
                  'deletedAt': FieldValue.delete(),
                  'deletedWith': FieldValue.delete(),
                }
              : {
                  'deletedAt': FieldValue.serverTimestamp(),
                  'deletedWith': txn.id,
                },
        );
      }
    } catch (_) {
      // Half a handover left on the books is visible on the page that shows
      // who is holding the farm's cash, where it can be taken off by hand.
    }
  }

  /// Moves a khaata customer's running balance by what just happened.
  ///
  /// His balance is the one figure in these books kept in a field of its
  /// own rather than worked out from the ledger, and the only place it ever
  /// came down was money landing on one of his sales. Everything else left
  /// it where it was:
  ///
  ///   - Delete one of his sales and he was billed again, for ever, for
  ///     milk he had already paid for — and the receipt went with the sale,
  ///     so the money came out of the books too.
  ///   - Give up on a thousand rupees of his and the farm booked the loss,
  ///     then asked him for the thousand on the next bill, and took the
  ///     loss again when he did not pay.
  ///
  /// So every one of them moves it now, in whichever direction it went.
  /// What the co-founders have put into one entry out of their own pockets.
  ///
  /// Read from the books rather than passed in, because the one place that
  /// must not get this wrong is the correction itself: a screen can hand
  /// over a stale figure and the refusal would let the entry through.
  static Future<num> _splitAgainst(String entryId) async {
    try {
      final q = await Db.contributions.where('txnId', isEqualTo: entryId).get();
      return q.docs
          .map(Contribution.fromDoc)
          .where((c) => !c.isDeleted)
          .fold<num>(0, (a, c) => a + c.amount);
    } catch (_) {
      // Unreadable. Nothing is refused on a figure that could not be read —
      // a correction blocked by a dropped connection is its own trouble.
      return 0;
    }
  }

  /// Says how much of an entry has been paid, without writing a receipt.
  ///
  /// The other half of the correction the farm asked for. When a man's own
  /// money pays part of a bill, the supplier has been paid that much —
  /// 8,000 of a 24,480 load of feed came out of Munawar's pocket, so 8,000
  /// of it is settled and 16,480 is still owed. The split sheet knew the
  /// first half and the ledger knew neither, so the bill went on reading as
  /// wholly unpaid while a co-founder was credited for paying it.
  ///
  /// This is a correction of what the entry says about itself, the same as
  /// the paid flag on the edit sheet, and it carries the entry's own day
  /// rather than today's. It is refused outright the moment a real receipt
  /// exists against the entry: then the money is vouched for and the
  /// truthful fix is to correct the receipt.
  static Future<void> saySettledSoFar(
    Actor actor,
    Txn txn,
    num paidSoFar, {
    bool periodIsOpen = true,
  }) async {
    if (!periodIsOpen) {
      throw StateError(
        'That entry belongs to a period that is already settled. Put the '
        'correction in the open period instead.',
      );
    }
    if (txn.type.isSettlement) {
      throw StateError('This row is the money. It settles nothing else.');
    }
    final patch = settledPatch(
      amount: txn.amount,
      alreadyPaid: txn.paidSoFar,
      want: paidSoFar,
    );
    if (patch.paidSoFar == txn.paidSoFar) return;

    final refused = settledChangeRefusal(
      txn: txn,
      takenAgainst: await _settlementsAgainst(txn.id),
      periodIsOpen: periodIsOpen,
    );
    if (refused != null) throw StateError(refused);

    final want = patch.paidSoFar;
    await Db.transactions.doc(txn.id).update({
      'paidSoFar': want,
      'paid': patch.paid,
      'paidOnCreate': patch.paidOnCreate,
      if (want > 0)
        'paidAt': Timestamp.fromDate(txn.date)
      else
        'paidAt': FieldValue.delete(),
    });

    // A khaata customer owes the difference, either way round.
    await _moveKhaata(txn, patch.khaataBy);

    await Log.write(
      actor,
      LogKind.correction,
      'said ${rs(want)} of ${txn.type.label.toLowerCase()} "${txn.party}" '
      '${rs(txn.amount)} of ${fmtDateFull(txn.date)} has been paid',
      refType: 'transaction',
      refId: txn.id,
    );
  }

  /// What has actually been taken against this entry, in receipts.
  ///
  /// The guard on correcting the paid flag. A flag is a thing somebody
  /// typed; a receipt is money that moved and is vouched for. One may be
  /// put right by saying it was written wrong, and the other may not.
  static Future<num> _settlementsAgainst(String entryId) async {
    try {
      final q = await Db.transactions
          .where('settlesTxnId', isEqualTo: entryId)
          .get();
      return q.docs
          .map(Txn.fromDoc)
          .where((t) => !t.isDeleted)
          .fold<num>(0, (a, t) => a + t.amount);
    } catch (_) {
      // Unreadable. Refuse rather than guess: letting a correction through
      // on a figure nobody could read is how two books stop agreeing.
      return -1;
    }
  }

  static Future<void> _moveKhaata(Txn txn, num by) async {
    final customerId = txn.customerId;
    if (by == 0 || customerId == null || customerId.isEmpty) return;
    await _moveKhaataById(customerId, by);
  }

  /// The same, where the account is already known by its id.
  static Future<void> _moveKhaataById(String customerId, num by) async {
    if (by == 0 || customerId.isEmpty) return;
    try {
      await Db.udhaarAccounts.doc(customerId).update({
        'balance': FieldValue.increment(by),
      });
    } catch (_) {
      // No udhaar account for this party — nothing to move.
    }
  }

  /// Takes the rest of one handful of money down with this row, or back.
  ///
  /// A payment of 43,000 reaches twenty-three days and writes a receipt
  /// against each. Taking it back off used to be twenty-three deletions,
  /// and the farm — halfway through, with the figures in a state neither
  /// one thing nor the other — could not get back to where it started and
  /// deleted six real sales trying. One handful went out together; it
  /// comes off together.
  static Future<void> _moveTake(Txn txn, {required bool keep}) async {
    if (!txn.isPartOfATake) return;
    try {
      final rows = await Db.transactions
          .where('takeId', isEqualTo: txn.takeId)
          .get();
      for (final doc in rows.docs) {
        if (doc.id == txn.id) continue;
        final row = Txn.fromDoc(doc);
        if (keep ? s(doc.data()['deletedWith']) != txn.id : row.isDeleted) {
          continue;
        }
        if (!keep) await _unsettle(row);
        await doc.reference.update(
          keep
              ? {
                  'deletedAt': FieldValue.delete(),
                  'deletedWith': FieldValue.delete(),
                }
              : {
                  'deletedAt': FieldValue.serverTimestamp(),
                  'deletedWith': txn.id,
                },
        );
        if (keep) await _resettle(row);
        await _moveKhaata(row, keep ? -row.amount : row.amount);
      }
    } catch (_) {
      // The rest of the handful stays on the books, each row with its own
      // line in the ledger and its own way off it.
    }
  }

  /// Takes a settlement's money back off the entry it had paid.
  static Future<void> _unsettle(Txn txn) => _moveSettled(txn, 0);

  /// Puts it back on.
  static Future<void> _resettle(Txn txn) => _moveSettled(txn, txn.amount);

  /// Counts up what an entry has actually been paid, and writes that.
  ///
  /// Not "add this much" or "take that much off" — counted again, from the
  /// receipts that are on the books at this moment. [by] is only a figure
  /// about to be written that the register has not been told about yet; a
  /// correction in flight, which the caller knows and the query cannot see.
  ///
  /// Adding and subtracting was the first way of doing this and it was
  /// wrong in the way that matters: it believes the figure already there.
  /// The farm had receipts deleted by a build that never marked which
  /// deletion took them, so bringing a sale back could not bring its
  /// receipts back — and the stale "paid in full" rode home on the sale,
  /// which is exactly what the farm saw when it undid the ninth and the
  /// eleventh of October and they came back settled against nothing.
  ///
  /// Counted again, that cannot happen. Whatever the receipts on the books
  /// come to is what the entry has been paid, and an entry is settled when
  /// nothing is left owing on it. A figure that is wrong for any reason at
  /// all — a half-finished write, an old build, two phones at once — comes
  /// right the next time anything touches it.
  static Future<void> _moveSettled(Txn txn, num by) async {
    final target = txn.settlesTxnId;
    if (target == null) return;
    await _resync(target, except: txn.id, counting: by);
  }

  /// Writes what one entry has actually been paid, counted from its own
  /// receipts.
  ///
  /// [except] is a row the register's copy of which is out of date — the
  /// one being written this moment — and [counting] is what that row is
  /// about to be worth: nothing when it is going, its amount when it is
  /// coming back or being corrected.
  static Future<void> _resync(
    String entryId, {
    String? except,
    num counting = 0,
  }) async {
    try {
      final doc = await Db.transactions.doc(entryId).get();
      if (!doc.exists) return;
      final entry = Txn.fromDoc(doc);

      final rows = await Db.transactions
          .where('settlesTxnId', isEqualTo: entryId)
          .get();

      var paid = counting;
      for (final r in rows.docs) {
        final row = Txn.fromDoc(r);
        if (row.id == except || row.isDeleted) continue;
        paid += row.amount;
      }

      if (paid < 0) paid = 0;
      if (paid > entry.amount) paid = entry.amount;
      final settledInFull = paid >= entry.amount;

      await Db.transactions.doc(entryId).update({
        'paidSoFar': paid,
        'paid': settledInFull,
        if (!settledInFull) 'paidAt': FieldValue.delete(),
      });
    } catch (_) {
      // Offline. The figure comes right the next time anything touches
      // this entry, which is the point of counting rather than nudging.
    }
  }

  static String _paymentCategory(Txn txn) {
    const known = {
      'Rent',
      'Salaries',
      'Utilities (bijli, gas, pani)',
      'Other payment',
    };
    return known.contains(txn.category) ? txn.category : 'Supplier payment';
  }
}
