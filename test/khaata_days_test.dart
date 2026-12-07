// The round, twice a day — and the rate settled on afterwards.
//
// The farm sells milk the way the trade works: it goes every morning and
// every evening at whatever rate stands, and every ten days the two of them
// add up the litres and agree what it was worth. So a day has to know which
// milking it came from, and a stretch of days has to be able to take a rate
// agreed after the milk has gone.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Delivery _day(
  int day, {
  String? shift,
  num litres = 5,
  num rate = 200,
  bool billed = false,
  String who = 'c1',
}) {
  final on = DateTime(2026, 11, day);
  return Delivery(
    id: Delivery.idFor(who, on, shift),
    customerId: who,
    customerName: 'Bashir',
    date: on,
    monthId: '2026-11',
    litres: litres,
    rate: rate,
    slot: 'both',
    shift: shift,
    deliveredByName: 'Ghulam Ali',
    billed: billed,
    createdAt: on,
  );
}

void main() {
  group('a day knows which milking it came from', () {
    test('morning and evening are two ids, never one', () {
      final m = _day(4, shift: 'morning');
      final e = _day(4, shift: 'evening');
      expect(m.id, isNot(e.id));
      expect(m.id, 'c1_2026-11-04_morning');
      expect(e.id, 'c1_2026-11-04_evening');
    });

    test('so marking the evening cannot wipe the morning', () {
      // The whole reason the id carries it. One record a day was right
      // while the round went out once; it is not right now.
      final both = {_day(4, shift: 'morning').id, _day(4, shift: 'evening').id};
      expect(both.length, 2);
    });

    test('and the same milking marked twice is still one record', () {
      // Two phones on the same round settle on one answer instead of
      // billing the milk twice.
      expect(_day(4, shift: 'morning').id, _day(4, shift: 'morning').id);
    });

    test('a day written before the round counted milkings keeps its id', () {
      // Nothing goes looking for these by id except the marking itself, so
      // they stay exactly where they were and still bill.
      final old = _day(4);
      expect(old.id, 'c1_2026-11-04');
      expect(old.shift, isNull);
    });
  });

  group('what a day is worth', () {
    test('is its own litres at its own rate', () {
      expect(_day(4, litres: 6, rate: 190).amount, 1140);
    });

    test('so two milkings of one day are two amounts', () {
      final m = _day(4, shift: 'morning', litres: 5, rate: 200);
      final e = _day(4, shift: 'evening', litres: 3, rate: 200);
      expect(m.amount + e.amount, 1600);
    });

    test('and a rate agreed afterwards changes what it comes to', () {
      // The litres do not move. Only what a litre was worth.
      final d = _day(4, litres: 5, rate: 200);
      expect(d.amount, 1000);
      final settled = Delivery(
        id: d.id,
        customerId: d.customerId,
        customerName: d.customerName,
        date: d.date,
        monthId: d.monthId,
        litres: d.litres,
        rate: 185,
        slot: d.slot,
        shift: d.shift,
        deliveredByName: d.deliveredByName,
        createdAt: d.createdAt,
      );
      expect(settled.litres, d.litres);
      expect(settled.amount, 925);
    });
  });

  group('ten days, settled at one rate', () {
    // What the sheet works out before anything is written, and what the
    // books will say afterwards.
    final ten = [
      for (var d = 1; d <= 10; d++) ...[
        _day(d, shift: 'morning', litres: 5),
        _day(d, shift: 'evening', litres: 3),
      ],
    ];

    test('is twenty records for ten days of milk twice a day', () {
      expect(ten.length, 20);
    });

    test('and eighty litres', () {
      expect(ten.fold<num>(0, (a, d) => a + d.litres), 80);
    });

    test('worth 16,000 at the rate they went out at', () {
      expect(ten.fold<num>(0, (a, d) => a + d.amount), 16000);
    });

    test('and 14,800 once they settle on 185', () {
      expect(ten.fold<num>(0, (a, d) => a + d.litres * 185), 14800);
    });
  });

  _unpriced();
  _whoMayWrite();

  group('days already on a bill', () {
    test('are known by the flag, whichever way it was set', () {
      expect(_day(4, billed: true).isBilled, isTrue);
      expect(_day(4).isBilled, isFalse);
    });

    test('and are the ones a settlement has to leave alone', () {
      // The customer has been asked for that figure and may be holding a
      // paper with it on. The farm does not get to change it behind him.
      final mixed = [
        _day(1, billed: true),
        _day(2),
        _day(3, billed: true),
        _day(4),
      ];
      final open = mixed.where((d) => !d.isBilled).toList();
      expect(open.length, 2);
      expect(open.map((d) => d.date.day), [2, 4]);
    });
  });
}

// ---------------------------------------------------------------------------
// Milk with no price on it yet.
//
// The farm asked the question that fixed this: "jab me only liters de raha
// hon rate bad me dalna hy to 200 wala rate q show ho raha hy". Marking a
// delivery used to stamp the customer's standing rate onto the day, so every
// day went onto the books at a figure nobody had agreed to. Now a day
// carries litres and nothing else until the two of them settle.
void _unpriced() {
  group('a day with no rate agreed', () {
    final waiting = _day(4, shift: 'morning', litres: 5, rate: 0);

    test('says so, rather than wearing a rate nobody agreed', () {
      expect(waiting.rateAgreed, isFalse);
    });

    test('and is worth nothing on paper, which is the truth', () {
      expect(waiting.amount, 0);
    });

    test('while a day somebody has priced says that instead', () {
      final priced = _day(4, shift: 'morning', litres: 5, rate: 185);
      expect(priced.rateAgreed, isTrue);
      expect(priced.amount, 925);
    });

    test('and the litres are never in doubt either way', () {
      expect(waiting.litres, 5);
      expect(_day(4, litres: 5, rate: 185).litres, 5);
    });
  });

  group('what may go on a bill', () {
    // A bill for milk at no rate is a bill for nothing, handed to somebody
    // who took real milk — and it would take the day off the books while it
    // did, so the milk could never be charged for afterwards.
    final mixed = [
      _day(1, litres: 5, rate: 185),
      _day(2, litres: 5, rate: 0),
      _day(3, litres: 4, rate: 185),
      _day(4, litres: 6, rate: 0),
    ];

    test('is only the days somebody has agreed a rate for', () {
      final billable = mixed.where((d) => d.rateAgreed).toList();
      expect(billable.length, 2);
      expect(billable.map((d) => d.date.day), [1, 3]);
    });

    test('and those come to what they come to', () {
      expect(
        mixed.where((d) => d.rateAgreed).fold<num>(0, (a, d) => a + d.amount),
        1665,
      );
    });

    test('while the unpriced days wait, with their litres intact', () {
      final waiting = mixed.where((d) => !d.rateAgreed).toList();
      expect(waiting.fold<num>(0, (a, d) => a + d.litres), 11);
      expect(waiting.fold<num>(0, (a, d) => a + d.amount), 0);
    });
  });
}

// ---------------------------------------------------------------------------
// Who may change any of it.
//
// The farm said it plainly: founders means the founders who are not silent.
// A silent investor has money in the farm and no hand in running it — he
// reads every figure and moves none of them, which is also why he can never
// be suspected of having moved one.
void _whoMayWrite() {
  group('the silent investor', () {
    test('reads the books like the rest of them', () {
      expect(Role.silent.seesTheBooks, isTrue);
      expect(Role.silent.holdsCapital, isTrue);
    });

    test('and changes nothing at all', () {
      expect(Role.silent.readOnly, isTrue);
      expect(Role.silent.isPartner, isFalse);
    });
  });

  group('the founders who run the farm', () {
    test('are the master and the co-founders, and they may write', () {
      expect(Role.master.isPartner, isTrue);
      expect(Role.investor.isPartner, isTrue);
      expect(Role.master.readOnly, isFalse);
      expect(Role.investor.readOnly, isFalse);
    });

    test('and nobody else is one', () {
      expect(Role.staff.isPartner, isFalse);
      expect(Role.customer.isPartner, isFalse);
      expect(Role.silent.isPartner, isFalse);
    });
  });
}
