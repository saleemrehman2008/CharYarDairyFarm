// A wage goes out in pieces, so the slip has to read month by month.
//
// The farm pays a man five thousand on the 5th, ten on the 28th and the
// rest in the first week of the next month. Every piece is its own entry.
// Asked as one total — "paid him 2,41,000" — nobody can tell which month
// is short, which is the only question anybody opens the page to ask.
//
// Two things these tests hold onto. A month's figures must agree with what
// the salary form itself works out for that month, because a slip that
// says one figure and a form that pays another is how this app would come
// to owe a man money nobody can find. And a wage paid in December against
// November must sit in November — that is what Txn.wageFor is for, and
// entries written before it existed have to fall back to their date
// without dragging the marked ones along with them.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

Employee man({
  num basic = 24000,
  num allowance = 0,
  DateTime? joined,
  DateTime? left,
}) => Employee(
  id: 'e1',
  name: 'Rafiq Jatt',
  basic: basic,
  allowance: allowance,
  joinedOn: joined ?? DateTime(2026, 10, 1),
  leftOn: left,
  createdAt: DateTime(2026, 10, 1),
);

/// A wage entry. [forMonth] is the mark the entry carries; left off, the
/// entry has none and has to be found by its date.
Txn wage(
  DateTime on,
  num amount, {
  String? forMonth,
  String who = 'Rafiq Jatt',
  String id = '',
  String note = '',
}) => Txn(
  id: id.isEmpty ? 'w${on.toIso8601String()}$amount' : id,
  date: on,
  monthId: '${on.year}-${on.month.toString().padLeft(2, '0')}',
  type: TxnType.expense,
  party: who,
  category: salariesCategory,
  amount: amount,
  wageFor: forMonth,
  paid: true,
  paidOnCreate: true,
  note: note,
  createdBy: 'u',
  createdByName: 'Saleem',
  createdAt: on,
);

/// A take-back row: what a wage recovered off an advance already drawn.
Txn tookBack(DateTime on, num amount, {required String offWage}) => Txn(
  id: 'b${on.toIso8601String()}$amount',
  date: on,
  monthId: '${on.year}-${on.month.toString().padLeft(2, '0')}',
  type: TxnType.receipt,
  party: 'Rafiq Jatt',
  category: salaryAdvanceBackCategory,
  amount: amount,
  settlesTxnId: offWage,
  paid: true,
  paidOnCreate: true,
  note: '',
  createdBy: 'u',
  createdAt: on,
);

WageMonth monthOf(List<WageMonth> all, String key) =>
    all.firstWhere((m) => m.key == key);

void main() {
  group('a wage paid in pieces', () {
    final ledger = [
      wage(DateTime(2026, 11, 5), 5000, forMonth: '2026-11'),
      wage(DateTime(2026, 11, 28), 10000, forMonth: '2026-11'),
      wage(DateTime(2026, 12, 3), 9000, forMonth: '2026-11'),
    ];
    final months = wageMonthsFor(ledger, man(), upTo: DateTime(2026, 12, 10));
    final nov = monthOf(months, '2026-11');

    test('all three pieces land in the month they were for', () {
      expect(nov.pieces, 3);
      expect(nov.paid, 24000);
    });

    test('the month is settled', () {
      expect(nov.left, 0);
      expect(nov.settled, isTrue);
    });

    test('the piece paid in December did not land in December', () {
      expect(monthOf(months, '2026-12').paid, 0);
    });

    test('each piece keeps its own day, so he can check it', () {
      expect(nov.parts.map((p) => p.date.day), [5, 28, 3]);
      expect(nov.parts.map((p) => p.amount), [5000, 10000, 9000]);
    });

    test('every piece says it knows its own month', () {
      expect(nov.parts.every((p) => p.carriesItsMonth), isTrue);
    });
  });

  group('a month that is short', () {
    final months = wageMonthsFor(
      [wage(DateTime(2026, 11, 28), 10000, forMonth: '2026-11')],
      man(),
      upTo: DateTime(2026, 12, 10),
    );
    final nov = monthOf(months, '2026-11');

    test('it says what is left', () {
      expect(nov.due, 24000);
      expect(nov.paid, 10000);
      expect(nov.left, 14000);
    });

    test('it is not settled', () {
      expect(nov.settled, isFalse);
    });
  });

  group('a month nothing went out in', () {
    final months = wageMonthsFor(const [], man(), upTo: DateTime(2026, 12, 10));

    test('it is still on the list — that is the point of the page', () {
      expect(months.map((m) => m.key), ['2026-12', '2026-11', '2026-10']);
    });

    test('it owes the whole wage', () {
      expect(monthOf(months, '2026-11').left, 24000);
      expect(monthOf(months, '2026-11').untouched, isTrue);
    });

    test('untouched is not settled', () {
      expect(monthOf(months, '2026-11').settled, isFalse);
    });
  });

  group('the latest month first', () {
    final months = wageMonthsFor(const [], man(), upTo: DateTime(2026, 12, 10));

    test('because that is the one being asked about', () {
      expect(months.first.key, '2026-12');
      expect(months.last.key, '2026-10');
    });
  });

  group('an entry written before the books marked the month', () {
    // No wageFor at all: it has to be found by its date, which puts a
    // November wage paid on 3 December into December. The page says so
    // rather than hiding the guess.
    final months = wageMonthsFor(
      [wage(DateTime(2026, 12, 3), 9000)],
      man(),
      upTo: DateTime(2026, 12, 10),
    );

    test('it falls back to its date', () {
      expect(monthOf(months, '2026-12').paid, 9000);
      expect(monthOf(months, '2026-11').paid, 0);
    });

    test('the piece is marked, so nobody reads the guess as a fact', () {
      expect(monthOf(months, '2026-12').parts.single.carriesItsMonth, isFalse);
    });
  });

  group('marked and unmarked entries in one month', () {
    // The fallback must only pick up rows carrying no mark of their own,
    // or a marked November wage paid in December would be counted twice.
    final months = wageMonthsFor(
      [
        wage(DateTime(2026, 12, 3), 9000, forMonth: '2026-11'),
        wage(DateTime(2026, 12, 6), 4000),
      ],
      man(),
      upTo: DateTime(2026, 12, 10),
    );

    test('the marked one goes to its month', () {
      expect(monthOf(months, '2026-11').paid, 9000);
    });

    test('the unmarked one stays on its date', () {
      expect(monthOf(months, '2026-12').paid, 4000);
    });

    test('neither is counted twice', () {
      expect(wageTotals(months).paid, 13000);
    });
  });

  // A man taken on the 20th is paid 20th to 19th, and the page says so.
  //
  // Cut by the calendar instead, his first wage came out as twelve days of
  // October and a whole November — two lines matching nothing either side
  // ever said, and no payment landing against them cleanly. The farm:
  // "19 Nov tk us ki salary Nov me count hogi".
  group('a man taken on partway through a month', () {
    final who = man(joined: DateTime(2026, 10, 20));
    final months = wageMonthsFor(const [], who, upTo: DateTime(2026, 12, 10));

    test('he has no October at all — his first run ends in November', () {
      expect(months.any((m) => m.key == '2026-10'), isFalse);
    });

    test('November runs 20 October to 19 November', () {
      final nov = monthOf(months, '2026-11');
      expect(nov.from, DateTime(2026, 10, 20));
      expect(nov.to, DateTime(2026, 11, 19));
    });

    test('and it is a whole wage, not a part of one', () {
      final nov = monthOf(months, '2026-11');
      expect(nov.due, 24000);
      expect(nov.partMonth, isFalse);
    });

    test('December opens on the 20th of November', () {
      final dec = monthOf(months, '2026-12');
      expect(dec.from, DateTime(2026, 11, 20));
      expect(dec.to, DateTime(2026, 12, 19));
      expect(dec.running, isTrue);
      // Twenty-one days of an 800-a-day month, to the tenth.
      expect(dec.due, 16800);
    });

    test('nothing before he joined is on the page', () {
      expect(months.any((m) => m.key == '2026-09'), isFalse);
      expect(months.every((m) => !m.from.isBefore(who.joinedOn)), isTrue);
    });

    test('the runs add up to what he has earned', () {
      expect(wageTotals(months).due, who.earnedTo(DateTime(2026, 12, 10)));
    });
  });

  group('a man who has left', () {
    final who = man(
      joined: DateTime(2026, 10, 1),
      left: DateTime(2026, 11, 19),
    );
    final months = wageMonthsFor(const [], who, upTo: DateTime(2026, 12, 10));

    test('the page stops at the month he went', () {
      expect(months.first.key, '2026-11');
      expect(months.any((m) => m.key == '2026-12'), isFalse);
    });

    test('his last month is the days he worked, not a whole wage', () {
      expect(monthOf(months, '2026-11').partMonth, isTrue);
      expect(monthOf(months, '2026-11').due, lessThan(24000));
    });
  });

  group('the allowance is part of the month', () {
    final who = man(basic: 24000, allowance: 3000);
    // Read in December, so November is a month that has finished. A month
    // still running is counted to today and would be short for that
    // reason alone.
    final months = wageMonthsFor(const [], who, upTo: DateTime(2026, 12, 10));

    test('a month is worth the wage and the allowance together', () {
      expect(monthOf(months, '2026-11').due, 27000);
      expect(monthOf(months, '2026-11').fullMonth, 27000);
    });
  });

  group('an advance the wage took back', () {
    final theWage = wage(
      DateTime(2026, 11, 28),
      24000,
      forMonth: '2026-11',
      id: 'wage-nov',
    );
    final months = wageMonthsFor(
      [theWage, tookBack(DateTime(2026, 11, 28), 6000, offWage: 'wage-nov')],
      man(),
      upTo: DateTime(2026, 12, 10),
    );
    final nov = monthOf(months, '2026-11');

    test('the month is still paid in full — the cost did not change', () {
      expect(nov.paid, 24000);
      expect(nov.left, 0);
    });

    test('what it recovered is shown', () {
      expect(nov.advanceOff, 6000);
    });

    test('what he actually took home is the wage less the recovery', () {
      expect(nov.inHand, 18000);
    });
  });

  group('a month paid more than it was worth', () {
    final months = wageMonthsFor(
      [wage(DateTime(2026, 11, 28), 30000, forMonth: '2026-11')],
      man(),
      upTo: DateTime(2026, 12, 10),
    );
    final nov = monthOf(months, '2026-11');

    test('the overpayment is shown rather than swallowed', () {
      // Usually a wage typed against the wrong month, and the only way
      // anybody finds that is by seeing it.
      expect(nov.over, 6000);
    });

    test('left does not go below nothing', () {
      expect(nov.left, 0);
    });
  });

  group('another man on the same ledger', () {
    final months = wageMonthsFor(
      [
        wage(DateTime(2026, 11, 28), 24000, forMonth: '2026-11'),
        wage(
          DateTime(2026, 11, 28),
          18000,
          forMonth: '2026-11',
          who: 'Munawar',
        ),
      ],
      man(),
      upTo: DateTime(2026, 12, 10),
    );

    test('his wage is his own', () {
      expect(monthOf(months, '2026-11').paid, 24000);
    });
  });

  group('a deleted wage', () {
    final months = wageMonthsFor(
      [
        Txn(
          id: 'gone',
          date: DateTime(2026, 11, 28),
          monthId: '2026-11',
          type: TxnType.expense,
          party: 'Rafiq Jatt',
          category: salariesCategory,
          amount: 24000,
          wageFor: '2026-11',
          paid: true,
          deletedAt: DateTime(2026, 11, 29),
          note: '',
          createdBy: 'u',
          createdAt: DateTime(2026, 11, 28),
        ),
      ],
      man(),
      upTo: DateTime(2026, 12, 10),
    );

    test('it is not on the slip', () {
      expect(monthOf(months, '2026-11').paid, 0);
    });
  });

  group('an advance is not a wage', () {
    final months = wageMonthsFor(
      [
        Txn(
          id: 'adv',
          date: DateTime(2026, 11, 5),
          monthId: '2026-11',
          type: TxnType.expense,
          party: 'Rafiq Jatt',
          category: salaryAdvanceCategory,
          amount: 5000,
          paid: true,
          note: '',
          createdBy: 'u',
          createdAt: DateTime(2026, 11, 5),
        ),
      ],
      man(),
      upTo: DateTime(2026, 12, 10),
    );

    test('it does not count as the month being paid', () {
      // An advance is money he drew against the wage, not the wage. It
      // comes off the wage when the wage is paid, and showing it here
      // would say a month was settled that has not been.
      expect(monthOf(months, '2026-11').paid, 0);
      expect(monthOf(months, '2026-11').left, 24000);
    });
  });

  group('the total at the foot', () {
    final ledger = [
      wage(DateTime(2026, 10, 30), 24000, forMonth: '2026-10'),
      wage(DateTime(2026, 11, 28), 10000, forMonth: '2026-11'),
    ];
    final months = wageMonthsFor(ledger, man(), upTo: DateTime(2026, 12, 10));
    final sum = wageTotals(months);

    test('it adds up the same months the page lists', () {
      // October and November whole, and ten days of a December that has
      // not finished — 24,000 + 24,000 + 8,000.
      expect(sum.due, 56000);
      expect(sum.paid, 34000);
    });

    test('what is still owed is the shortfalls added up', () {
      // November short 14,000 and ten days of December untouched at 8,000.
      expect(sum.left, 22000);
    });

    test('a month overpaid does not pay off another month', () {
      // Each month stands on its own: left is floored at zero per month,
      // so 30,000 against November cannot quietly settle December.
      final over = wageTotals(
        wageMonthsFor(
          [wage(DateTime(2026, 11, 28), 30000, forMonth: '2026-11')],
          man(),
          upTo: DateTime(2026, 12, 10),
        ),
      );
      expect(over.left, 32000);
    });
  });

  group('the slip agrees with the salary form', () {
    // The form works a month out as wagePaidSoFar over the calendar month.
    // If these two ever disagree the app shows one figure and pays
    // another, which is the bug this whole field exists to stop.
    final ledger = [
      wage(DateTime(2026, 11, 5), 5000, forMonth: '2026-11'),
      wage(DateTime(2026, 12, 3), 9000, forMonth: '2026-11'),
    ];
    final who = man();

    test('on a month paid partly in the next one', () {
      final fromTheForm = wagePaidSoFar(
        ledger,
        who: who.name,
        wageFor: '2026-11',
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      );
      final fromTheSlip = monthOf(
        wageMonthsFor(ledger, who, upTo: DateTime(2026, 12, 10)),
        '2026-11',
      ).paid;
      expect(fromTheSlip, fromTheForm);
      expect(fromTheSlip, 14000);
    });

    test('and on a man taken on partway through', () {
      // The form asks on his run, because the slip reads him on his run.
      // Asked on the calendar month instead, the form would hand over a
      // figure the slip never shows — which is the bug this group exists
      // to stop, and it had to be chased through a second time when the
      // slip moved onto his own months.
      final joined = man(joined: DateTime(2026, 10, 20));
      final nov = monthOf(
        wageMonthsFor(const [], joined, upTo: DateTime(2026, 12, 10)),
        '2026-11',
      );
      final run = joined.cycleEndingIn(DateTime(2026, 11, 15));
      expect(nov.from, run.from);
      expect(nov.to, run.to);
      expect(nov.due, joined.earnedOver(from: run.from, to: run.to));
      expect(wageToHand(who: joined, from: run.from, to: run.to), nov.due);
    });

    test('and what the form hands over is what the slip says is due', () {
      // Both of them, end to end, on the man the change was made for.
      final rafiq = Employee(
        id: 'r',
        name: 'Rafiq Jatt',
        basic: 24000,
        allowance: 4470,
        joinedOn: DateTime(2026, 10, 20),
        wageChanges: [
          WageFrom(from: DateTime(2026, 11, 20), basic: 24000, allowance: 6000),
        ],
        createdAt: DateTime(2026, 10, 20),
      );
      final run = rafiq.cycleEndingIn(DateTime(2026, 11, 30));
      expect(wageToHand(who: rafiq, from: run.from, to: run.to), 28470);
      expect(
        monthOf(
          wageMonthsFor(const [], rafiq, upTo: DateTime(2026, 12, 10)),
          '2026-11',
        ).due,
        28470,
      );
    });
  });

  // The month nobody has finished working yet.
  //
  // The farm read the slip on the tenth of December and it said the whole
  // of December was due and the farm was 18,470 short on it. Three weeks
  // of that month had not happened. The page exists to say what is owed,
  // and a figure that cannot be owed yet is the one thing it must not say.
  group('the month that is still running', () {
    final months = wageMonthsFor(const [], man(), upTo: DateTime(2026, 12, 10));
    final dec = monthOf(months, '2026-12');

    test('it is counted to today, not to the last of the month', () {
      // 24,000 a month is 800 a day, and ten days of it have happened.
      expect(dec.due, 8000);
      expect(dec.running, isTrue);
    });

    test('and it still knows what a whole one is worth', () {
      expect(dec.fullMonth, 24000);
    });

    test('it is not called a part month — nobody joined or left', () {
      // A part month is a man who was here for some of it. This is a
      // month the calendar has not finished, which is a different thing
      // and reads differently on the page.
      expect(dec.partMonth, isFalse);
    });

    test('a month that has finished is whole, running or not', () {
      expect(monthOf(months, '2026-11').due, 24000);
      expect(monthOf(months, '2026-11').running, isFalse);
    });

    test('on the last day of the month it is the whole month', () {
      final end = wageMonthsFor(const [], man(), upTo: DateTime(2026, 12, 31));
      expect(monthOf(end, '2026-12').due, 24000);
    });

    test('a payment dated later this month still lands in it', () {
      // The month runs to its last day whatever today is — only what he
      // has earned is capped.
      final paid = wageMonthsFor(
        [wage(DateTime(2026, 12, 28), 5000)],
        man(),
        upTo: DateTime(2026, 12, 10),
      );
      expect(monthOf(paid, '2026-12').paid, 5000);
    });
  });

  // A wage marked for a month none of his runs is named after.
  //
  // His runs are named by the month they end in, so a man taken on the
  // 20th of October has no October at all. A wage tagged "2026-10" before
  // the page read him this way matched no run and would have left the page
  // altogether — money that quietly stops being shown is the one failure
  // these books cannot survive.
  group('a wage marked for a month he has none of', () {
    final who = man(joined: DateTime(2026, 10, 20));
    final months = wageMonthsFor(
      [wage(DateTime(2026, 10, 31), 9000, forMonth: '2026-10')],
      who,
      upTo: DateTime(2026, 12, 10),
    );

    test('he still has no October — the run is not invented for it', () {
      expect(months.any((m) => m.key == '2026-10'), isFalse);
    });

    test('the money is shown on the run its own date falls in', () {
      final nov = monthOf(months, '2026-11');
      expect(nov.strays.length, 1);
      expect(nov.strays.single.amount, 9000);
      expect(nov.strays.single.taggedTo, '2026-10');
    });

    test('and it is not counted into that run', () {
      // Counting it would be the app deciding where somebody else's money
      // goes. It is shown so a person can retag it.
      final nov = monthOf(months, '2026-11');
      expect(nov.paid, 0);
      expect(nov.left, 24000);
    });

    test('the card opens, so the money can actually be seen', () {
      final nov = monthOf(months, '2026-11');
      expect(nov.opens, isTrue);
      expect(nov.untouched, isFalse);
    });

    test('nothing goes missing — every wage is somewhere on the page', () {
      final shown = months.fold<num>(
        0,
        (a, m) =>
            a +
            m.parts.fold<num>(0, (b, p) => b + p.amount) +
            m.strays.fold<num>(0, (b, p) => b + p.amount),
      );
      expect(shown, 9000);
    });

    test('a wage tagged to a run he does have is counted normally', () {
      final ok = wageMonthsFor(
        [wage(DateTime(2026, 11, 30), 9000, forMonth: '2026-11')],
        who,
        upTo: DateTime(2026, 12, 10),
      );
      final nov = monthOf(ok, '2026-11');
      expect(nov.paid, 9000);
      expect(nov.strays, isEmpty);
    });
  });
}
