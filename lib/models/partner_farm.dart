import 'package:cloud_firestore/cloud_firestore.dart';

import 'helpers.dart';

/// Which way one line of the other farm's account runs.
///
/// Named from Char Yar's side of the table, because that is the side the four
/// of them are standing on when they read it.
enum FarmSide {
  /// Money the farm is holding for him, or has agreed he is owed. His milk,
  /// once a buyer has paid for it.
  weOweHim('weOweHim', 'We owe him'),

  /// Money the farm has laid out on his behalf, or is carrying for him. Feed
  /// bought for his cattle, his half of the rent, the security a buyer handed
  /// over to him on the farm's word.
  heOwesUs('heOwesUs', 'He owes us');

  const FarmSide(this.id, this.label);

  final String id;
  final String label;

  static FarmSide parse(Object? v) =>
      s(v) == 'heOwesUs' ? FarmSide.heOwesUs : FarmSide.weOweHim;
}

/// What a line of the other farm's account is for.
///
/// Kept as a list the farm chooses from rather than free text, so the account
/// can be added up by reason as well as by side — which is the difference
/// between "he owes us four lakh" and "he owes us four lakh, and here is the
/// feed, the rent and the deposit that make it up".
enum FarmReason {
  milkMoney('milkMoney', 'His milk, collected from the buyer'),
  feed('feed', 'Feed bought for his cattle'),
  rent('rent', 'His share of the rent'),
  advance('advance', 'His share of the advance on the place'),
  security('security', 'A buyer\'s security that went to him'),
  handedOver('handedOver', 'Money handed over to him'),
  tookFromHim('tookFromHim', 'Money taken from him'),
  other('other', 'Something else');

  const FarmReason(this.id, this.label);

  final String id;
  final String label;

  static FarmReason parse(Object? v) => FarmReason.values.firstWhere(
    (r) => r.id == s(v),
    orElse: () => FarmReason.other,
  );

  /// Which side of the account this reason naturally falls on.
  ///
  /// Only ever the suggestion the screen opens on. A reason does not decide
  /// the side, because the farm meets the exception soon enough: he hands
  /// money back, a rent share turns out to be the farm's, a buyer's deposit
  /// comes the other way. The entry carries its own side and that is what is
  /// added up.
  FarmSide get usually => switch (this) {
    FarmReason.milkMoney => FarmSide.weOweHim,
    FarmReason.tookFromHim => FarmSide.weOweHim,
    FarmReason.feed => FarmSide.heOwesUs,
    FarmReason.rent => FarmSide.heOwesUs,
    FarmReason.advance => FarmSide.heOwesUs,
    FarmReason.security => FarmSide.heOwesUs,
    FarmReason.handedOver => FarmSide.heOwesUs,
    FarmReason.other => FarmSide.heOwesUs,
  };
}

/// One line of the other farm's running account.
///
/// The farm sells his milk, buys his cattle's feed and carries half the rent
/// of the place they took together, so money runs both ways and nothing is
/// settled until somebody adds it up. This is that list.
///
/// Most lines are written by the app as the thing happens — a buyer pays for a
/// bill that had his milk on it, a feed bill is split. Some are written by
/// hand, because the two farms agree things the app was never told about, and
/// an account the farm cannot write into is an account it stops trusting.
///
/// A line is never erased. [isDeleted] takes it out of the figures and leaves
/// it on the page, struck through, next to the name of whoever took it off —
/// which is the whole reason these four are keeping books instead of talking.
class FarmEntry {
  /// Whether this line is rupees that actually changed hands, rather than
  /// a claim still standing on the account.
  ///
  /// Only the two handovers are. His milk, the feed, the rent, the advance
  /// — each of those is something one farm owes the other and has owed it
  /// since the day it happened; the money for them moves later, once, when
  /// somebody settles up, and that settling is its own line.
  ///
  /// Every line on the page used to be drawn in the colour the app uses
  /// for money that has moved, so a hundred and twenty-five lines of
  /// standing debt read as a hundred and twenty-five payments made.
  bool get moved =>
      reason == FarmReason.handedOver || reason == FarmReason.tookFromHim;

  const FarmEntry({
    required this.id,
    required this.date,
    required this.side,
    required this.reason,
    required this.amount,
    required this.note,
    this.txnId,
    this.billId,
    this.buyerName = '',
    required this.byName,
    required this.createdAt,
    this.isDeleted = false,
    this.deletedByName,
    this.deletedAt,
  });

  final String id;
  final DateTime date;
  final FarmSide side;
  final FarmReason reason;
  final num amount;
  final String note;

  /// The entry in the farm's own books this line came out of, where there is
  /// one. Null on a line somebody typed, which is not a lesser line — it is
  /// just one with nothing to point at.
  final String? txnId;
  final String? billId;

  /// Which buyer the milk went to.
  ///
  /// Kept because the two farms' milk goes out through more than one buyer and
  /// more than one arrangement, and what comes back comes back per buyer. An
  /// account that cannot say which buyer a line belongs to cannot be checked
  /// against what that buyer actually paid.
  final String buyerName;

  final String byName;
  final DateTime createdAt;

  final bool isDeleted;
  final String? deletedByName;
  final DateTime? deletedAt;

  /// What this line does to the balance: positive is owed to him.
  num get signed => isDeleted
      ? 0
      : side == FarmSide.weOweHim
      ? amount
      : -amount;

  bool get byHand => txnId == null && billId == null;

  Map<String, dynamic> toMap() => {
    'date': Timestamp.fromDate(date),
    'side': side.id,
    'reason': reason.id,
    'amount': amount,
    'note': note,
    if (txnId != null) 'txnId': txnId,
    if (billId != null) 'billId': billId,
    if (buyerName.isNotEmpty) 'buyerName': buyerName,
    'byName': byName,
    'createdAt': Timestamp.fromDate(createdAt),
    'isDeleted': isDeleted,
    if (deletedByName != null) 'deletedByName': deletedByName,
    if (deletedAt != null) 'deletedAt': Timestamp.fromDate(deletedAt!),
  };

  factory FarmEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return FarmEntry(
      id: doc.id,
      date: dtOr(m['date']),
      side: FarmSide.parse(m['side']),
      reason: FarmReason.parse(m['reason']),
      amount: n(m['amount']),
      note: s(m['note']),
      txnId: m['txnId'] == null ? null : s(m['txnId']),
      billId: m['billId'] == null ? null : s(m['billId']),
      buyerName: s(m['buyerName']),
      byName: s(m['byName']),
      createdAt: dtOr(m['createdAt'], dtOr(m['date'])),
      isDeleted: b(m['isDeleted']),
      deletedByName: m['deletedByName'] == null ? null : s(m['deletedByName']),
      deletedAt: dt(m['deletedAt']),
    );
  }

  FarmEntry copyWith({
    DateTime? date,
    FarmSide? side,
    FarmReason? reason,
    num? amount,
    String? note,
    String? buyerName,
  }) => FarmEntry(
    id: id,
    date: date ?? this.date,
    side: side ?? this.side,
    reason: reason ?? this.reason,
    amount: amount ?? this.amount,
    note: note ?? this.note,
    txnId: txnId,
    billId: billId,
    buyerName: buyerName ?? this.buyerName,
    byName: byName,
    createdAt: createdAt,
    isDeleted: isDeleted,
    deletedByName: deletedByName,
    deletedAt: deletedAt,
  );
}

/// The other farm's account, added up.
///
/// Worked out from the lines every time rather than kept as a running total
/// on a document somewhere. A stored balance and a list of lines that disagree
/// is the one thing these books must never do, and the farm's own audit page
/// exists because it happened on the cash.
class FarmAccount {
  const FarmAccount(this.name, this.entries, {this.settledRuns = const {}});

  final String name;
  final List<FarmEntry> entries;

  Iterable<FarmEntry> get live => entries.where((e) => !e.isDeleted);

  /// The runs whose buyer has settled with the farm, as
  /// `partyKey(buyer)|runId`.
  ///
  /// His milk goes out on the farm's round and the buyer pays the farm for
  /// all of it, both farms' together. Until that payment lands, the money
  /// for his milk is not in the farm's hand — it is with the buyer. An
  /// account that showed every litre as money the farm owes him, with
  /// nothing saying how much of it the farm is actually holding, asked the
  /// farm to pay out of a pocket the buyer has not filled yet.
  ///
  /// Kept as a set the page works out from the books rather than as a flag
  /// on each line, because that is where the answer already lives and a
  /// flag would be a second copy of it to fall out of step.
  final Set<String> settledRuns;

  /// Whether the buyer has paid the farm for the run this line sits in.
  ///
  /// Only his milk is in question. Feed, rent and the advance are the two
  /// farms' own business and no buyer comes into them.
  bool collected(FarmEntry e) =>
      e.reason != FarmReason.milkMoney ||
      settledRuns.contains('${partyKey(e.buyerName)}|${runIdOf(e.date)}');

  /// All of his milk the farm has sold, collected or not.
  num get milkSold => live
      .where((e) => e.reason == FarmReason.milkMoney)
      .fold<num>(0, (a, e) => a + e.amount);

  /// His milk the buyer has already paid the farm for — money the farm is
  /// holding that is his.
  num get milkIn => live
      .where((e) => e.reason == FarmReason.milkMoney && collected(e))
      .fold<num>(0, (a, e) => a + e.amount);

  /// His milk still with the buyer.
  num get milkOut => milkSold - milkIn;

  /// What the farm has actually handed him, less anything he handed back.
  num get handedHim =>
      live
          .where((e) => e.reason == FarmReason.handedOver)
          .fold<num>(0, (a, e) => a + e.amount) -
      live
          .where((e) => e.reason == FarmReason.tookFromHim)
          .fold<num>(0, (a, e) => a + e.amount);

  /// What he owes the farm that is not a handover — feed, rent, the
  /// advance, a buyer's security that went his way.
  num get hisCosts => live
      .where(
        (e) =>
            e.side == FarmSide.heOwesUs &&
            e.reason != FarmReason.handedOver &&
            e.reason != FarmReason.tookFromHim,
      )
      .fold<num>(0, (a, e) => a + e.amount);

  /// What the farm owes him out of money it is actually holding.
  ///
  /// This is the figure somebody can be paid today. Never below nothing:
  /// when his costs come to more than the farm has collected for him, the
  /// farm owes him nothing right now and he owes it the difference, which
  /// is what [owedWhenAllIn] goes on to say.
  num get payableNow {
    final n = milkIn - handedHim - hisCosts;
    return n > 0 ? n : 0;
  }

  /// What he will be owed once every buyer has paid — the same sum with
  /// his milk counted whole instead of only the collected part.
  ///
  /// Positive: the farm owes him. Negative: he owes the farm.
  num get owedWhenAllIn => milkSold - handedHim - hisCosts;

  num get weOwe => live
      .where((e) => e.side == FarmSide.weOweHim)
      .fold<num>(0, (a, e) => a + e.amount);

  num get heOwes => live
      .where((e) => e.side == FarmSide.heOwesUs)
      .fold<num>(0, (a, e) => a + e.amount);

  /// Positive: the farm owes him this much. Negative: he owes the farm.
  num get balance => weOwe - heOwes;

  num byReason(FarmReason r) =>
      live.where((e) => e.reason == r).fold<num>(0, (a, e) => a + e.signed);

  /// What is owed, broken down by why — so the balance can be read rather
  /// than merely believed.
  Map<FarmReason, num> get breakdown => {
    for (final r in FarmReason.values)
      if (live.any((e) => e.reason == r)) r: byReason(r),
  };
}
