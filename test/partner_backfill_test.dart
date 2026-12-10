// Bringing the other farm's two months in off the spreadsheet.
//
// This writes money into the books, so what it would write is held here
// rather than found out by running it. Two things it must never do: write a
// figure the Sheet does not hold, and write the same line twice.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/partner_farm_backfill.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry on(
  DateTime day,
  FarmSide side,
  num amount, {
  FarmReason why = FarmReason.milkMoney,
}) => FarmEntry(
  id: 'x${day.day}$amount',
  date: day,
  side: side,
  reason: why,
  amount: amount,
  note: '',
  buyerName: '',
  byName: 'test',
  createdAt: day,
);

void main() {
  final all = sheetLines;

  group('what the Sheet holds', () {
    test('sixty-five lines, and that is the whole of it', () {
      expect(all.length, 65);
    });

    test('his milk comes to 9,23,200 over sixty-one days', () {
      final milk = all.where((l) => l.reason == FarmReason.milkMoney);
      expect(milk.length, 61);
      expect(milk.fold<num>(0, (a, l) => a + l.amount), 923200);
    });

    test('and every rupee of it is money the farm owes him', () {
      expect(
        all
            .where((l) => l.reason == FarmReason.milkMoney)
            .every((l) => l.side == FarmSide.weOweHim),
        isTrue,
      );
    });

    test('what he owes comes to 89,700, in four lines', () {
      final his = all.where((l) => l.side == FarmSide.heOwesUs).toList();
      expect(his.length, 4);
      expect(his.fold<num>(0, (a, l) => a + l.amount), 89700);
    });

    test('the four are the advance, two months of rent, and the booh', () {
      final his = all.where((l) => l.side == FarmSide.heOwesUs).toList();
      expect(his.map((l) => l.reason).toList(), [
        FarmReason.advance,
        FarmReason.rent,
        FarmReason.rent,
        FarmReason.feed,
      ]);
    });

    test('nothing is dated outside the two months the Sheet covers', () {
      for (final l in all) {
        expect(l.date.isAfter(DateTime(2026, 10, 5)), isTrue, reason: '$l');
        expect(l.date.isBefore(DateTime(2026, 12, 11)), isTrue, reason: '$l');
      }
    });

    test('no line is for nothing', () {
      expect(all.every((l) => l.amount > 0), isTrue);
    });

    test('every day of milk names the buyer it went to', () {
      expect(
        all
            .where((l) => l.reason == FarmReason.milkMoney)
            .every((l) => l.buyerName.isNotEmpty),
        isTrue,
      );
    });

    test('two buyers took it, and Hafiz is not one of them', () {
      final buyers = all
          .where((l) => l.reason == FarmReason.milkMoney)
          .map((l) => l.buyerName)
          .toSet();
      // Hafiz is khaata, settled on the round at a rate nobody has
      // agreed yet, so none of his days belong in a figure written here.
      expect(buyers, {'BABAR DERO', 'AMIR DAIRY'});
    });
  });

  group('what the Sheet does not hold is left alone', () {
    test('the 4 lakh already handed over is in no line', () {
      expect(all.any((l) => l.amount == 400000), isFalse);
      expect(all.any((l) => l.reason == FarmReason.handedOver), isFalse);
    });

    test("Hafiz's 3 lakh security is in no line", () {
      expect(all.any((l) => l.amount == 300000), isFalse);
      expect(all.any((l) => l.reason == FarmReason.security), isFalse);
    });

    test('and all three are named on the screen instead of guessed at', () {
      expect(BackfillPlan.missing.length, 3);
      expect(BackfillPlan.missing.join(' '), contains('4,00,000'));
      expect(BackfillPlan.missing.join(' '), contains('3,00,000'));
      expect(BackfillPlan.missing.join(' '), contains('Hafiz'));
    });
  });

  group('run against an empty account', () {
    final plan = planBackfill(all, const []);

    test('every line goes in', () {
      expect(plan.toWrite.length, 65);
      expect(plan.alreadyThere, isEmpty);
      expect(plan.nothingToDo, isFalse);
    });

    test('the two totals are the ones the farm was shown', () {
      expect(plan.owedHim, 923200);
      expect(plan.owedUs, 89700);
    });
  });

  group('run a second time', () {
    test('it writes nothing', () {
      // The account as the first run left it.
      final written = [
        for (final l in sheetLines) on(l.date, l.side, l.amount),
      ];
      final again = planBackfill(sheetLines, written);
      expect(again.toWrite, isEmpty);
      expect(again.nothingToDo, isTrue);
      expect(again.alreadyThere.length, 65);
    });

    test('a run that stopped half way carries on from where it stopped', () {
      final half = [
        for (final l in sheetLines.take(30)) on(l.date, l.side, l.amount),
      ];
      final rest = planBackfill(sheetLines, half);
      expect(rest.toWrite.length, 35);
      expect(rest.alreadyThere.length, 30);
    });
  });

  group('matching a line to one already on the account', () {
    test('two days of milk at the same figure both go in', () {
      // The buyer pays the same for the same litres twice in a week, and
      // both days are real. Matching on the figure alone would drop one.
      final one = BackfillLine(
        date: DateTime(2026, 11, 3),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      final two = BackfillLine(
        date: DateTime(2026, 11, 4),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      final plan = planBackfill([one, two], const []);
      expect(plan.toWrite.length, 2);
    });

    test('the same day twice at the same figure also both go in', () {
      // Two buyers took his milk on the one morning. One entry on the
      // account must not swallow both lines.
      final day = DateTime(2026, 11, 3);
      final a = BackfillLine(
        date: day,
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      final b = BackfillLine(
        date: day,
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'B',
      );
      final plan = planBackfill([a, b], [on(day, FarmSide.weOweHim, 9000)]);
      expect(plan.alreadyThere.length, 1);
      expect(plan.toWrite.length, 1);
    });

    test('the same figure on the same day the other way round is not it', () {
      final day = DateTime(2026, 11, 3);
      final l = BackfillLine(
        date: day,
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      final plan = planBackfill([l], [on(day, FarmSide.heOwesUs, 9000)]);
      expect(plan.toWrite.length, 1);
    });

    test('an entry the farm typed itself is not mistaken for a Sheet line', () {
      // Unless it is the same day, side and figure — in which case it IS
      // that line, typed by hand, and must not go in twice.
      final day = DateTime(2026, 11, 3);
      final l = BackfillLine(
        date: day,
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      expect(planBackfill([l], [on(day, FarmSide.weOweHim, 8500)]).toWrite, [
        l,
      ]);
      expect(planBackfill([l], [on(day, FarmSide.weOweHim, 9000)]).toWrite, []);
    });

    test('the time of day on the entry makes no difference', () {
      final l = BackfillLine(
        date: DateTime(2026, 11, 3),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9000,
        note: '',
        buyerName: 'A',
      );
      final evening = on(
        DateTime(2026, 11, 3, 19, 40),
        FarmSide.weOweHim,
        9000,
      );
      expect(planBackfill([l], [evening]).toWrite, isEmpty);
    });
  });

  group('the balance the import leaves behind', () {
    test('milk less what he owes is 8,33,500, before the unknowns', () {
      final plan = planBackfill(all, const []);
      expect(plan.owedHim - plan.owedUs, 833500);
    });

    test('and the 7 lakh the farm has to type takes it to 1,33,500', () {
      final plan = planBackfill(all, const []);
      expect(plan.owedHim - plan.owedUs - 400000 - 300000, 133500);
    });
  });
}
