// Two farms' milk on one day, and on one bill.
//
// The arithmetic matters more than most here, because it is the arithmetic
// the two farms settle on. The farm said it plainly: the bill has to show
// each farm separately and the total too, so the total can be collected
// from the buyer in one go.
//
// Everything below turns on one decision: the other farm's litres sit
// INSIDE the day's litres, never on top of them. Said that way round, a
// day written before any of this existed reads as entirely the farm's own,
// which is what it was — and that is what the first group proves.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Delivery day({num litres = 80, num rate = 0, num otherLitres = 0}) => Delivery(
  id: 'cust_2026-12-09_morning',
  customerId: 'cust',
  customerName: 'Hafiz',
  date: DateTime(2026, 12, 9),
  monthId: '2026-12',
  litres: litres,
  rate: rate,
  otherLitres: otherLitres,
  slot: 'morning',
  deliveredByName: 'Amir',
  createdAt: DateTime(2026, 12, 9),
);

Bill bill({
  num litres = 800,
  num thisMonth = 80000,
  num otherLitres = 0,
  num otherAmount = 0,
  num previousBalance = 0,
  num paid = 0,
}) => Bill(
  id: 'cust_2026-12',
  customerId: 'cust',
  customerName: 'Hafiz',
  monthId: '2026-12',
  litres: litres,
  thisMonth: thisMonth,
  otherLitres: otherLitres,
  otherAmount: otherAmount,
  previousBalance: previousBalance,
  paid: paid,
  createdAt: DateTime(2026, 12, 31),
);

void main() {
  group('a day nobody said anything about is the farm\'s own', () {
    test('every litre is ours', () {
      final d = day(litres: 80, rate: 100);
      expect(d.otherLitres, 0);
      expect(d.ourLitres, 80);
      expect(d.ourAmount, 8000);
    });

    test('and none of it is his', () {
      final d = day(litres: 80, rate: 100);
      expect(d.otherAmount, 0);
      expect(d.shared, isFalse);
    });

    test('and what the buyer owes has not moved', () {
      // The figure every screen in the app already draws. If this ever
      // changes, a day entered last month is worth something different
      // today, and nobody typed anything.
      expect(day(litres: 80, rate: 100).amount, 8000);
    });
  });

  group('a day the two farms shared', () {
    final d = day(litres: 80, rate: 100, otherLitres: 36);

    test('the buyer owes the whole day', () {
      // He took eighty litres. Whose cattle they came from is between the
      // two farms and no business of his.
      expect(d.amount, 8000);
    });

    test('ours is what is left of it', () {
      expect(d.ourLitres, 44);
      expect(d.ourAmount, 4400);
    });

    test('his is his', () {
      expect(d.otherLitres, 36);
      expect(d.otherAmount, 3600);
    });

    test('and the two parts are the whole, to the rupee', () {
      expect(d.ourAmount + d.otherAmount, d.amount);
      expect(d.ourLitres + d.otherLitres, d.litres);
    });

    test('the day says it is shared', () {
      expect(d.shared, isTrue);
    });
  });

  group('a day with no rate yet', () {
    // Milk goes out before anybody agrees what a litre is worth — that is
    // settled every ten days. So a day sits with litres and no price, and
    // both farms' money on it is nothing until the rate lands.
    final d = day(litres: 80, otherLitres: 36);

    test('nothing is worth anything yet', () {
      expect(d.rateAgreed, isFalse);
      expect(d.amount, 0);
      expect(d.ourAmount, 0);
      expect(d.otherAmount, 0);
    });

    test('but the litres are already divided', () {
      expect(d.ourLitres, 44);
      expect(d.otherLitres, 36);
    });
  });

  group('a day typed wrong', () {
    test('all of it his leaves us nothing, not less than nothing', () {
      final d = day(litres: 80, rate: 100, otherLitres: 80);
      expect(d.ourLitres, 0);
      expect(d.ourAmount, 0);
      expect(d.otherAmount, 8000);
    });

    test('more of it his than the day has still leaves us nothing', () {
      // The repo holds the typed figure at the day's litres before it
      // saves. This is the second net, for a figure that got past it.
      final d = day(litres: 80, rate: 100, otherLitres: 200);
      expect(d.ourLitres, 0);
      expect(d.ourAmount, 0);
    });
  });

  group('a bill nobody said anything about', () {
    final b = bill(litres: 800, thisMonth: 80000);

    test('reads as entirely ours', () {
      expect(b.shared, isFalse);
      expect(b.ourLitres, 800);
      expect(b.ourAmount, 80000);
    });

    test('and the buyer owes what he always owed', () {
      expect(b.total, 80000);
      expect(b.balance, 80000);
    });
  });

  group('a bill with both farms on it', () {
    final b = bill(
      litres: 800,
      thisMonth: 80000,
      otherLitres: 360,
      otherAmount: 36000,
      previousBalance: 5000,
    );

    test('ours, separately', () {
      expect(b.ourLitres, 440);
      expect(b.ourAmount, 44000);
    });

    test('his, separately', () {
      expect(b.otherLitres, 360);
      expect(b.otherAmount, 36000);
    });

    test('and the two are this month, exactly', () {
      expect(b.ourAmount + b.otherAmount, b.thisMonth);
      expect(b.ourLitres + b.otherLitres, b.litres);
    });

    test('the total is still one figure to collect', () {
      // What the farm asked for: "total b ta k buyer se me total le sakon".
      // One bill, one payment, 85,000 — the split is for the two farms.
      expect(b.total, 85000);
    });

    test('what was carried over is not split', () {
      // It is money, not milk. Dividing it would be inventing a figure
      // nobody can check against a day.
      expect(b.ourAmount + b.otherAmount, isNot(b.total));
      expect(b.total - b.thisMonth, 5000);
    });

    test('the bill says it has two farms on it', () {
      expect(b.shared, isTrue);
    });
  });

  group('a part-paid shared bill', () {
    final b = bill(
      litres: 800,
      thisMonth: 80000,
      otherLitres: 360,
      otherAmount: 36000,
      paid: 30000,
    );

    test('the money paid comes off the whole bill, not off one farm', () {
      // Which farm a part payment belongs to is not something the buyer
      // said, so the app does not pretend to know. It comes off the bill.
      expect(b.balance, 50000);
    });

    test('and each farm is still owed its own milk in full', () {
      expect(b.ourAmount, 44000);
      expect(b.otherAmount, 36000);
    });
  });

  group('the account the shared milk lands on', () {
    test('his milk is money the farm owes him', () {
      // The farm collects all of it from the buyer and hands his part over.
      // Until it does, it is holding his cash, not earning it.
      expect(FarmReason.milkMoney.usually, FarmSide.weOweHim);
    });

    test('and his feed is money he owes the farm', () {
      expect(FarmReason.feed.usually, FarmSide.heOwesUs);
    });

    test('so a month of both nets off to the difference', () {
      final account = FarmAccount('Samad', [
        FarmEntry(
          id: 'a',
          date: DateTime(2026, 12, 9),
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 36000,
          note: '',
          byName: 'Saleem',
          createdAt: DateTime(2026, 12, 9),
        ),
        FarmEntry(
          id: 'b',
          date: DateTime(2026, 12, 10),
          side: FarmSide.heOwesUs,
          reason: FarmReason.feed,
          amount: 13200,
          note: '',
          byName: 'Saleem',
          createdAt: DateTime(2026, 12, 10),
        ),
      ]);

      expect(account.weOwe, 36000);
      expect(account.heOwes, 13200);
      expect(account.balance, 22800);
    });
  });
}
