// Rafiq Jatt, closed off — the case the whole wage-cycle change is for.
//
// He joined on 20 October 2026. The farm agreed his first wage at 24,000
// plus a 4,470 allowance and paid every rupee of it; from 20 November it
// went to 24,000 plus 6,000. He is leaving, and the farm wants the figure
// it ends on to be the figure it has had in its own book all along.
//
// "nov ki salary 24000+4470 per lock kr do ... us k bad next month hum ne
// us ki salary 30k kr di thi" — and then, plainly, what the page has to
// come out at: "jb me aj ka din last kron to wo final balance 11k ka hona
// chahiye".

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:flutter_test/flutter_test.dart';

Employee rafiq() => Employee(
  id: 'rafiq',
  name: 'Gawalo Rafiq Jatt',
  basic: 24000,
  allowance: 4470,
  allowanceFor: 'Milk',
  joinedOn: DateTime(2026, 10, 20),
  wageChanges: [
    WageFrom(from: DateTime(2026, 11, 20), basic: 24000, allowance: 6000),
  ],
  createdAt: DateTime(2026, 10, 20),
);

void main() {
  group('his months are his own, not the calendar\'s', () {
    final months = wageMonthsFor(
      const [],
      rafiq(),
      upTo: DateTime(2026, 12, 10),
    );

    test('there is no October — his first run ends in November', () {
      expect(months.any((m) => m.key == '2026-10'), isFalse);
    });

    test('November is 20 Oct to 19 Nov, and it is 28,470', () {
      final nov = months.firstWhere((m) => m.key == '2026-11');
      expect(nov.from, DateTime(2026, 10, 20));
      expect(nov.to, DateTime(2026, 11, 19));
      expect(nov.due, 28470);
      expect(nov.running, isFalse);
    });

    test('December is 20 Nov to 19 Dec, and is not finished', () {
      final dec = months.firstWhere((m) => m.key == '2026-12');
      expect(dec.from, DateTime(2026, 11, 20));
      expect(dec.to, DateTime(2026, 12, 19));
      expect(dec.running, isTrue);
      // Twenty-one days of a 30,000 month, to the tenth.
      expect(dec.due, 21000);
      expect(dec.fullMonth, 30000);
    });

    test('two runs, newest first', () {
      expect(months.map((m) => m.key).toList(), ['2026-12', '2026-11']);
    });
  });

  group('what the page ends on', () {
    test('earned to the tenth is 49,470', () {
      expect(rafiq().earnedTo(DateTime(2026, 12, 10)), 49470);
    });

    test('the months add up to exactly that', () {
      // The property that matters most: the slip and the settlement are
      // one reckoning, so they can never drift apart and start an
      // argument neither side can win.
      final sum = wageTotals(
        wageMonthsFor(const [], rafiq(), upTo: DateTime(2026, 12, 10)),
      );
      expect(sum.due, 49470);
      expect(sum.due, rafiq().earnedTo(DateTime(2026, 12, 10)));
    });

    test('44,470 paid and 16,000 lent leaves him 11,000 over', () {
      // The figure the farm had in its own book, to the rupee.
      const paid = 44470;
      const advance = 16000;
      expect(rafiq().earnedTo(DateTime(2026, 12, 10)) - paid - advance, -11000);
    });

    test('and a day later it is 10,000, because a day is 1,000', () {
      const paid = 44470;
      const advance = 16000;
      expect(rafiq().earnedTo(DateTime(2026, 12, 11)) - paid - advance, -10000);
    });
  });

  group('the wage the farm actually agreed', () {
    test('his first run is paid at the old allowance', () {
      expect(rafiq().monthlyOn(DateTime(2026, 11, 19)), 28470);
    });

    test('and the run that opens on the 20th at the new one', () {
      expect(rafiq().monthlyOn(DateTime(2026, 11, 20)), 30000);
    });

    test('a raise dated to the start of a run leaves the run behind it', () {
      // The whole of the original bug: one wage per man read 30,000 back
      // over a month both sides had shaken hands on at 28,470.
      expect(rafiq().earnedTo(DateTime(2026, 11, 19)), 28470);
    });

    test('a whole December would be 30,000, not 28,470', () {
      expect(rafiq().earnedTo(DateTime(2026, 12, 19)), 58470);
    });
  });

  group('a man taken on the first is untouched by any of it', () {
    final khameeso = Employee(
      id: 'k',
      name: 'Khameeso',
      basic: 24000,
      allowance: 6000,
      joinedOn: DateTime(2026, 12),
      createdAt: DateTime(2026, 12),
    );

    test('his run is the calendar month', () {
      final months = wageMonthsFor(
        const [],
        khameeso,
        upTo: DateTime(2026, 12, 31),
      );
      final dec = months.firstWhere((m) => m.key == '2026-12');
      expect(dec.from, DateTime(2026, 12));
      expect(dec.to, DateTime(2026, 12, 31));
      expect(dec.due, 30000);
    });
  });
}
