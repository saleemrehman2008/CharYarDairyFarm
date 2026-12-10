// Both farms' milk, out on the same round, to the same buyer.
//
// Hafiz Dairy is not a daily sale — he is on the khaata. Milk goes to him
// every morning and evening from both farms together, and the rate is not
// agreed on the day: every ten days the two of them add up the litres and
// settle on what it was worth. So Samad's share of that milk cannot be a
// figure until the rate lands, and until this existed it never became one
// at all: his litres sat on the round and his account heard nothing.
//
// The farm said it plainly — "mene ye wali sari entry mene khaate me ki hy
// or dono ne hafiz ko hi diya hy per rate abhi fix ni kiya to 10 date ko ek
// sath rate lagaengy".

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/partner_farm_repo.dart';
import 'package:flutter_test/flutter_test.dart';

Delivery day({
  required int d,
  required num litres,
  num otherLitres = 0,
  num rate = 0,
  bool billed = false,
  String shift = 'morning',
}) {
  final on = DateTime(2026, 12, d);
  return Delivery(
    id: Delivery.idFor('hafiz', on, shift),
    customerId: 'hafiz',
    customerName: 'Hafiz Daily Milk Delivery',
    date: on,
    monthId: '2026-12',
    litres: litres,
    otherLitres: otherLitres,
    rate: rate,
    slot: 'both',
    shift: shift,
    deliveredByName: 'Saleem Rehman',
    billed: billed,
    createdAt: on,
  );
}

void main() {
  group('one day of the round', () {
    test('with no rate on it, it is worth nothing to anybody', () {
      final d = day(d: 8, litres: 24, otherLitres: 6);
      expect(d.rateAgreed, isFalse);
      expect(d.amount, 0);
      expect(d.otherAmount, 0);
      expect(d.ourAmount, 0);
    });

    test('and the litres are still whose they were', () {
      final d = day(d: 8, litres: 24, otherLitres: 6);
      expect(d.litres, 24);
      expect(d.otherLitres, 6);
      expect(d.ourLitres, 18);
      expect(d.shared, isTrue);
    });

    test('once a rate lands, both shares come out of the same litres', () {
      final d = day(d: 8, litres: 24, otherLitres: 6, rate: 200);
      expect(d.amount, 4800);
      expect(d.otherAmount, 1200);
      expect(d.ourAmount, 3600);
      expect(d.ourAmount + d.otherAmount, d.amount);
    });

    test('his part is inside the day, never on top of it', () {
      // The buyer took twenty-four litres and owes for twenty-four. Whose
      // cattle they came from is between the two farms.
      final d = day(d: 8, litres: 24, otherLitres: 6, rate: 200);
      expect(d.amount, d.litres * 200);
    });

    test('a day claiming more of his than it has reads as wholly his', () {
      final d = day(d: 8, litres: 20, otherLitres: 30, rate: 200);
      expect(d.ourLitres, 0);
      expect(d.ourAmount, 0);
    });
  });

  group('the ten days the two farms settle', () {
    // The four Hafiz days off the Sheet, as the round holds them: Char Yar's
    // litres and Samad's inside them. 5 Dec 6 L of his, 6 Dec 17, 7 Dec 14,
    // 8 Dec 6 — forty-three litres, which is what his column added up to.
    final stretch = [
      day(d: 5, litres: 20, otherLitres: 6, shift: 'evening'),
      day(d: 6, litres: 30, otherLitres: 8),
      day(d: 6, litres: 21, otherLitres: 9, shift: 'evening'),
      day(d: 7, litres: 26, otherLitres: 9),
      day(d: 7, litres: 22, otherLitres: 5, shift: 'evening'),
      day(d: 8, litres: 24, otherLitres: 6),
    ];

    test('his litres over the stretch are forty-three', () {
      expect(otherFarmOver(stretch, 200).litres, 43);
    });

    test('at 200 that is 8,600, which is what the Sheet said', () {
      expect(otherFarmOver(stretch, 200).amount, 8600);
    });

    test('at the rate they actually agree, it is that rate', () {
      // The whole point: nobody knows the rate on the day. 185 settled on
      // the 10th prices the same litres at 7,955.
      expect(otherFarmOver(stretch, 185).amount, 7955);
      expect(otherFarmOver(stretch, 210).amount, 9030);
    });

    test('with no rate agreed, nothing of his is a figure yet', () {
      final none = otherFarmOver(stretch, 0);
      expect(none.days, 0);
      expect(none.litres, 0);
      expect(none.amount, 0);
    });

    test('it counts the milkings that are his, not the days', () {
      // Six records over four days, every one of them with his milk in it.
      expect(otherFarmOver(stretch, 200).days, 6);
    });

    test('a milking with none of his is not counted at all', () {
      final mixed = [...stretch, day(d: 9, litres: 18)];
      expect(otherFarmOver(mixed, 200).days, 6);
      expect(otherFarmOver(mixed, 200).litres, 43);
    });

    test('a day already billed is left out, as the re-rating leaves it', () {
      // The buyer has a paper with that figure on it. Re-pricing it behind
      // him would make the farm the one that changed — and nothing of his
      // moves on it either.
      final some = [
        day(d: 5, litres: 20, otherLitres: 6, rate: 180, billed: true),
        day(d: 6, litres: 30, otherLitres: 8),
      ];
      expect(otherFarmOver(some, 200).litres, 8);
      expect(otherFarmOver(some, 200).amount, 1600);
    });

    test('and his share never swallows the farm\'s own milk', () {
      final whole = stretch.fold<num>(0, (a, d) => a + d.litres);
      final his = otherFarmOver(stretch, 200).litres;
      expect(his, lessThan(whole));
      expect(whole - his, 100);
    });

    test('nothing of his, and the stretch is the farm\'s own', () {
      final ours = [day(d: 5, litres: 20), day(d: 6, litres: 30)];
      expect(otherFarmOver(ours, 200).amount, 0);
    });

    test('an empty stretch does not throw', () {
      expect(otherFarmOver(const [], 200).amount, 0);
    });
  });

  group('the line his account keeps for a day', () {
    test('it is named after the day, so re-rating rewrites it', () {
      final d = day(d: 8, litres: 24, otherLitres: 6);
      final id = PartnerFarmRepo.khaataLineId(d.id);
      expect(id, 'khaata_hafiz_2026-12-08_morning');
      expect(PartnerFarmRepo.khaataLineId(d.id), id);
    });

    test('morning and evening keep two lines, never one', () {
      final m = day(d: 8, litres: 24, otherLitres: 6);
      final e = day(d: 8, litres: 11, otherLitres: 3, shift: 'evening');
      expect(
        PartnerFarmRepo.khaataLineId(m.id),
        isNot(PartnerFarmRepo.khaataLineId(e.id)),
      );
    });
  });
}
