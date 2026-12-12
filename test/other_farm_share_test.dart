// Correcting the other farm's share of an entry.
//
// The entry form has asked for it since the two farms started sending milk
// out on one round; the correction sheet never did. So a share typed wrong,
// or left off on the day, had no door back, and the farm wrote "Samad 50"
// into the note box instead — where no figure can be added up. On the day
// this was found, not one entry in the whole ledger carried a share and
// eighty-seven notes mentioned him.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Txn sale({num amount = 10000, num other = 0}) => Txn(
  id: 't1',
  monthId: '2026-12',
  type: TxnType.sale,
  party: 'Aamir Dairy',
  category: milkCategory,
  amount: amount,
  otherAmount: other,
  note: '',
  date: DateTime(2026, 12, 12),
  createdAt: DateTime(2026, 12, 12),
  createdBy: 'u',
  createdByName: 'Ghulam Ali',
  paid: false,
  paidSoFar: 0,
  handledBy: '',
);

void main() {
  group('an entry knows each farm\'s own figure', () {
    test('with no share, the whole of it is the farm\'s', () {
      final t = sale();
      expect(t.otherAmount, 0);
      expect(t.ourAmount, 10000);
    });

    test('with a share, the two come back to the total', () {
      final t = sale(other: 4000);
      expect(t.ourAmount, 6000);
      expect(t.otherAmount + t.ourAmount, t.amount);
    });

    test('a share as large as the entry leaves the farm nothing', () {
      final t = sale(other: 10000);
      expect(t.ourAmount, 0);
    });

    test('and the halves always add back, whatever the share', () {
      for (final his in [0, 1, 2500, 9999, 10000]) {
        final t = sale(other: his);
        expect(t.ourAmount + t.otherAmount, 10000, reason: 'share $his');
      }
    });
  });

  group('what the correction sheet does with the two boxes', () {
    // The sheet's own arithmetic: the boxes are two farms' rupees, the
    // total is what they come to, and his box is what goes on his account.
    num his(String ourBox, String hisBox) {
      final typed = ourBox.trim().isNotEmpty || hisBox.trim().isNotEmpty;
      if (!typed) return 0;
      final h = num.tryParse(hisBox.trim()) ?? 0;
      return h > 0 ? h : 0;
    }

    num both(String ourBox, String hisBox) {
      final o = num.tryParse(ourBox.trim()) ?? 0;
      final h = num.tryParse(hisBox.trim()) ?? 0;
      return (o > 0 ? o : 0) + (h > 0 ? h : 0);
    }

    test('both boxes filled: the total is their sum', () {
      expect(both('6000', '4000'), 10000);
      expect(his('6000', '4000'), 4000);
    });

    test('filling one leaves the other alone', () {
      expect(both('6000', ''), 6000);
      expect(his('6000', ''), 0);
      expect(both('', '4000'), 4000);
      expect(his('', '4000'), 4000);
    });

    test('both empty means the entry is not shared', () {
      expect(his('', ''), 0);
      expect(his('  ', ' '), 0);
    });

    test('rubbish in a box counts as nothing, never as a negative', () {
      expect(his('6000', 'abc'), 0);
      expect(his('6000', '-500'), 0);
      expect(both('6000', '-500'), 6000);
    });
  });

  group('the share the repo will store', () {
    // [TxnRepo.edit]'s own rule, which the entry form has always had:
    // never more than the entry, and absent rather than zero.
    num stored(num typed, num worth) {
      if (typed <= 0) return 0;
      return typed > worth ? worth : typed;
    }

    test('an ordinary share is stored as typed', () {
      expect(stored(4000, 10000), 4000);
    });

    test('a share larger than the entry is trimmed to it', () {
      expect(stored(14000, 10000), 10000);
    });

    test('nothing typed stores nothing', () {
      expect(stored(0, 10000), 0);
      expect(stored(-5, 10000), 0);
    });

    test('the entry shrinking trims a share that no longer fits', () {
      // Corrected from 10,000 down to 3,000 with his share left at 4,000.
      expect(stored(4000, 3000), 3000);
    });
  });

  group('today\'s entry, the one that found this', () {
    // Aamir Dairy, 12 December, 100 L in all at 200 — fifty litres the
    // farm's and fifty Samad's. It went in as 50 L and Rs 10,000 with
    // "Samad 50" in the note, and his account never heard of it.
    test('as it was written, his account gets nothing', () {
      final t = sale();
      expect(t.otherAmount, 0);
    });

    test('as it should read, the two farms each have their half', () {
      final fixed = sale(amount: 20000, other: 10000);
      expect(fixed.ourAmount, 10000);
      expect(fixed.otherAmount, 10000);
    });
  });
}
