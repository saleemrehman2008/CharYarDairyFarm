// Which lines on the other farm's account are rupees that actually moved.
//
// Every line used to be drawn in the colour the app uses for money that has
// changed hands, so a hundred and twenty-five lines of standing debt read as
// a hundred and twenty-five payments made — on a page whose whole job is
// saying what is still owed.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry line(FarmReason reason, {FarmSide? side}) => FarmEntry(
  id: reason.id,
  date: DateTime(2026, 12, 8),
  side: side ?? reason.usually,
  reason: reason,
  amount: 10000,
  note: '',
  byName: 'Saleem',
  createdAt: DateTime(2026, 12, 8),
);

void main() {
  group('rupees that moved', () {
    test('money handed over to him really moved', () {
      expect(line(FarmReason.handedOver).moved, isTrue);
    });

    test('and money taken from him did too', () {
      expect(line(FarmReason.tookFromHim).moved, isTrue);
    });
  });

  group('claims still standing', () {
    test('his milk the farm collected has not been paid to him', () {
      expect(line(FarmReason.milkMoney).moved, isFalse);
    });

    test('feed bought for his cattle is still owed back', () {
      expect(line(FarmReason.feed).moved, isFalse);
    });

    test('his share of the rent is still owed back', () {
      expect(line(FarmReason.rent).moved, isFalse);
    });

    test('and his share of the advance', () {
      expect(line(FarmReason.advance).moved, isFalse);
    });

    test('a buyer security that went to him is still a claim', () {
      expect(line(FarmReason.security).moved, isFalse);
    });

    test('and anything else is too, until somebody settles up', () {
      expect(line(FarmReason.other).moved, isFalse);
    });
  });

  group('only the two handovers, whichever way they point', () {
    test('exactly two reasons out of eight are money that moved', () {
      final moved = FarmReason.values.where((r) => line(r).moved).toList();
      expect(moved.length, 2);
      expect(moved, contains(FarmReason.handedOver));
      expect(moved, contains(FarmReason.tookFromHim));
    });

    test('which side the line sits on changes nothing', () {
      expect(
        line(FarmReason.handedOver, side: FarmSide.heOwesUs).moved,
        isTrue,
      );
      expect(
        line(FarmReason.milkMoney, side: FarmSide.heOwesUs).moved,
        isFalse,
      );
    });

    test('a line taken off is read by its reason like any other', () {
      final gone = FarmEntry(
        id: 'x',
        date: DateTime(2026, 12, 8),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 10000,
        note: '',
        byName: 'Saleem',
        createdAt: DateTime(2026, 12, 8),
        isDeleted: true,
      );
      expect(gone.moved, isFalse);
    });

    test('a hundred and twenty-five back-filled milk lines moved nothing', () {
      final book = [
        for (var i = 0; i < 121; i++) line(FarmReason.milkMoney),
        line(FarmReason.advance),
        line(FarmReason.rent),
        line(FarmReason.rent),
      ];
      expect(book.where((e) => e.moved), isEmpty);
    });
  });
}
