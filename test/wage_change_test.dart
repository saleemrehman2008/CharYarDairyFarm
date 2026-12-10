// A wage that changed, and the months behind it that did not.
//
// The farm agreed Rafiq's first cycle at 28,470 and paid every rupee of it.
// His wage then went to 30,000. The app held one wage per man, so it read
// 30,000 back over the settled cycle and made the farm 1,530 short on a
// month both sides had shaken hands on — arrears on a month nobody had
// reopened.
//
// Nobody raises a man's pay meaning to reopen the year behind him.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Employee man({
  required num basic,
  num allowance = 0,
  required DateTime joined,
  DateTime? left,
  List<WageFrom> changes = const [],
}) => Employee(
  id: 'e1',
  name: 'Gawalo Rafiq Jatt',
  basic: basic,
  allowance: allowance,
  joinedOn: joined,
  leftOn: left,
  wageChanges: changes,
  createdAt: joined,
);

void main() {
  group('a man whose wage never changed', () {
    // Everything the app did before this existed, it still does.
    final e = man(basic: 30000, joined: DateTime(2026, 10, 20));

    test('a whole cycle of his own pays the whole wage', () {
      // earnedTo counts his months, not the calendar's: 20 October to
      // 19 November is thirty-one days and one month's pay.
      expect(e.earnedTo(DateTime(2026, 11, 19)), 30000);
    });

    test('and the calendar reckoning pays those days a day at a time', () {
      // payForWindow is the other one, and the two are not the same
      // question: this is what the month rows are built on.
      expect(
        e.payForWindow(
          from: DateTime(2026, 10, 20),
          to: DateTime(2026, 11, 19),
        ),
        31000,
      );
    });

    test('a part of one is counted a day at a time', () {
      expect(
        e.payForWindow(
          from: DateTime(2026, 11, 20),
          to: DateTime(2026, 12, 10),
        ),
        21000,
      );
    });

    test('February pays the same as October', () {
      final f = man(basic: 30000, joined: DateTime(2027, 2, 1));
      expect(
        f.payForWindow(from: DateTime(2027, 2, 1), to: DateTime(2027, 2, 28)),
        30000,
      );
    });

    test('the wage on any day is the wage on the record', () {
      expect(e.monthlyOn(DateTime(2026, 10, 25)), 30000);
      expect(e.monthlyOn(DateTime(2030, 1, 1)), 30000);
    });

    test('and he has no changes to show', () {
      expect(e.changesInOrder, isEmpty);
    });
  });

  group("Rafiq's own case", () {
    // First cycle agreed at 28,470. From 20 November, 30,000 with the
    // allowance counted in.
    final e = man(
      basic: 28470,
      joined: DateTime(2026, 10, 20),
      changes: [WageFrom(from: DateTime(2026, 11, 20), basic: 30000)],
    );

    test('the settled cycle stays settled at 28,470', () {
      expect(e.earnedTo(DateTime(2026, 11, 19)), 28470);
    });

    test('and the cycle after it runs at the new wage', () {
      // 20 November to 19 December, whole, at 30,000 — the two cycles
      // together are 58,470.
      expect(e.earnedTo(DateTime(2026, 12, 19)), 58470);
    });

    test('before the fix it read 51,000, which is the whole of the bug', () {
      final flat = man(basic: 30000, joined: DateTime(2026, 10, 20));
      expect(flat.earnedTo(DateTime(2026, 12, 10)), 51000);
    });

    test('earned to 10 December is 49,470, not 51,000', () {
      // 28,470 for the settled cycle, then 21 days at 1,000.
      expect(e.earnedTo(DateTime(2026, 12, 10)), 49470);
    });

    test('which against 44,470 paid and 16,000 lent is 11,000 over', () {
      expect(e.earnedTo(DateTime(2026, 12, 10)) - 44470 - 16000, -11000);
    });
  });

  group('which wage a day falls under', () {
    final e = man(
      basic: 20000,
      joined: DateTime(2026, 1, 1),
      changes: [
        WageFrom(from: DateTime(2026, 6, 1), basic: 25000),
        WageFrom(from: DateTime(2027, 1, 1), basic: 30000),
      ],
    );

    test('before the first change, the wage on the record', () {
      expect(e.monthlyOn(DateTime(2026, 3, 15)), 20000);
    });

    test('the day a change starts is already on the new wage', () {
      expect(e.monthlyOn(DateTime(2026, 6, 1)), 25000);
    });

    test('the day before it is still on the old one', () {
      expect(e.monthlyOn(DateTime(2026, 5, 31)), 20000);
    });

    test('after the last change it holds', () {
      expect(e.monthlyOn(DateTime(2029, 4, 2)), 30000);
    });

    test('a change dated before he started does not count', () {
      final f = man(
        basic: 20000,
        joined: DateTime(2026, 1, 1),
        changes: [WageFrom(from: DateTime(2025, 6, 1), basic: 9000)],
      );
      expect(f.changesInOrder, isEmpty);
    });

    test('they come back in order however they were put in', () {
      expect(e.changesInOrder.map((w) => w.from.year).toList(), [2026, 2027]);
    });
  });

  group('a change landing in the middle of a month', () {
    // Paid day by day on each side of it: the old rate for the days he
    // worked at it, the new rate for the days he worked at that.
    final e = man(
      basic: 30000,
      joined: DateTime(2026, 1, 1),
      changes: [WageFrom(from: DateTime(2026, 4, 16), basic: 60000)],
    );

    test('neither wage swallows the whole month', () {
      final got = e.payForWindow(
        from: DateTime(2026, 4, 1),
        to: DateTime(2026, 4, 30),
      );
      expect(got, greaterThan(30000));
      expect(got, lessThan(60000));
    });

    test('fifteen days at each rate', () {
      // 15 × 1,000 + 15 × 2,000 = 45,000.
      expect(
        e.payForWindow(from: DateTime(2026, 4, 1), to: DateTime(2026, 4, 30)),
        45000,
      );
    });

    test('the month before is untouched', () {
      expect(
        e.payForWindow(from: DateTime(2026, 3, 1), to: DateTime(2026, 3, 31)),
        30000,
      );
    });

    test('and the month after is wholly on the new wage', () {
      expect(
        e.payForWindow(from: DateTime(2026, 5, 1), to: DateTime(2026, 5, 31)),
        60000,
      );
    });
  });

  group('a wage cut', () {
    test('goes the same way down as up', () {
      final e = man(
        basic: 40000,
        joined: DateTime(2026, 1, 1),
        changes: [WageFrom(from: DateTime(2026, 3, 1), basic: 20000)],
      );
      expect(
        e.payForWindow(from: DateTime(2026, 2, 1), to: DateTime(2026, 2, 28)),
        40000,
      );
      expect(
        e.payForWindow(from: DateTime(2026, 3, 1), to: DateTime(2026, 3, 31)),
        20000,
      );
    });
  });

  group('the allowance moves with it', () {
    final e = man(
      basic: 24000,
      allowance: 4470,
      joined: DateTime(2026, 10, 20),
      changes: [
        WageFrom(from: DateTime(2026, 11, 20), basic: 27000, allowance: 3000),
      ],
    );

    test('before, the old basic and the old allowance', () {
      expect(e.monthlyOn(DateTime(2026, 11, 1)), 28470);
    });

    test('after, both of the new ones', () {
      expect(e.monthlyOn(DateTime(2026, 12, 1)), 30000);
    });
  });

  group('a man who has left', () {
    test('his days stop on the day he stopped, whatever the wage says', () {
      final e = man(
        basic: 30000,
        joined: DateTime(2026, 1, 1),
        left: DateTime(2026, 4, 15),
        changes: [WageFrom(from: DateTime(2026, 4, 1), basic: 60000)],
      );
      // 15 days of April, all on the new wage: 15 × 2,000.
      expect(
        e.payForWindow(from: DateTime(2026, 4, 1), to: DateTime(2026, 4, 30)),
        30000,
      );
    });
  });

  group('what gets written down and read back', () {
    test('a change survives the round trip', () {
      final w = WageFrom(
        from: DateTime(2026, 11, 20),
        basic: 30000,
        allowance: 500,
        why: 'raised after the first month',
      );
      expect(WageFrom.fromMap(w.toMap()), w);
    });

    test('a man with no changes writes an empty list, not a missing one', () {
      final e = man(basic: 30000, joined: DateTime(2026, 1, 1));
      expect(e.toMap()['wageChanges'], isEmpty);
    });
  });

  // The day a change is dated from, and why it is the whole of the
  // question.
  //
  // The farm's wage cycle runs the 20th to the 19th, not the 1st to the
  // 31st. A change dated the 1st of a month therefore lands in the middle
  // of a cycle, and a cycle with a change inside it is paid by the day —
  // which is right, and is not what anybody wanted here. These two tests
  // sit side by side so the figures say it rather than a comment.
  group('a change dated from the wrong day', () {
    final joined = DateTime(2026, 10, 20);

    test('dated from the start of his cycle, the cycle locks', () {
      // What the farm agreed: 28,470 for the first cycle, 30,000 from the
      // 20th of November, which is the day the next one opens.
      final e = man(
        basic: 24000,
        allowance: 4470,
        joined: joined,
        changes: [
          WageFrom(from: DateTime(2026, 11, 20), basic: 24000, allowance: 6000),
        ],
      );
      expect(e.earnedTo(DateTime(2026, 11, 19)), 28470);
      expect(e.earnedTo(DateTime(2026, 12, 10)), 49470);
    });

    test('dated from the 1st, it cuts the cycle in two and pays by day', () {
      // The same two wages, one of them dated nineteen days early. The
      // first cycle is now twelve days at the old wage and nineteen at the
      // new, and comes out 1,561 over the figure both sides agreed.
      final e = man(
        basic: 24000,
        allowance: 6000,
        joined: joined,
        changes: [
          WageFrom(from: DateTime(2026, 11), basic: 24000, allowance: 4470),
        ],
      );
      expect(e.earnedTo(DateTime(2026, 11, 19)), 30031);
      expect(e.earnedTo(DateTime(2026, 12, 10)), 49960);
    });

    test('and the figure the farm is short by is the whole of the fix', () {
      final right = man(
        basic: 24000,
        allowance: 4470,
        joined: joined,
        changes: [
          WageFrom(from: DateTime(2026, 11, 20), basic: 24000, allowance: 6000),
        ],
      );
      final wrong = man(
        basic: 24000,
        allowance: 6000,
        joined: joined,
        changes: [
          WageFrom(from: DateTime(2026, 11), basic: 24000, allowance: 4470),
        ],
      );
      expect(
        wrong.earnedTo(DateTime(2026, 12, 10)) -
            right.earnedTo(DateTime(2026, 12, 10)),
        490,
      );
    });

    test('taking the wrong change off puts him back where he started', () {
      // What the remove on the salary slip does, in the model: the list
      // loses the line and the months read at the wage above them again.
      final wrong = man(
        basic: 24000,
        allowance: 6000,
        joined: joined,
        changes: [
          WageFrom(from: DateTime(2026, 11), basic: 24000, allowance: 4470),
        ],
      );
      final cleared = man(basic: 24000, allowance: 6000, joined: joined);
      expect(wrong.earnedTo(DateTime(2026, 11, 19)), isNot(30000));
      expect(cleared.earnedTo(DateTime(2026, 11, 19)), 30000);
    });
  });
}
