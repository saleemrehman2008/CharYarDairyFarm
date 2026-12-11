// His account, ten days at a time.
//
// A hundred and twenty days of his milk run down one page. Read as a flat
// list it is read by scrolling until something looks familiar, and the farm
// asked to be able to sit down with it instead. It settles with him in tens
// — the 1st to the 10th, the 11th to the 20th, the 21st to the end — so a
// break anywhere else prints a figure the farm never has to pay or collect.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/screens/master/partner_farm_screen.dart';
import 'package:char_yar_dairy_farm/util/money.dart';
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
  byName: 'Saleem',
  createdAt: DateTime(y, m, d),
  isDeleted: gone,
);

void main() {
  const his = FarmSide.weOweHim;
  const ours = FarmSide.heOwesUs;

  group('the account breaks where the farm settles', () {
    final all = [
      e(2026, 12, 1, ours, 29700),
      e(2026, 11, 20, his, 9000),
      e(2026, 11, 9, ours, 8750),
      e(2026, 10, 9, his, 8200),
    ];

    test('four runs come out of it, not three months', () {
      expect(runsOf(all).length, 4);
    });

    test('newest first, the way the farm looks at it', () {
      expect(runsOf(all).map((r) => r.id).toList(), [
        '2026-12-1',
        '2026-11-2',
        '2026-11-1',
        '2026-10-1',
      ]);
    });

    test('every line lands in exactly one run', () {
      final back = [for (final r in runsOf(all)) ...r.entries];
      expect(back.length, all.length);
      expect(back.toSet(), all.toSet());
    });

    test('a run keeps its lines in the order the account had them', () {
      final r = runsOf([
        e(2026, 11, 5, his, 100),
        e(2026, 11, 2, his, 200),
        e(2026, 11, 8, his, 300),
      ]).single;
      expect(r.entries.map((x) => x.date.day).toList(), [5, 2, 8]);
    });

    test('a single-digit month is padded, so the sort is a real sort', () {
      final two = runsOf([e(2026, 9, 1, his, 100), e(2026, 10, 1, his, 100)]);
      expect(two.map((r) => r.id).toList(), ['2026-10-1', '2026-09-1']);
    });

    test('a year boundary sorts the right way round', () {
      final two = runsOf([e(2026, 12, 1, his, 100), e(2027, 1, 1, his, 100)]);
      expect(two.map((r) => r.id).toList(), ['2027-01-1', '2026-12-1']);
    });

    test('nothing in, nothing out', () {
      expect(runsOf(const []), isEmpty);
    });
  });

  group('which run a day falls in', () {
    test('the 1st to the 10th is the first', () {
      for (final d in [1, 2, 9, 10]) {
        expect(runPartOf(d), 1, reason: 'day $d');
      }
    });

    test('the 11th to the 20th is the second', () {
      for (final d in [11, 15, 20]) {
        expect(runPartOf(d), 2, reason: 'day $d');
      }
    });

    test('the 21st to whatever the month ends on is the third', () {
      for (final d in [21, 28, 30, 31]) {
        expect(runPartOf(d), 3, reason: 'day $d');
      }
    });

    test('the 10th and the 11th are not in the same run', () {
      expect(runPartOf(10) == runPartOf(11), isFalse);
    });

    test('the 20th and the 21st are not either', () {
      expect(runPartOf(20) == runPartOf(21), isFalse);
    });
  });

  group('the dates a run covers', () {
    test('the first run is the 1st to the 10th', () {
      final r = runsOf([e(2026, 11, 3, his, 100)]).single;
      expect(r.from, DateTime(2026, 11, 1));
      expect(r.to, DateTime(2026, 11, 10));
    });

    test('the second is the 11th to the 20th', () {
      final r = runsOf([e(2026, 11, 13, his, 100)]).single;
      expect(r.from, DateTime(2026, 11, 11));
      expect(r.to, DateTime(2026, 11, 20));
    });

    test('the last one ends where its own month ends, not on the 30th', () {
      final nov = runsOf([e(2026, 11, 25, his, 100)]).single;
      expect(nov.to, DateTime(2026, 11, 30));

      final dec = runsOf([e(2026, 12, 25, his, 100)]).single;
      expect(dec.to, DateTime(2026, 12, 31));
    });

    test('and February is not given days it has not got', () {
      final feb = runsOf([e(2027, 2, 25, his, 100)]).single;
      expect(feb.to, DateTime(2027, 2, 28));
    });

    test('a leap February gets its extra day', () {
      final feb = runsOf([e(2028, 2, 25, his, 100)]).single;
      expect(feb.to, DateTime(2028, 2, 29));
    });

    test('a run knows its own month and year', () {
      final r = runsOf([e(2026, 11, 13, his, 100)]).single;
      expect(r.year, 2026);
      expect(r.month, 11);
      expect(r.part, 2);
    });
  });

  group('what a run came to', () {
    final first = runsOf([
      e(2026, 11, 9, his, 9000),
      e(2026, 11, 3, his, 8600),
      e(2026, 11, 2, ours, 8750),
    ]).single;

    test('his side and ours are counted apart', () {
      expect(first.weOwe, 17600);
      expect(first.heOwes, 8750);
    });

    test('and the run moved the account by the difference', () {
      expect(first.net, 8850);
    });

    test('a run that went the other way reads as a minus', () {
      final r = runsOf([
        e(2026, 11, 2, his, 1000),
        e(2026, 11, 3, ours, 4000),
      ]).single;
      expect(r.net, -3000);
    });

    test('a line taken off counts for nothing on either side', () {
      final r = runsOf([
        e(2026, 11, 2, his, 9000),
        e(2026, 11, 3, his, 500, gone: true),
        e(2026, 11, 4, ours, 400, gone: true),
      ]).single;
      expect(r.weOwe, 9000);
      expect(r.heOwes, 0);
      expect(r.net, 9000);
    });

    test('a run of nothing but lines taken off comes to nothing', () {
      final r = runsOf([e(2026, 11, 2, his, 9000, gone: true)]).single;
      expect(r.net, 0);
    });
  });

  group('the runs add up to the account', () {
    final all = [
      e(2026, 12, 8, his, 10000),
      e(2026, 12, 2, his, 9000),
      e(2026, 11, 25, ours, 17500),
      e(2026, 11, 15, his, 8600),
      e(2026, 11, 4, his, 7800),
      e(2026, 10, 9, ours, 25000),
    ];

    test('six lines across five runs', () {
      expect(runsOf(all).length, 5);
    });

    test('and the runs together are the whole account', () {
      final runs = runsOf(all);
      final his0 = runs.fold<num>(0, (a, r) => a + r.weOwe);
      final ours0 = runs.fold<num>(0, (a, r) => a + r.heOwes);
      expect(his0, 35400);
      expect(ours0, 42500);
      expect(runs.fold<num>(0, (a, r) => a + r.net), -7100);
    });

    test('two lines ten days apart are in two runs, not one', () {
      final r = runsOf([e(2026, 12, 10, his, 100), e(2026, 12, 11, his, 100)]);
      expect(r.length, 2);
      expect(r.map((x) => x.id).toList(), ['2026-12-2', '2026-12-1']);
    });

    test('a morning and an evening of the same day stay together', () {
      final r = runsOf([
        e(2026, 12, 8, his, 10000),
        e(2026, 12, 8, his, 9600),
      ]).single;
      expect(r.entries.length, 2);
      expect(r.weOwe, 19600);
    });
  });
}
