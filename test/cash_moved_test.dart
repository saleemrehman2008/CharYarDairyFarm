// What is actually in a pair of hands today.
//
// The farm found this with a real figure and was right to call it a big
// one: a purchase of 26,00,000 booked on credit, 16,00,000 of it paid out
// of the farm's own account — and the farm account's holding did not move
// by a rupee. "Farm account hamesha wohi value show kare jo on hand humare
// pass hona chahiye."
//
// The cash card read `paidOnCreate`, a flag that is only true when the
// whole of a row moved as it was written. Part-pay an entry and the flag
// stays false, so every rupee of it was invisible there — while the
// balance check and the report both knew about it.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

var _n = 0;

const _farm = 'Farm account';

Txn _row({
  required TxnType type,
  required num amount,
  num? paidSoFar,
  bool? paidOnCreate,
  String hands = _farm,
  String category = 'Fodder / feed',
  String party = 'Riaz Memon',
  String? settles,
  String? id,
  bool deleted = false,
}) {
  final so = paidSoFar ?? amount;
  return Txn(
    id: id ?? 'c${_n++}',
    date: DateTime(2026, 12, 2),
    monthId: '2026-12',
    type: type,
    party: party,
    category: category,
    amount: amount,
    paid: so >= amount,
    paidOnCreate: paidOnCreate ?? (so >= amount),
    paidSoFar: so,
    note: '',
    createdBy: 'u1',
    createdAt: DateTime(2026, 12, 2),
    handledBy: hands,
    settlesTxnId: settles,
    deletedAt: deleted ? DateTime(2026, 12, 3) : null,
  );
}

num _holding(List<Txn> ledger, {String who = _farm}) {
  final hands = cashInHands(ledger);
  final his = hands.where((h) => partyKey(h.who) == partyKey(who));
  return his.isEmpty ? 0 : his.first.holding;
}

void main() {
  group("the farm's own month, as it happened", () {
    // 26,00,000 bought on credit. 16,00,000 of it paid, out of the farm's
    // own account, from the correction sheet — which patches the entry and
    // writes no row of its own.
    final ledger = [
      _row(
        type: TxnType.purchase,
        amount: 2600000,
        paidSoFar: 1600000,
        paidOnCreate: false,
      ),
    ];

    test('sixteen lakh has left the farm account', () {
      expect(_holding(ledger), -1600000);
    });

    test('and not twenty-six, which was never paid', () {
      expect(_holding(ledger), isNot(-2600000));
    });

    test('and nothing at all is the answer it used to give', () {
      expect(_holding(ledger), isNot(0));
    });
  });

  group('an entry paid as it was written', () {
    test('moves all of itself, exactly as before', () {
      expect(_holding([_row(type: TxnType.purchase, amount: 40000)]), -40000);
    });

    test('and money coming in lands in the hands that took it', () {
      expect(
        _holding([
          _row(type: TxnType.sale, amount: 9000, category: milkCategory),
        ]),
        9000,
      );
    });
  });

  group('an entry settled later, through Mark paid', () {
    // The money lands on a payment row of its own, which is counted here
    // in its own right. Counting the parent's figure as well would take
    // the same rupees out of the farm twice.
    final parent = _row(
      type: TxnType.purchase,
      amount: 50000,
      paidSoFar: 50000,
      paidOnCreate: false,
      id: 'p1',
    );
    final ledger = [
      parent,
      _row(
        type: TxnType.payment,
        amount: 50000,
        category: 'Supplier payment',
        settles: 'p1',
      ),
    ];

    test('comes off once, not twice', () {
      expect(_holding(ledger), -50000);
    });

    test('and part of one comes off once too', () {
      final part = [
        _row(
          type: TxnType.purchase,
          amount: 50000,
          paidSoFar: 20000,
          paidOnCreate: false,
          id: 'p2',
        ),
        _row(
          type: TxnType.payment,
          amount: 20000,
          category: 'Supplier payment',
          settles: 'p2',
        ),
      ];
      expect(_holding(part), -20000);
    });
  });

  group('an entry on credit that nobody has paid', () {
    test('moves no cash at all, because none has moved', () {
      expect(
        _holding([
          _row(
            type: TxnType.purchase,
            amount: 37620,
            paidSoFar: 0,
            paidOnCreate: false,
          ),
        ]),
        0,
      );
    });
  });

  group('an entry taken off the books', () {
    test('takes its money with it', () {
      expect(
        _holding([
          _row(
            type: TxnType.purchase,
            amount: 2600000,
            paidSoFar: 1600000,
            paidOnCreate: false,
            deleted: true,
          ),
        ]),
        0,
      );
    });
  });

  group('what a row has actually moved', () {
    test('is the whole of it when it was paid as it was written', () {
      expect(cashMovedOn(_row(type: TxnType.purchase, amount: 5000)), 5000);
    });

    test('is what has been paid so far when it was not', () {
      expect(
        cashMovedOn(
          _row(
            type: TxnType.purchase,
            amount: 5000,
            paidSoFar: 2000,
            paidOnCreate: false,
          ),
        ),
        2000,
      );
    });

    test('less whatever a settlement row already carries', () {
      final t = _row(
        type: TxnType.purchase,
        amount: 5000,
        paidSoFar: 2000,
        paidOnCreate: false,
      );
      expect(cashMovedOn(t, alreadyOnARow: 2000), 0);
      expect(cashMovedOn(t, alreadyOnARow: 1500), 500);
    });

    test('and never below nothing, however the rows were written', () {
      final t = _row(
        type: TxnType.purchase,
        amount: 5000,
        paidSoFar: 2000,
        paidOnCreate: false,
      );
      expect(cashMovedOn(t, alreadyOnARow: 9000), 0);
    });
  });

  group('what the settlement rows carry', () {
    test('is gathered against the entry each one points at', () {
      final rows = [
        _row(type: TxnType.payment, amount: 3000, settles: 'x1'),
        _row(type: TxnType.payment, amount: 2000, settles: 'x1'),
        _row(type: TxnType.payment, amount: 7000, settles: 'x2'),
      ];
      expect(settledByRows(rows)['x1'], 5000);
      expect(settledByRows(rows)['x2'], 7000);
    });

    test("but an advance coming back off a wage is not settling it", () {
      // It points at the wage so it can be found again. Counted here, a
      // wage that really was part-paid would look settled.
      final rows = [
        _row(
          type: TxnType.receipt,
          amount: 16000,
          category: salaryAdvanceBackCategory,
          settles: 'w1',
        ),
        _row(
          type: TxnType.receipt,
          amount: 5000,
          category: staffLoanBackCategory,
          settles: 'w1',
        ),
      ];
      expect(settledByRows(rows)['w1'], isNull);
    });
  });
}
