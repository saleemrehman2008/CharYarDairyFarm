// What is still to collect and still to pay, when two farms share a gate.
//
// Char Yar sells Samad's milk to its own buyers and buys his feed on its
// own bill. So a buyer who has not paid yet owes money that is partly
// Samad's, and a supplier waiting to be paid is owed money Samad will have
// to give back. Both figures are two farms' money in one number.
//
// The whole is what the farm chases or settles. The farm's own is what is
// left when Samad has been squared. Neither is the answer by itself, and a
// page that shows one of them makes a liar of whichever reading somebody
// came to it with.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

int _n = 0;

Txn row({
  required num amount,
  num his = 0,
  num paid = 0,
  TxnType type = TxnType.sale,
}) => Txn(
  id: 't${_n++}',
  date: DateTime(2026, 12, 1),
  monthId: '2026-12',
  type: type,
  category: type == TxnType.sale ? milkCategory : 'Feed',
  party: 'Babar Dero',
  amount: amount,
  otherAmount: his,
  paidSoFar: paid,
  paid: paid >= amount,
  createdAt: DateTime(2026, 12, 1),
  note: '',
  createdBy: 'test',
);

void main() {
  group('nothing paid against it yet', () {
    test('the whole of his share is still outstanding', () {
      final t = row(amount: 10000, his: 4000);
      expect(t.outstanding, 10000);
      expect(t.otherOutstanding, 4000);
      expect(t.ourOutstanding, 6000);
    });

    test('a row that is none of his owes him nothing', () {
      final t = row(amount: 10000);
      expect(t.otherOutstanding, 0);
      expect(t.ourOutstanding, 10000);
    });

    test('a row that is all his is all his, right through', () {
      final t = row(amount: 10000, his: 10000);
      expect(t.otherOutstanding, 10000);
      expect(t.ourOutstanding, 0);
    });
  });

  group('settled in full', () {
    test('nothing is outstanding, his part included', () {
      final t = row(amount: 10000, his: 4000, paid: 10000);
      expect(t.outstanding, 0);
      expect(t.otherOutstanding, 0);
      expect(t.ourOutstanding, 0);
    });

    test('overpaid is still nothing, not a negative', () {
      final t = row(amount: 10000, his: 4000, paid: 12000);
      expect(t.otherOutstanding, 0);
      expect(t.ourOutstanding, 0);
    });
  });

  group('paid in part', () {
    // Nothing about a part payment says which farm's share it came
    // against, so it comes against both in the proportion of the row.
    test('half paid leaves half of his', () {
      final t = row(amount: 10000, his: 4000, paid: 5000);
      expect(t.outstanding, 5000);
      expect(t.otherOutstanding, 2000);
      expect(t.ourOutstanding, 3000);
    });

    test('and the two halves always add back to the whole', () {
      for (final paid in [0, 1, 999, 3333, 5000, 7777, 9999]) {
        final t = row(amount: 10000, his: 4000, paid: paid);
        expect(
          t.otherOutstanding + t.ourOutstanding,
          t.outstanding,
          reason: 'paid $paid',
        );
      }
    });

    test('a share that does not divide evenly is rounded, not dropped', () {
      final t = row(amount: 3000, his: 1000, paid: 1000);
      expect(t.outstanding, 2000);
      // Two thirds of 1,000 is 666.67, and the account is kept in rupees.
      expect(t.otherOutstanding, 667);
      expect(t.ourOutstanding, 1333);
    });

    test('one rupee short of settled still carries a share of his', () {
      final t = row(amount: 10000, his: 4000, paid: 9999);
      expect(t.outstanding, 1);
      expect(t.otherOutstanding + t.ourOutstanding, 1);
    });

    test('the farm never owes him more than is left on the row', () {
      for (final paid in [0, 2500, 5000, 9000, 10000]) {
        final t = row(amount: 10000, his: 9500, paid: paid);
        expect(t.otherOutstanding, lessThanOrEqualTo(t.outstanding));
      }
    });
  });

  group('rows the split does not apply to', () {
    test('a row with no amount cannot owe him a proportion of nothing', () {
      final t = row(amount: 0, his: 0);
      expect(t.otherOutstanding, 0);
      expect(t.ourOutstanding, 0);
    });

    test('a bill the farm owes splits exactly as a sale does', () {
      final t = row(amount: 42900, his: 29700, type: TxnType.purchase);
      expect(t.otherOutstanding, 29700);
      expect(t.ourOutstanding, 13200);
    });

    test('the booh bill half paid leaves his share half standing', () {
      final t = row(
        amount: 42900,
        his: 29700,
        paid: 21450,
        type: TxnType.purchase,
      );
      expect(t.outstanding, 21450);
      expect(t.otherOutstanding, 14850);
      expect(t.ourOutstanding, 6600);
    });
  });

  group('what the farm reads off the page', () {
    test('three figures, and the small two make the big one', () {
      final rows = [
        row(amount: 10000, his: 4000),
        row(amount: 8000, his: 8000),
        row(amount: 5000),
        row(amount: 20000, his: 5000, paid: 10000),
      ];
      final whole = rows.fold<num>(0, (a, t) => a + t.outstanding);
      final his = rows.fold<num>(0, (a, t) => a + t.otherOutstanding);
      final ours = rows.fold<num>(0, (a, t) => a + t.ourOutstanding);

      expect(whole, 33000);
      expect(his, 14500);
      expect(ours, 18500);
      expect(ours + his, whole);
    });

    test('with no other farm running, his column is simply nought', () {
      final rows = [row(amount: 10000), row(amount: 5000, paid: 2000)];
      expect(rows.fold<num>(0, (a, t) => a + t.otherOutstanding), 0);
      expect(
        rows.fold<num>(0, (a, t) => a + t.ourOutstanding),
        rows.fold<num>(0, (a, t) => a + t.outstanding),
      );
    });
  });
}
