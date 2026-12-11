// The ten-day runs the farm settles in.
//
// The 1st to the 10th, the 11th to the 20th, the 21st to whatever the month
// ends on. Two pages break on these — the other farm's account and the
// ledger — so the break is worked out in one place and pinned here.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/util/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

    test('the 21st to the end of the month is the third', () {
      for (final d in [21, 28, 30, 31]) {
        expect(runPartOf(d), 3, reason: 'day $d');
      }
    });

    test('the 10th and the 11th are never the same run', () {
      expect(
        runIdOf(DateTime(2026, 12, 10)),
        isNot(runIdOf(DateTime(2026, 12, 11))),
      );
    });

    test('the 20th and the 21st are not either', () {
      expect(
        runIdOf(DateTime(2026, 12, 20)),
        isNot(runIdOf(DateTime(2026, 12, 21))),
      );
    });

    test('two days in the same ten are the same run', () {
      expect(runIdOf(DateTime(2026, 12, 2)), runIdOf(DateTime(2026, 12, 9)));
    });

    test('the same day of two months is not', () {
      expect(
        runIdOf(DateTime(2026, 11, 5)),
        isNot(runIdOf(DateTime(2026, 12, 5))),
      );
    });
  });

  group('a run id sorts like a date', () {
    test('a single-digit month is padded', () {
      expect(runIdOf(DateTime(2026, 9, 1)), '2026-09-1');
    });

    test('so September comes before October when sorted as text', () {
      final ids = [
        runIdOf(DateTime(2026, 10, 1)),
        runIdOf(DateTime(2026, 9, 1)),
      ]..sort();
      expect(ids, ['2026-09-1', '2026-10-1']);
    });

    test('and a year boundary sorts the right way round', () {
      final ids = [
        runIdOf(DateTime(2027, 1, 1)),
        runIdOf(DateTime(2026, 12, 1)),
      ]..sort();
      expect(ids, ['2026-12-1', '2027-01-1']);
    });

    test('the three runs of one month sort in order', () {
      final ids = [
        runIdOf(DateTime(2026, 12, 25)),
        runIdOf(DateTime(2026, 12, 5)),
        runIdOf(DateTime(2026, 12, 15)),
      ]..sort();
      expect(ids, ['2026-12-1', '2026-12-2', '2026-12-3']);
    });
  });

  group('the days a run covers', () {
    test('the first is the 1st to the 10th', () {
      expect(runFrom('2026-12-1'), DateTime(2026, 12, 1));
      expect(runTo('2026-12-1'), DateTime(2026, 12, 10));
    });

    test('the second is the 11th to the 20th', () {
      expect(runFrom('2026-12-2'), DateTime(2026, 12, 11));
      expect(runTo('2026-12-2'), DateTime(2026, 12, 20));
    });

    test('the third starts on the 21st', () {
      expect(runFrom('2026-12-3'), DateTime(2026, 12, 21));
    });

    test('and ends where its own month ends, not on the 30th', () {
      expect(runTo('2026-12-3'), DateTime(2026, 12, 31));
      expect(runTo('2026-11-3'), DateTime(2026, 11, 30));
    });

    test('February is not given days it has not got', () {
      expect(runTo('2027-02-3'), DateTime(2027, 2, 28));
    });

    test('a leap February gets its extra day', () {
      expect(runTo('2028-02-3'), DateTime(2028, 2, 29));
    });

    test('December rolls into the next year without losing a day', () {
      expect(runTo('2026-12-3'), DateTime(2026, 12, 31));
    });

    test('every day of a month lands in the run that holds it', () {
      for (var d = 1; d <= 31; d++) {
        final day = DateTime(2026, 12, d);
        final id = runIdOf(day);
        expect(
          day.isBefore(runFrom(id)),
          isFalse,
          reason: 'day $d before its run',
        );
        expect(day.isAfter(runTo(id)), isFalse, reason: 'day $d after its run');
      }
    });

    test('and every day of a short month too', () {
      for (var d = 1; d <= 28; d++) {
        final day = DateTime(2027, 2, d);
        final id = runIdOf(day);
        expect(day.isBefore(runFrom(id)), isFalse, reason: 'day $d');
        expect(day.isAfter(runTo(id)), isFalse, reason: 'day $d');
      }
    });
  });

  group('what a run is called', () {
    test('the days and the month, with no words of its own', () {
      expect(runLabel('2026-12-1'), contains('1–10'));
      expect(runLabel('2026-12-2'), contains('11–20'));
    });

    test('the last run names the month\'s own last day', () {
      expect(runLabel('2026-11-3'), contains('21–30'));
      expect(runLabel('2026-12-3'), contains('21–31'));
      expect(runLabel('2027-02-3'), contains('21–28'));
    });

    test('the short name drops the year', () {
      expect(runLabel('2026-12-1', short: true), isNot(contains('2026')));
    });

    test('the long one keeps it', () {
      expect(runLabel('2026-12-1'), contains('2026'));
    });
  });
}
