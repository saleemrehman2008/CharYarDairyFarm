import 'package:flutter_test/flutter_test.dart';

import 'package:char_yar_dairy_farm/models/models.dart';

/// The other farm's account, which runs both ways.
///
/// Char Yar sells Samad's milk to the same buyers, buys his cattle's feed out
/// of its own account, and carries half the advance on the place the two of
/// them took together. So money owes in both directions at once, and until
/// somebody adds it up neither farm knows which way it points.
///
/// Today that sum exists nowhere. Samad's milk money — 5,70,400 of it by his
/// own spreadsheet — is in no book, and the 29,700 of feed Char Yar paid for
/// his cattle survives only as a sentence inside the note of one entry. The
/// arithmetic below is what replaces the sentence.
FarmEntry entry({
  required FarmSide side,
  required FarmReason reason,
  required num amount,
  String buyer = '',
  bool deleted = false,
  int day = 1,
}) => FarmEntry(
  id: '$side-$reason-$amount-$day',
  date: DateTime(2026, 12, day),
  side: side,
  reason: reason,
  amount: amount,
  note: '',
  buyerName: buyer,
  byName: 'Ghulam Ali',
  createdAt: DateTime(2026, 12, day),
  isDeleted: deleted,
);

void main() {
  group('which way the account points', () {
    test('his milk is owed to him, the feed we bought is owed to us', () {
      final account = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 181490,
        ),
        entry(side: FarmSide.heOwesUs, reason: FarmReason.feed, amount: 29700),
      ]);

      expect(account.weOwe, 181490);
      expect(account.heOwes, 29700);
      expect(account.balance, 151790);
    });

    test(
      'a balance can point the other way, and says so by going negative',
      () {
        // A month where the farm laid out more on his cattle than his milk
        // brought in. The figure has to be allowed to go through zero, because
        // the day it cannot is the day somebody flips a sign to make it fit.
        final account = FarmAccount('Samad', [
          entry(
            side: FarmSide.weOweHim,
            reason: FarmReason.milkMoney,
            amount: 20000,
          ),
          entry(
            side: FarmSide.heOwesUs,
            reason: FarmReason.feed,
            amount: 29700,
          ),
          entry(
            side: FarmSide.heOwesUs,
            reason: FarmReason.rent,
            amount: 17500,
          ),
        ]);

        expect(account.balance, -27200);
      },
    );

    test('an empty account owes nothing in either direction', () {
      const account = FarmAccount('Samad', []);

      expect(account.weOwe, 0);
      expect(account.heOwes, 0);
      expect(account.balance, 0);
    });

    test('money handed over to him brings the balance down', () {
      final owed = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 181490,
        ),
      ]);
      final settled = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 181490,
        ),
        entry(
          side: FarmSide.heOwesUs,
          reason: FarmReason.handedOver,
          amount: 181490,
          day: 2,
        ),
      ]);

      expect(owed.balance, 181490);
      expect(settled.balance, 0, reason: 'paid in full and square');
    });
  });

  group('a line taken off leaves the figures and stays on the page', () {
    test('it counts for nothing', () {
      final account = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 100000,
        ),
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 50000,
          deleted: true,
          day: 2,
        ),
      ]);

      expect(account.weOwe, 100000);
      expect(account.balance, 100000);
    });

    test('but it is still there to read', () {
      final account = FarmAccount('Samad', [
        entry(
          side: FarmSide.heOwesUs,
          reason: FarmReason.feed,
          amount: 29700,
          deleted: true,
        ),
      ]);

      expect(account.entries.length, 1, reason: 'nothing is ever erased');
      expect(account.live, isEmpty);
      expect(account.balance, 0);
    });

    test('a struck-off line signs as nothing, whichever side it was on', () {
      final his = entry(
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 9999,
        deleted: true,
      );
      final ours = entry(
        side: FarmSide.heOwesUs,
        reason: FarmReason.feed,
        amount: 9999,
        deleted: true,
      );

      expect(his.signed, 0);
      expect(ours.signed, 0);
    });
  });

  group('the balance can be read, not merely believed', () {
    test('it breaks down by why, and the parts come to the whole', () {
      final account = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 570400,
        ),
        entry(side: FarmSide.heOwesUs, reason: FarmReason.feed, amount: 29700),
        entry(side: FarmSide.heOwesUs, reason: FarmReason.rent, amount: 17500),
        entry(
          side: FarmSide.heOwesUs,
          reason: FarmReason.advance,
          amount: 25000,
        ),
        entry(
          side: FarmSide.heOwesUs,
          reason: FarmReason.security,
          amount: 300000,
        ),
      ]);

      expect(account.byReason(FarmReason.milkMoney), 570400);
      expect(account.byReason(FarmReason.feed), -29700);
      expect(account.byReason(FarmReason.security), -300000);

      final parts = account.breakdown;
      expect(parts.length, 5);
      expect(
        parts.values.fold<num>(0, (a, v) => a + v),
        account.balance,
        reason: 'a breakdown that does not add to the balance is a lie',
      );
      expect(account.balance, 198200);
    });

    test('a reason nobody has used is left out of the breakdown', () {
      final account = FarmAccount('Samad', [
        entry(side: FarmSide.heOwesUs, reason: FarmReason.feed, amount: 29700),
      ]);

      expect(account.breakdown.keys, [FarmReason.feed]);
    });

    test('struck-off lines are out of the breakdown too', () {
      final account = FarmAccount('Samad', [
        entry(side: FarmSide.heOwesUs, reason: FarmReason.feed, amount: 29700),
        entry(
          side: FarmSide.heOwesUs,
          reason: FarmReason.rent,
          amount: 17500,
          deleted: true,
          day: 2,
        ),
      ]);

      expect(account.breakdown.keys, [FarmReason.feed]);
      expect(
        account.breakdown.values.fold<num>(0, (a, v) => a + v),
        account.balance,
      );
    });
  });

  group('which buyer a line belongs to', () {
    test('the same milk money through two buyers stays apart', () {
      // The two farms' milk goes out through more than one buyer and through
      // two arrangements — a khaata that is billed every ten days, and the
      // daily milk Amir has had since the start. What comes back comes back
      // per buyer, so a line that cannot name its buyer cannot be checked
      // against what that buyer actually paid.
      final account = FarmAccount('Samad', [
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 181490,
          buyer: 'Aamir Dairy',
        ),
        entry(
          side: FarmSide.weOweHim,
          reason: FarmReason.milkMoney,
          amount: 152800,
          buyer: 'Babar Dero',
          day: 2,
        ),
      ]);

      num forBuyer(String name) => account.live
          .where((e) => e.buyerName == name)
          .fold<num>(0, (a, e) => a + e.amount);

      expect(forBuyer('Aamir Dairy'), 181490);
      expect(forBuyer('Babar Dero'), 152800);
      expect(account.weOwe, 334290);
    });
  });

  group('what the app wrote and what somebody typed', () {
    test('a line with an entry behind it is not by hand', () {
      final fromBooks = FarmEntry(
        id: 'a',
        date: DateTime(2026, 12, 5),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 181490,
        note: '',
        txnId: 't1',
        byName: 'Ghulam Ali',
        createdAt: DateTime(2026, 12, 5),
      );

      expect(fromBooks.byHand, isFalse);
    });

    test('a typed line is, and that is what protects it from a clear-out', () {
      // Switching the other farm on for a trial and then wanting the books
      // back means taking off the lines the app wrote. The ones somebody
      // typed are agreements between the two farms that the app was never
      // told about and could never write again, so they are left alone.
      final typed = entry(
        side: FarmSide.heOwesUs,
        reason: FarmReason.feed,
        amount: 29700,
      );

      expect(typed.byHand, isTrue);
    });

    test('a bill behind a line counts as the app writing it', () {
      final fromBill = FarmEntry(
        id: 'b',
        date: DateTime(2026, 12, 5),
        side: FarmSide.weOweHim,
        reason: FarmReason.milkMoney,
        amount: 93200,
        note: '',
        billId: 'bill1',
        byName: 'Ghulam Ali',
        createdAt: DateTime(2026, 12, 5),
      );

      expect(fromBill.byHand, isFalse);
    });
  });

  group('the switch', () {
    test('the other farm is off until somebody turns it on', () {
      expect(Features.initial.partnerFarm, isFalse);
    });

    test('turning it on turns nothing else on', () {
      final before = Features.initial;
      final after = before.with_(Feature.partnerFarm, true);

      expect(after.partnerFarm, isTrue);
      expect(after.orders, before.orders);
      expect(after.khaata, before.khaata);
      expect(after.rider, before.rider);
      expect(after.cattle, before.cattle);
    });

    test('and it can be turned back off again', () {
      final on = Features.initial.with_(Feature.partnerFarm, true);
      final off = on.with_(Feature.partnerFarm, false);

      expect(off.partnerFarm, isFalse);
      expect(off.cattle, isTrue, reason: 'the rest of the farm is untouched');
    });

    test('the books stay on whatever else is switched off', () {
      final bare = Features.initial
          .with_(Feature.cattle, false)
          .with_(Feature.partnerFarm, false);

      expect(bare.has(Feature.books), isTrue);
    });
  });

  group('a reason opens on the side it usually falls', () {
    test('milk is owed to him, feed and rent are owed to us', () {
      expect(FarmReason.milkMoney.usually, FarmSide.weOweHim);
      expect(FarmReason.feed.usually, FarmSide.heOwesUs);
      expect(FarmReason.rent.usually, FarmSide.heOwesUs);
      expect(FarmReason.advance.usually, FarmSide.heOwesUs);
      expect(FarmReason.security.usually, FarmSide.heOwesUs);
      expect(FarmReason.handedOver.usually, FarmSide.heOwesUs);
    });

    test('but the side on the entry is what is added up', () {
      // The exception turns up soon enough: he hands money back, a rent share
      // turns out to be the farm's after all. A reason that decided the side
      // would have to be argued with instead of simply corrected.
      final against = entry(
        side: FarmSide.weOweHim,
        reason: FarmReason.feed,
        amount: 5000,
      );

      expect(against.reason.usually, FarmSide.heOwesUs);
      expect(against.signed, 5000);
      expect(FarmAccount('Samad', [against]).balance, 5000);
    });
  });
}
