// A buyer's year contract, and the security behind it.
//
// Hafiz signs for a year and puts money down; in exchange he takes milk
// from nobody else for twelve months. At the end he either gets the money
// back in cash or stops paying for the last month's milk and keeps it.
//
// Char Yar took two lakh of that security itself and got the other farm
// three lakh more — and stood behind all five. Only the two lakh ever came
// into the farm's cash box, so the farm's own books showed a two lakh
// obligation against a five lakh promise. These tests are about the three
// lakh that was invisible.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry line(
  FarmSide side,
  FarmReason reason,
  num amount, {
  bool isDeleted = false,
}) => FarmEntry(
  id: '${side.name}${reason.name}$amount',
  date: DateTime(2026, 1, 1),
  side: side,
  reason: reason,
  amount: amount,
  note: '',
  byName: 'Saleem',
  createdAt: DateTime(2026, 1, 1),
  isDeleted: isDeleted,
);

/// The guarantee, worked out the way the store works it out.
num guaranteed(List<FarmEntry> entries) => entries
    .where(
      (e) =>
          !e.isDeleted &&
          e.reason == FarmReason.security &&
          e.side == FarmSide.heOwesUs,
    )
    .fold<num>(0, (a, e) => a + e.amount);

void main() {
  group('the three lakh the farm guaranteed but never held', () {
    final account = FarmAccount('Samad', [
      line(FarmSide.heOwesUs, FarmReason.security, 300000),
    ]);

    test('it is money the other farm owes', () {
      expect(account.heOwes, 300000);
      expect(account.balance, -300000);
    });

    test('and the farm reads its guarantee off that line', () {
      expect(guaranteed(account.entries), 300000);
    });

    test('so the whole promise is five lakh, not two', () {
      // Two lakh in the box plus three lakh standing behind the other farm.
      const held = 200000;
      expect(held + guaranteed(account.entries), 500000);
    });
  });

  group('a line taken off stops counting towards the guarantee', () {
    // Nothing on his account is ever erased, so the guarantee has to read
    // past a struck-through line rather than add it up.
    final account = FarmAccount('Samad', [
      line(FarmSide.heOwesUs, FarmReason.security, 300000),
      line(FarmSide.heOwesUs, FarmReason.security, 50000, isDeleted: true),
    ]);

    test('the struck-through line is still on the page', () {
      expect(account.entries.length, 2);
    });

    test('but the guarantee is only the live one', () {
      expect(guaranteed(account.entries), 300000);
    });
  });

  group('a security that came the other way is not a guarantee', () {
    // The farm meets the exception soon enough: a deposit can run towards
    // the other farm as easily as away from it. Only what he owes the farm
    // is something the farm has guaranteed on his behalf.
    final account = FarmAccount('Samad', [
      line(FarmSide.weOweHim, FarmReason.security, 80000),
    ]);

    test('it is money the farm owes him', () {
      expect(account.weOwe, 80000);
    });

    test('and nothing the farm guaranteed for him', () {
      expect(guaranteed(account.entries), 0);
    });
  });

  group('no other farm, no guarantee', () {
    test('an empty account guarantees nothing', () {
      expect(guaranteed(const []), 0);
    });

    test('and an account of ordinary lines guarantees nothing', () {
      final account = FarmAccount('Samad', [
        line(FarmSide.weOweHim, FarmReason.milkMoney, 36000),
        line(FarmSide.heOwesUs, FarmReason.feed, 13200),
        line(FarmSide.heOwesUs, FarmReason.rent, 20000),
      ]);
      expect(guaranteed(account.entries), 0);
    });
  });

  group('ending the contract off the milk moves no cash', () {
    // The security goes back and the same figure comes in against the
    // bill. Two rows, and the box is untouched.
    Txn row(TxnType type, num amount, String category, {String? settles}) =>
        Txn(
          id: '$category$amount',
          date: DateTime(2026, 12, 31),
          monthId: '2026-12',
          type: type,
          party: 'Hafiz',
          category: category,
          amount: amount,
          paid: true,
          paidOnCreate: true,
          note: '',
          createdBy: 'u',
          createdAt: DateTime(2026, 12, 31),
          settlesTxnId: settles,
        );

    final b = Books(
      monthId: '2026-12',
      openingCash: 0,
      capital: 0,
      monthTxns: [
        row(TxnType.payment, 200000, securityBackCategory),
        // Tied to the sale it settles, which is what BillRepo.takePayment
        // does. An orphan khaata receipt would count as income — on
        // purpose, so money landing in the cash with nothing behind it
        // cannot slip past the profit unnoticed.
        row(
          TxnType.receipt,
          200000,
          khaataReceiptCategory,
          settles: 'the-milk-sale',
        ),
      ],
      unpaidTxns: const [],
    );

    test('the cash comes out exactly where it went in', () {
      expect(b.operatingCash, 0);
    });

    test('and neither row is a cost or income', () {
      // Giving a security back was never a cost, and a khaata receipt is
      // money against milk already earned.
      expect(b.costs, 0);
      expect(b.otherIncome, 0);
      expect(b.profit, 0);
    });

    test('while both rows are on the books to be read', () {
      // Netted into one row it would read as a payment the buyer made,
      // and he made none.
      expect(b.payments, 200000);
      expect(b.receipts, 200000);
    });
  });
}
