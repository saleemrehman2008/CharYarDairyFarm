// His account, month by month.
//
// Sixty-five days of his milk run down one page. Read as a flat list it is
// read by scrolling until something looks familiar, and the farm asked to
// be able to sit down with it instead — which means asking what a month
// came to, and a list that does not break anywhere cannot answer that.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/screens/master/partner_farm_screen.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry e(
  int y,
  int m,
  int d,
  FarmSide side,
  num amount, {
  bool gone = false,
}) => FarmEntry(
  id: '$y$m$d$amount${side.name}',
  date: DateTime(y, m, d),
  side: side,
  reason: FarmReason.milkMoney,
  amount: amount,
  note: '',
  buyerName: '',
  byName: 'test',
  createdAt: DateTime(y, m, d),
  isDeleted: gone,
  deletedAt: gone ? DateTime(y, m, d) : null,
);

const his = FarmSide.weOweHim;
const ours = FarmSide.heOwesUs;

void main() {
  group('breaking the account into months', () {
    final all = [
      e(2026, 12, 8, his, 8600),
      e(2026, 12, 1, ours, 29700),
      e(2026, 11, 20, his, 9000),
      e(2026, 11, 9, ours, 8750),
      e(2026, 10, 9, his, 8200),
    ];

    test('three months come out of it', () {
      expect(monthsOf(all).length, 3);
    });

    test('newest first, the way the farm looks at it', () {
      expect(monthsOf(all).map((m) => m.id).toList(), [
        '2026-12',
        '2026-11',
        '2026-10',
      ]);
    });

    test('every line lands in exactly one month', () {
      final back = [for (final m in monthsOf(all)) ...m.entries];
      expect(back.length, all.length);
      expect(back.toSet(), all.toSet());
    });

    test('a month keeps its lines in the order the account had them', () {
      final nov = monthsOf(all).firstWhere((m) => m.id == '2026-11');
      expect(nov.entries.map((x) => x.date.day).toList(), [20, 9]);
    });

    test('a single-digit month is padded, so the sort is a real sort', () {
      final two = monthsOf([e(2026, 9, 1, his, 100), e(2026, 10, 1, his, 100)]);
      expect(two.map((m) => m.id).toList(), ['2026-10', '2026-09']);
    });

    test('a year boundary sorts the right way round', () {
      final two = monthsOf([e(2026, 12, 1, his, 100), e(2027, 1, 1, his, 100)]);
      expect(two.map((m) => m.id).toList(), ['2027-01', '2026-12']);
    });

    test('nothing in, nothing out', () {
      expect(monthsOf(const []), isEmpty);
    });
  });

  group('what a month came to', () {
    final nov = monthsOf([
      e(2026, 11, 20, his, 9000),
      e(2026, 11, 21, his, 8600),
      e(2026, 11, 9, ours, 8750),
    ]).single;

    test('his side and ours are counted apart', () {
      expect(nov.weOwe, 17600);
      expect(nov.heOwes, 8750);
    });

    test('and the month moved the account by the difference', () {
      expect(nov.net, 8850);
    });

    test('a month that went the other way reads as a minus', () {
      final m = monthsOf([
        e(2026, 11, 1, his, 1000),
        e(2026, 11, 2, ours, 4000),
      ]).single;
      expect(m.net, -3000);
    });

    test('a month that came out square is nought, not nothing', () {
      final m = monthsOf([
        e(2026, 11, 1, his, 5000),
        e(2026, 11, 2, ours, 5000),
      ]).single;
      expect(m.net, 0);
      expect(m.weOwe, 5000);
    });
  });

  group('a line taken off the account', () {
    test('is not counted in the month it sat in', () {
      final m = monthsOf([
        e(2026, 11, 1, his, 5000),
        e(2026, 11, 2, his, 9000, gone: true),
      ]).single;
      expect(m.weOwe, 5000);
      expect(m.net, 5000);
    });

    test('but the month still shows it, so it can be put back', () {
      final m = monthsOf([e(2026, 11, 2, his, 9000, gone: true)]).single;
      expect(m.entries.length, 1);
      expect(m.weOwe, 0);
    });

    test('a month of nothing but struck lines comes to nought', () {
      final m = monthsOf([
        e(2026, 11, 1, his, 5000, gone: true),
        e(2026, 11, 2, ours, 3000, gone: true),
      ]).single;
      expect(m.net, 0);
    });
  });

  group('the two months the Sheet brings in', () {
    test('they add up to the same figures whole or split', () {
      // Whatever the page does to them, the account is the account.
      final all = [
        for (var d = 9; d <= 31; d++) e(2026, 10, d, his, 9000),
        for (var d = 1; d <= 30; d++) e(2026, 11, d, his, 9000),
        e(2026, 11, 9, ours, 8750),
      ];
      final months = monthsOf(all);
      expect(
        months.fold<num>(0, (a, m) => a + m.weOwe),
        all.where((x) => x.side == his).fold<num>(0, (a, x) => a + x.amount),
      );
      expect(months.fold<num>(0, (a, m) => a + m.net), 53 * 9000 - 8750);
    });
  });
}
