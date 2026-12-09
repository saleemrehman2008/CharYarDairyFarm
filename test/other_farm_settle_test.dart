// Settling up with the other farm: cash moves, and nothing else does.
//
// This is the easiest thing in these books to get wrong twice over. The
// farm sells his milk, so his part was taken out of the month's sales the
// day it was sold. If handing him that money then counted as a cost, the
// same rupee would go through the farm's profit twice — once by not being
// earned, and again by being spent.
//
// The farm buys his feed, so the mirror image applies: his part was taken
// out of the costs the day the bill was paid, and taking the money back
// must not count as income.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

Txn row(
  TxnType type,
  num amount, {
  num otherAmount = 0,
  String category = milkCategory,
}) => Txn(
  id: 'r${type.name}$category$amount',
  date: DateTime(2026, 12, 9),
  monthId: '2026-12',
  type: type,
  party: 'Samad',
  category: category,
  amount: amount,
  otherAmount: otherAmount,
  paid: true,
  paidOnCreate: true,
  note: '',
  createdBy: 'u',
  createdAt: DateTime(2026, 12, 9),
);

Books booksOf(List<Txn> rows) => Books(
  monthId: '2026-12',
  openingCash: 0,
  capital: 0,
  monthTxns: rows,
  unpaidTxns: const [],
);

void main() {
  group('handing him his milk money', () {
    final handed = row(TxnType.payment, 36000, category: otherFarmOutCategory);

    test('it is settling up with the other farm', () {
      expect(handed.isOtherFarmSettle, isTrue);
    });

    test('and so it is not a loose payment', () {
      // A loose payment is a cost. This one is not, and that is the whole
      // point of giving it a category of its own.
      expect(handed.isLoosePayment, isFalse);
    });

    test('the month does not call it a cost', () {
      final b = booksOf([handed]);
      expect(b.loosePayments, 0);
      expect(b.costs, 0);
    });

    test('but the cash really goes', () {
      final b = booksOf([handed]);
      expect(b.payments, 36000);
      expect(b.operatingCash, -36000);
    });
  });

  group('taking back what he owes', () {
    final taken = row(TxnType.receipt, 23600, category: otherFarmInCategory);

    test('it is settling up, the other way', () {
      expect(taken.isOtherFarmSettle, isTrue);
      expect(taken.isLooseReceipt, isFalse);
    });

    test('the month does not call it income', () {
      final b = booksOf([taken]);
      expect(b.otherIncome, 0);
      expect(b.profit, 0);
    });

    test('but the cash really arrives', () {
      final b = booksOf([taken]);
      expect(b.receipts, 23600);
      expect(b.operatingCash, 23600);
    });
  });

  group('a whole month, sold and settled', () {
    // His milk sold for 36,000 and his feed cost 3,600, both inside the
    // farm's own rows. Then the farm hands him the difference.
    final b = booksOf([
      row(TxnType.sale, 80000, otherAmount: 36000),
      row(TxnType.purchase, 13200, otherAmount: 3600, category: 'Wanda'),
      row(TxnType.payment, 32400, category: otherFarmOutCategory),
    ]);

    test('the farm earned its own milk and no more', () {
      expect(b.sales, 44000);
    });

    test('its costs are its own feed and no more', () {
      expect(b.costs, 9600);
    });

    test('and the profit counts the settling up nowhere', () {
      // 44,000 earned less 9,600 spent. The 32,400 handed over is not in
      // here, and must not be: it was never the farm's to earn.
      expect(b.profit, 34400);
    });

    test('while the cash shows every rupee that moved', () {
      // 80,000 in, 13,200 out on feed, 32,400 out to him.
      expect(b.operatingCash, 80000 - 13200 - 32400);
      expect(b.operatingCash, 34400);
    });

    test('and this month the two happen to agree', () {
      // Only because he was settled in full in the same month. The figures
      // are worked out independently and this is a check on both.
      expect(b.profit, b.operatingCash);
    });
  });

  group('settled in a later month', () {
    test('the month that sold his milk keeps its own profit', () {
      final sold = booksOf([row(TxnType.sale, 80000, otherAmount: 36000)]);
      expect(sold.profit, 44000);
      // The cash is ahead of the profit by exactly what the farm is
      // holding for him, which is what his account says it owes.
      expect(sold.operatingCash, 80000);
      expect(sold.operatingCash - sold.profit, 36000);
    });

    test('and the month that paid him shows no loss', () {
      final paid = booksOf([
        row(TxnType.payment, 36000, category: otherFarmOutCategory),
      ]);
      expect(paid.profit, 0);
      expect(paid.operatingCash, -36000);
    });
  });

  group('which way a settling-up line points on his account', () {
    test('money handed to him cancels what the farm owed', () {
      // He has had it. In a two-column account that goes in the column
      // against the one that put the debt there.
      expect(FarmReason.handedOver.usually, FarmSide.heOwesUs);
    });

    test('money taken from him is the farm holding his cash again', () {
      expect(FarmReason.tookFromHim.usually, FarmSide.weOweHim);
    });

    test('so milk sold and then handed over leaves nothing owing', () {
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
          date: DateTime(2026, 12, 20),
          side: FarmSide.heOwesUs,
          reason: FarmReason.handedOver,
          amount: 36000,
          note: '',
          byName: 'Saleem',
          createdAt: DateTime(2026, 12, 20),
        ),
      ]);

      expect(account.weOwe, 36000);
      expect(account.heOwes, 36000);
      expect(account.balance, 0);
    });

    test('and handing over part of it leaves the rest owing', () {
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
          date: DateTime(2026, 12, 20),
          side: FarmSide.heOwesUs,
          reason: FarmReason.handedOver,
          amount: 20000,
          note: '',
          byName: 'Saleem',
          createdAt: DateTime(2026, 12, 20),
        ),
      ]);

      expect(account.balance, 16000);
    });
  });
}
