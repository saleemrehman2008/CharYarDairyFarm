// His milk from both ends: what the buyers have paid for, and what the
// farm has passed on to him.
//
// They are not the same question. His milk goes out on the farm's round
// and the buyer pays the farm for all of it, both farms' together, ten
// days at a time. Until that payment lands the money is with the buyer,
// not in the farm's hand — and an account that showed every litre as
// money the farm owes him asked the farm to pay out of a pocket nobody
// had filled.
//
// The figures here are the ones off the farm's own Sheet for Samad:
// 9,83,200 sold, 5,70,400 collected, 4,12,800 still with a buyer.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry milk(int m, int d, num amount, String buyer) => FarmEntry(
  id: 'milk$m$d$amount$buyer',
  date: DateTime(2026, m, d),
  side: FarmSide.weOweHim,
  reason: FarmReason.milkMoney,
  amount: amount,
  note: '',
  buyerName: buyer,
  byName: 'Saleem',
  createdAt: DateTime(2026, m, d),
);

FarmEntry owing(FarmReason reason, num amount, {int m = 10, int d = 9}) =>
    FarmEntry(
      id: '${reason.id}$amount',
      date: DateTime(2026, m, d),
      side: reason.usually,
      reason: reason,
      amount: amount,
      note: '',
      byName: 'Saleem',
      createdAt: DateTime(2026, m, d),
    );

String run(int m, int d, String buyer) =>
    '${partyKey(buyer)}|${runIdOf(DateTime(2026, m, d))}';

void main() {
  group('milk the buyer has paid for, and milk he has not', () {
    final book = [
      milk(11, 5, 100000, 'BABAR DERO'),
      milk(11, 25, 60000, 'AMIR DAIRY'),
      milk(12, 3, 40000, 'AMIR DAIRY'),
    ];

    test('with nothing settled, none of it is in the farm\'s hand', () {
      final a = FarmAccount('Samad', book);
      expect(a.milkSold, 200000);
      expect(a.milkIn, 0);
      expect(a.milkOut, 200000);
    });

    test('a settled run brings its own milk in and no more', () {
      final a = FarmAccount(
        'Samad',
        book,
        settledRuns: {run(11, 5, 'BABAR DERO')},
      );
      expect(a.milkIn, 100000);
      expect(a.milkOut, 100000);
    });

    test('two settled runs bring both', () {
      final a = FarmAccount(
        'Samad',
        book,
        settledRuns: {run(11, 5, 'BABAR DERO'), run(11, 25, 'AMIR DAIRY')},
      );
      expect(a.milkIn, 160000);
      expect(a.milkOut, 40000);
    });

    test('and in and out always add back to what was sold', () {
      for (final s in [
        <String>{},
        {run(11, 5, 'BABAR DERO')},
        {run(11, 5, 'BABAR DERO'), run(12, 3, 'AMIR DAIRY')},
      ]) {
        final a = FarmAccount('Samad', book, settledRuns: s);
        expect(a.milkIn + a.milkOut, a.milkSold);
      }
    });

    test('the same run for another buyer is another run', () {
      final a = FarmAccount(
        'Samad',
        book,
        settledRuns: {run(11, 25, 'BABAR DERO')},
      );
      expect(a.milkIn, 0);
    });

    test('a line taken off is sold nothing and collected nothing', () {
      final gone = FarmEntry(
        id: 'g',
        date: DateTime(2026, 11, 5),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9999,
        note: '',
        buyerName: 'BABAR DERO',
        byName: 'Saleem',
        createdAt: DateTime(2026, 11, 5),
        isDeleted: true,
      );
      final a = FarmAccount(
        'Samad',
        [...book, gone],
        settledRuns: {run(11, 5, 'BABAR DERO')},
      );
      expect(a.milkSold, 200000);
      expect(a.milkIn, 100000);
    });
  });

  group('what the farm has handed him', () {
    test('a handover is money that left the farm', () {
      final a = FarmAccount('Samad', [
        milk(11, 5, 100000, 'BABAR DERO'),
        owing(FarmReason.handedOver, 30000, m: 11, d: 12),
      ]);
      expect(a.handedHim, 30000);
    });

    test('money taken back off him comes off it', () {
      final a = FarmAccount('Samad', [
        owing(FarmReason.handedOver, 30000, m: 11, d: 12),
        owing(FarmReason.tookFromHim, 5000, m: 11, d: 14),
      ]);
      expect(a.handedHim, 25000);
    });

    test('feed and rent are not handovers', () {
      final a = FarmAccount('Samad', [
        owing(FarmReason.feed, 29700),
        owing(FarmReason.rent, 35000),
        owing(FarmReason.advance, 25000),
      ]);
      expect(a.handedHim, 0);
      expect(a.hisCosts, 89700);
    });

    test('and a handover is not one of his costs', () {
      final a = FarmAccount('Samad', [
        owing(FarmReason.handedOver, 30000, m: 11, d: 12),
        owing(FarmReason.feed, 29700),
      ]);
      expect(a.hisCosts, 29700);
    });
  });

  group('what can be paid today, and what will be owed in the end', () {
    final book = [
      milk(11, 5, 100000, 'BABAR DERO'),
      milk(12, 3, 100000, 'AMIR DAIRY'),
      owing(FarmReason.feed, 29700),
    ];
    final half = {run(11, 5, 'BABAR DERO')};

    test('only the collected part can be paid out today', () {
      final a = FarmAccount('Samad', book, settledRuns: half);
      expect(a.milkIn, 100000);
      expect(a.payableNow, 70300);
    });

    test('but the whole of it is what he ends up owed', () {
      final a = FarmAccount('Samad', book, settledRuns: half);
      expect(a.owedWhenAllIn, 170300);
    });

    test('a handover comes off both', () {
      final a = FarmAccount('Samad', [
        ...book,
        owing(FarmReason.handedOver, 50000, m: 11, d: 20),
      ], settledRuns: half);
      expect(a.payableNow, 20300);
      expect(a.owedWhenAllIn, 120300);
    });

    test('nothing collected means nothing to pay out today', () {
      final a = FarmAccount('Samad', book);
      expect(a.payableNow, 0);
      expect(a.owedWhenAllIn, 170300);
    });

    test('costs larger than what is in hand never go below nothing', () {
      final a = FarmAccount('Samad', [
        milk(11, 5, 10000, 'BABAR DERO'),
        owing(FarmReason.feed, 90000),
      ], settledRuns: half);
      expect(a.payableNow, 0);
      expect(a.owedWhenAllIn, -80000);
    });

    test('an account with nothing on it is all zeroes', () {
      final a = FarmAccount('Samad', const []);
      expect(a.milkSold, 0);
      expect(a.milkIn, 0);
      expect(a.milkOut, 0);
      expect(a.handedHim, 0);
      expect(a.payableNow, 0);
      expect(a.owedWhenAllIn, 0);
    });
  });

  group('the farm\'s own figures for Samad', () {
    // One line per ten-day run, at the Sheet's own totals.
    final book = [
      milk(10, 5, 17200, 'BABAR DERO'),
      milk(10, 15, 98800, 'BABAR DERO'),
      milk(10, 25, 117000, 'BABAR DERO'),
      milk(11, 5, 152800, 'BABAR DERO'),
      milk(11, 15, 184600, 'AMIR DAIRY'),
      milk(11, 25, 203000, 'AMIR DAIRY'),
      milk(12, 5, 199800, 'AMIR DAIRY'),
      milk(12, 15, 10000, 'AMIR DAIRY'),
    ];
    final settled = {
      run(10, 5, 'BABAR DERO'),
      run(10, 15, 'BABAR DERO'),
      run(10, 25, 'BABAR DERO'),
      run(11, 5, 'BABAR DERO'),
      run(11, 15, 'AMIR DAIRY'),
    };

    test('his milk comes to what the Sheet says it does', () {
      expect(FarmAccount('Samad', book).milkSold, 983200);
    });

    test('and the settled runs come to what the Sheet received', () {
      expect(FarmAccount('Samad', book, settledRuns: settled).milkIn, 570400);
    });

    test('leaving the balance the Sheet is still waiting on', () {
      expect(FarmAccount('Samad', book, settledRuns: settled).milkOut, 412800);
    });

    test('with his costs off it, that is what the farm holds for him', () {
      final a = FarmAccount('Samad', [
        ...book,
        owing(FarmReason.feed, 29700),
        owing(FarmReason.rent, 35000),
        owing(FarmReason.advance, 25000),
      ], settledRuns: settled);
      expect(a.hisCosts, 89700);
      expect(a.payableNow, 480700);
      expect(a.owedWhenAllIn, 893500);
    });
  });
}
