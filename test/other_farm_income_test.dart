// The other farm, kept out of the farm's own income and out of its costs.
//
// Two farms sell their milk through one buyer and buy their feed on one
// bill. Every rupee of both passes through Char Yar's hands, so the cash
// figures must count all of it — but only its own part was ever earned or
// ever cost it anything. Counting the whole would hand the four of them a
// profit figure made partly of somebody else's milk.
//
// The first group is the one that matters most: a month with no other farm
// in it reads exactly as it read before any of this was written.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

Txn row(
  TxnType type,
  num amount, {
  num otherAmount = 0,
  bool paid = true,
  String category = milkCategory,
}) => Txn(
  id: 'r${type.name}$amount$otherAmount',
  date: DateTime(2026, 12, 9),
  monthId: '2026-12',
  type: type,
  party: 'Hafiz',
  category: category,
  amount: amount,
  otherAmount: otherAmount,
  paid: paid,
  paidOnCreate: paid,
  note: '',
  createdBy: 'u',
  createdAt: DateTime(2026, 12, 9),
);

Books booksOf(List<Txn> rows, {num openingCash = 0}) => Books(
  monthId: '2026-12',
  openingCash: openingCash,
  capital: 0,
  monthTxns: rows,
  unpaidTxns: rows.where((t) => !t.paid).toList(),
);

void main() {
  group('a month with no other farm in it', () {
    final b = booksOf([
      row(TxnType.sale, 80000),
      row(TxnType.purchase, 30000, category: 'Wanda'),
      row(TxnType.expense, 10000, category: 'Rent'),
    ]);

    test('sales are the sales', () {
      expect(b.sales, 80000);
      expect(b.otherFarmMilk, 0);
    });

    test('costs are the costs', () {
      expect(b.purchases, 30000);
      expect(b.expenses, 10000);
      expect(b.costs, 40000);
      expect(b.otherFarmSpent, 0);
    });

    test('profit is what it always was', () {
      expect(b.profit, 40000);
    });

    test('and nothing says there is another farm', () {
      expect(b.hasOtherFarm, isFalse);
      expect(b.billed, b.sales);
      expect(b.spent, b.costs);
    });
  });

  group('a month with the other farm in the milk', () {
    final b = booksOf([row(TxnType.sale, 80000, otherAmount: 36000)]);

    test('the farm earned only its own', () {
      expect(b.sales, 44000);
    });

    test('and his part is kept where it can be seen', () {
      expect(b.otherFarmMilk, 36000);
    });

    test('the two are what the buyer was billed', () {
      expect(b.billed, 80000);
      expect(b.sales + b.otherFarmMilk, 80000);
    });

    test('profit is made of the farm\'s own milk', () {
      expect(b.profit, 44000);
    });

    test('and the cash counts every rupee that came in', () {
      // This is the one that must not move. The money is in the farm's
      // hand — all of it — and what it owes him for his part is on his
      // account, not taken out of the cash box.
      expect(b.paidSales, 80000);
      expect(b.operatingCash, 80000);
    });
  });

  group('a month with the other farm in the feed', () {
    final b = booksOf([
      row(TxnType.purchase, 13200, otherAmount: 3600, category: 'Wanda'),
    ]);

    test('only the farm\'s own feed is a cost', () {
      expect(b.purchases, 9600);
      expect(b.costs, 9600);
    });

    test('his part is kept where it can be seen', () {
      expect(b.otherFarmSpent, 3600);
    });

    test('the two are what the farm paid the feed man', () {
      expect(b.spent, 13200);
    });

    test('the loss is only the farm\'s own', () {
      // Counting the whole bill would have the farm showing a loss for
      // feed it is going to be paid back for.
      expect(b.profit, -9600);
    });

    test('and the cash counts every rupee that went out', () {
      expect(b.paidPurchases, 13200);
      expect(b.operatingCash, -13200);
    });
  });

  group('his share of the rent, written as an expense', () {
    final b = booksOf([
      row(TxnType.expense, 40000, otherAmount: 20000, category: 'Rent'),
    ]);

    test('half the rent is the farm\'s cost', () {
      expect(b.expenses, 20000);
      expect(b.costs, 20000);
    });

    test('and the other half is his', () {
      expect(b.otherFarmSpent, 20000);
    });

    test('while the whole of it left the farm', () {
      expect(b.paidExpenses, 40000);
    });
  });

  group('a full month of both farms', () {
    final b = booksOf([
      row(TxnType.sale, 80000, otherAmount: 36000),
      row(TxnType.purchase, 13200, otherAmount: 3600, category: 'Wanda'),
      row(TxnType.expense, 40000, otherAmount: 20000, category: 'Rent'),
    ]);

    test('the farm\'s own books', () {
      expect(b.sales, 44000);
      expect(b.costs, 29600);
      expect(b.profit, 14400);
    });

    test('what actually passed through the farm', () {
      expect(b.billed, 80000);
      expect(b.spent, 53200);
      expect(b.operatingCash, 80000 - 13200 - 40000);
    });

    test('and his part of all of it, in two figures', () {
      expect(b.otherFarmMilk, 36000);
      expect(b.otherFarmSpent, 23600);
      expect(b.hasOtherFarm, isTrue);
    });

    test('his two figures net to what the farm owes him', () {
      // 36,000 of his milk collected, 23,600 spent on his behalf. The farm
      // owes him the difference, which is what his account should say.
      expect(b.otherFarmMilk - b.otherFarmSpent, 12400);
    });
  });

  group('a wage advance stays out of his costs too', () {
    // A wage advance is not a cost of the month — it is money lent against
    // a wage still to come. It was never the other farm's either, and the
    // figure that counts his share must use the same rule.
    final b = booksOf([
      row(
        TxnType.expense,
        8000,
        otherAmount: 0,
        category: salaryAdvanceCategory,
      ),
    ]);

    test('it is not a cost', () {
      expect(b.expenses, 0);
    });

    test('and it puts nothing on his side', () {
      expect(b.otherFarmSpent, 0);
    });
  });

  group('a row typed with more of it his than the row has', () {
    test('the farm\'s own part is nothing, never less', () {
      final t = row(TxnType.sale, 5000, otherAmount: 9000);
      expect(t.ourAmount, 0);
    });

    test('so the month does not earn a negative', () {
      final b = booksOf([row(TxnType.sale, 5000, otherAmount: 9000)]);
      expect(b.sales, 0);
    });
  });
}
