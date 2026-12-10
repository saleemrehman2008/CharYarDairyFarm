/// The other farm's account, as the spreadsheet already had it.
///
/// Char Yar kept Samad's milk in a spreadsheet column for two months before
/// the app had anywhere to put it. Those lines are real trade — his milk went
/// to real buyers on real days for real money — and the account cannot be
/// trusted until they are in it. Typed back in by hand they would be sixty-five
/// chances to mistype a figure, and nobody would ever check them against the
/// sheet again.
///
/// So they are here, read off the sheet once, and written in one go after the
/// farm has looked at every line of them.
///
/// Hafiz Dairy is deliberately NOT here either, though the sheet has four days
/// of it. Hafiz is a khaata buyer, not a daily sale: both farms deliver to him
/// on the round and the rate is settled every ten days, afterwards. Those days
/// are already on the round with his litres inside them, and his account is
/// written when the rate lands on them — see [PartnerFarmRepo.forKhaataDay].
/// Writing them here as well, at a rate nobody has agreed, would pay him twice
/// for the same milk at a figure the app made up.
///
/// Two more things are deliberately NOT here, because the sheet does not hold them:
/// the Rs 4,00,000 already handed to him, and Hafiz's Rs 3,00,000 security.
/// Both were searched for in every tab of the book and appear in none. A
/// figure this size cannot be guessed at and must not be inferred from the
/// balance — see [BackfillPlan.missing]. The farm types those two itself, on
/// the screen, with the dates it knows.
library;

import '../models/models.dart';

/// One line waiting to be written.
class BackfillLine {
  const BackfillLine({
    required this.date,
    required this.side,
    required this.reason,
    required this.amount,
    required this.note,
    required this.buyerName,
  });

  final DateTime date;
  final FarmSide side;
  final FarmReason reason;
  final num amount;
  final String note;
  final String buyerName;

  /// What it is called when the two of them sit down over it.
  String get title => buyerName.isNotEmpty ? buyerName : reason.label;
}

typedef _Row = (int, int, int, FarmSide, FarmReason, num, String, String);

/// Every line the spreadsheet holds for him, in the order it holds them.
List<BackfillLine> get sheetLines => [
  for (final r in _rows)
    BackfillLine(
      date: DateTime(r.$1, r.$2, r.$3),
      side: r.$4,
      reason: r.$5,
      amount: r.$6,
      note: r.$7,
      buyerName: r.$8,
    ),
];

/// What the import would do, worked out against what the account already has.
///
/// Run twice, it writes nothing the second time. The farm will run this once
/// and then wonder whether it took, and an import that doubles the milk when
/// somebody taps it again is worse than no import at all — so every line is
/// matched against what is there by its day, its side and its figure, and a
/// line already on the account is reported rather than written.
class BackfillPlan {
  const BackfillPlan({required this.toWrite, required this.alreadyThere});

  final List<BackfillLine> toWrite;
  final List<BackfillLine> alreadyThere;

  bool get nothingToDo => toWrite.isEmpty;
  int get lines => toWrite.length + alreadyThere.length;

  num get owedHim => toWrite
      .where((l) => l.side == FarmSide.weOweHim)
      .fold<num>(0, (a, l) => a + l.amount);

  num get owedUs => toWrite
      .where((l) => l.side == FarmSide.heOwesUs)
      .fold<num>(0, (a, l) => a + l.amount);

  /// The two figures the spreadsheet does not hold, named so the screen can
  /// say so plainly instead of leaving a hole in the balance nobody explains.
  static const missing = [
    'the Rs 4,00,000 already handed to him — the sheet has no row for it',
    "Hafiz's Rs 3,00,000 security — the word appears in no tab of the book",
    'his Hafiz Dairy milk — that is khaata, and lands on his account when '
        'the two farms settle a rate on those days',
  ];
}

/// Matches a line against the account as it stands.
///
/// Day, side and figure. Not the note: the note is this app's wording and the
/// sheet's wording is different, so matching on it would call every line new.
bool _onItAlready(BackfillLine l, List<FarmEntry> have) => have.any(
  (e) =>
      e.side == l.side &&
      e.amount == l.amount &&
      e.date.year == l.date.year &&
      e.date.month == l.date.month &&
      e.date.day == l.date.day,
);

BackfillPlan planBackfill(List<BackfillLine> lines, List<FarmEntry> have) {
  final fresh = <BackfillLine>[];
  final old = <BackfillLine>[];
  // Lines already matched, so two identical days in the sheet do not both
  // match the one entry on the account and leave the second unwritten.
  final used = <FarmEntry>[];
  for (final l in lines) {
    final left = have.where((e) => !used.contains(e)).toList();
    if (_onItAlready(l, left)) {
      old.add(l);
      used.add(
        left.firstWhere(
          (e) =>
              e.side == l.side &&
              e.amount == l.amount &&
              e.date.year == l.date.year &&
              e.date.month == l.date.month &&
              e.date.day == l.date.day,
        ),
      );
    } else {
      fresh.add(l);
    }
  }
  return BackfillPlan(toWrite: fresh, alreadyThere: old);
}

/// Read off the farm's own book on 10 December 2026. Sixty-five days of his
/// milk, then the four things he owes against it.
const List<_Row> _rows = [
  (
    2026,
    10,
    9,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    8200,
    '41 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    10,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9000,
    '45 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    11,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9400,
    '47 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    12,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9600,
    '48 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    13,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    8800,
    '44 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    14,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9200,
    '46 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    15,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9600,
    '48 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    16,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10000,
    '50 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    17,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    11200,
    '56 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    18,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10800,
    '54 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    19,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10600,
    '53 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    20,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9600,
    '48 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    21,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9400,
    '47 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    22,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    11400,
    '57 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    23,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10000,
    '50 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    24,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10200,
    '51 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    25,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    9800,
    '49 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    26,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10800,
    '54 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    27,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10400,
    '52 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    28,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10600,
    '53 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    29,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10800,
    '54 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    30,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    11600,
    '58 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    10,
    31,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    12000,
    '60 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    1,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    13200,
    '66 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    2,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    13400,
    '67 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    3,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    13600,
    '68 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    4,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    14600,
    '73 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    5,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    15600,
    '78 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    6,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    16000,
    '80 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    7,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    16000,
    '80 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    8,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    16600,
    '83 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    9,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    17000,
    '85 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    10,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    16800,
    '84 L at 200',
    'BABAR DERO',
  ),
  (
    2026,
    11,
    11,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    17000,
    '85 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    12,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    17800,
    '89 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    13,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    18200,
    '91 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    14,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    18000,
    '90 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    15,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    18400,
    '92 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    16,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    18200,
    '91 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    17,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    18600,
    '93 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    18,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19400,
    '97 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    19,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19800,
    '99 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    20,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19200,
    '96 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    21,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19400,
    '97 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    22,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20200,
    '101 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    23,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20800,
    '104 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    24,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20800,
    '104 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    25,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    21200,
    '106 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    26,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20400,
    '102 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    27,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20200,
    '101 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    28,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20400,
    '102 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    29,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19600,
    '98 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    11,
    30,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20000,
    '100 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    1,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    19400,
    '97 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    2,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20200,
    '101 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    3,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20000,
    '100 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    4,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20000,
    '100 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    5,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20200,
    '101 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    6,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20000,
    '100 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    7,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    20000,
    '100 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    12,
    8,
    FarmSide.weOweHim,
    FarmReason.milkMoney,
    10000,
    '50 L at 200',
    'AMIR DAIRY',
  ),
  (
    2026,
    10,
    6,
    FarmSide.heOwesUs,
    FarmReason.advance,
    25000,
    'his half of the 50,000 advance on the place',
    '',
  ),
  (
    2026,
    10,
    6,
    FarmSide.heOwesUs,
    FarmReason.rent,
    17500,
    'his half of October rent, 35,000 in all',
    '',
  ),
  (
    2026,
    11,
    9,
    FarmSide.heOwesUs,
    FarmReason.rent,
    17500,
    'his half of November rent, 35,000 in all',
    '',
  ),
  (
    2026,
    12,
    1,
    FarmSide.heOwesUs,
    FarmReason.feed,
    29700,
    'Munawar Utero booh, 11-20 Nov bill of 42,900',
    '',
  ),
];
