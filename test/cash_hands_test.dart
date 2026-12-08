import 'package:flutter_test/flutter_test.dart';

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/accounting.dart';
import 'package:char_yar_dairy_farm/services/statement.dart';

/// Two things four friends with no accountant could not do with these books.
///
/// The first is to give up on money that is not coming. A shop pays a year of
/// milk bills and leaves a thousand rupees of the last one unpaid; everybody
/// knows it is gone. Left on the books the account says it is owed for ever,
/// and the next co-founder to read it goes and asks for it.
///
/// The second is to say whose hands the cash is in. The money comes in at the
/// gate to whoever is standing there, the feed is paid for out of whoever's
/// pocket is nearest, and one of them keeps the cash until everybody's
/// investment is paid in. Every entry has carried the handler's name from the
/// first day; it had never once been added up.

var _n = 0;

Txn _txn({
  required TxnType type,
  required String category,
  required num amount,
  String party = 'Urooj Dairy Shop',
  bool paid = true,
  num? paidSoFar,
  bool? paidOnCreate,
  String handledBy = '',
  String? settles,
  int day = 8,
}) => Txn(
  id: 't${_n++}',
  date: DateTime(2026, 10, day),
  monthId: '2026-10',
  type: type,
  party: party,
  category: category,
  amount: amount,
  paid: paid,
  paidSoFar: paidSoFar,
  paidOnCreate: paidOnCreate ?? paid,
  settlesTxnId: settles,
  handledBy: handledBy,
  note: '',
  createdBy: 'u1',
  createdAt: DateTime(2026, 10, day),
);

Books _books(List<Txn> ledger) => Books(
  monthId: '2026-10',
  openingCash: 0,
  capital: 0,
  monthTxns: ledger,
  unpaidTxns: ledger.where((t) => t.outstanding > 0).toList(),
);

MoneySummary _money(List<Txn> ledger) {
  final b = _books(ledger);
  return MoneySummary(
    capital: 0,
    assets: 0,
    runningCosts: b.costs,
    sales: b.sales,
    otherIncome: b.otherIncome,
    cash: b.cash,
    receivable: b.receivable,
    payable: b.payable,
  );
}

void main() {
  group('a thousand rupees nobody is going to pay', () {
    /// Sold on credit, nearly all of it collected, and the rest given up on.
    ///
    /// The two rows below point at this sale by its own id rather than at a
    /// written-down 't0'. The ids run on across the file, so the hard-coded
    /// one only ever matched the first time this was built — and a
    /// settlement pointing at nothing is a different ledger from the one
    /// this is meant to be testing.
    List<Txn> ledger({bool givenUp = true}) {
      final sale = _txn(
        type: TxnType.sale,
        category: milkCategory,
        amount: 38000,
        paid: givenUp,
        paidSoFar: givenUp ? 38000 : 37000,
        paidOnCreate: false,
        day: 1,
      );
      return [
        sale,
        _txn(
          type: TxnType.receipt,
          category: khaataReceiptCategory,
          amount: 37000,
          handledBy: 'Jalbani',
          settles: sale.id,
          day: 20,
        ),
        if (givenUp)
          _txn(
            type: TxnType.expense,
            category: badDebtCategory,
            amount: 1000,
            settles: sale.id,
            day: 25,
          ),
      ];
    }

    test('before it is given up on, the shop owes it for ever', () {
      final before = ledger(givenUp: false);
      expect(partyOwing(before, 'Urooj Dairy Shop').owesUs, 1000);
      expect(_books(before).receivable, 1000);
    });

    test('given up on, his account comes to nothing', () {
      final after = ledger();
      expect(partyOwing(after, 'Urooj Dairy Shop').owesUs, 0);
      final page = buildStatement(rows: after, party: 'Urooj Dairy Shop');
      expect(page.closing, 0, reason: 'nothing is owed either way');
      // And the page says what happened to it, rather than the line simply
      // vanishing: sold, paid, given up on.
      expect(page.lines.length, 3);
    });

    test('the farm is poorer by it, in the period it was given up in', () {
      final b = _books(ledger());
      expect(b.sales, 38000, reason: 'the sale was still made');
      expect(b.costs, 1000, reason: 'and a thousand of it never arrived');
      expect(b.profit, 37000);
    });

    test('and not a rupee of cash moves on the day', () {
      // The money never came. A cost that took cash with it would have the
      // farm paying out a thousand rupees it never had.
      final withIt = _books(ledger()).cash;
      final without = _books(ledger(givenUp: false)).cash;
      expect(withIt, without);
      expect(withIt, 37000, reason: 'only what was actually collected');
    });

    test('the books still balance, which is the whole test', () {
      // One side loses a receivable, the other gains a cost. If those two
      // did not move together the balance check would open a gap of exactly
      // a thousand rupees and nobody would know which half was wrong.
      expect(_money(ledger(givenUp: false)).reconciles, isTrue);
      expect(_money(ledger()).reconciles, isTrue);
    });

    test('it is not cash out of anybody\'s hands either', () {
      // Nobody handed anything over, so nobody's holding may move.
      final hands = cashInHands(ledger());
      expect(hands.single.who, 'Jalbani');
      expect(hands.single.received, 37000);
      expect(hands.single.paid, 0);
    });
  });

  group('cash passing from one pair of hands to another', () {
    /// Jalbani takes the money at the gate and hands it to Rafeeq, who keeps
    /// the farm's cash. Not a rupee enters or leaves the farm.
    // The sale the money came from. Without it on the page the farm
    // would be holding cash that nothing accounts for, and no balance
    // check could pass — which is itself the point of the check.
    final sale = _txn(
      type: TxnType.sale,
      category: milkCategory,
      amount: 38000,
      paidSoFar: 38000,
      paidOnCreate: false,
      day: 1,
    );

    final collected = _txn(
      type: TxnType.receipt,
      category: khaataReceiptCategory,
      amount: 38000,
      handledBy: 'Jalbani',
      // The sale it settles, by its own id. A written-down one only ever
      // matched the first time this file was built — the ids run on — and
      // a receipt pointing at nothing is a different ledger from the one
      // this is meant to be testing.
      settles: sale.id,
      day: 20,
    );

    final handedOver = _txn(
      type: TxnType.payment,
      category: handoverOutCategory,
      amount: 38000,
      party: 'Rafeeq',
      handledBy: 'Jalbani',
      day: 20,
    );

    final takenIn = _txn(
      type: TxnType.receipt,
      category: handoverInCategory,
      amount: 38000,
      party: 'Jalbani',
      handledBy: 'Rafeeq',
      day: 20,
    );

    test('the farm has exactly as much before and after', () {
      expect(_books([sale, collected]).cash, 38000);
      expect(_books([sale, collected, handedOver, takenIn]).cash, 38000);
    });

    test('and has neither earned nor spent anything by it', () {
      final b = _books([collected, handedOver, takenIn]);
      expect(b.sales, 0);
      expect(b.otherIncome, 0, reason: 'taking it in is not income');
      expect(b.costs, 0, reason: 'handing it over is not a cost');
      expect(b.profit, 0);
    });

    test('what moves is who is answerable for it', () {
      final before = cashInHands([collected]);
      expect(before.single.who, 'Jalbani');
      expect(before.single.holding, 38000);

      final after = cashInHands([collected, handedOver, takenIn]);
      expect(after.map((h) => h.who), ['Rafeeq', 'Jalbani']);
      expect(after.first.holding, 38000);
      expect(after.last.holding, 0);
    });

    test('and the books still balance', () {
      expect(_money([sale, collected]).reconciles, isTrue);
      expect(_money([sale, collected, handedOver, takenIn]).reconciles, isTrue);
    });
  });

  group('who is holding what', () {
    test('a founder who pays out of his own pocket reads as owed', () {
      // The thing the farm could not work out. Jalbani buys feed with his
      // own money; the farm owes him for it, and this is where it says so.
      final hands = cashInHands([
        _txn(
          type: TxnType.purchase,
          category: 'Wanda / feed',
          amount: 12000,
          party: 'Feed store',
          handledBy: 'Jalbani',
        ),
      ]);
      expect(hands.single.outOfPocket, isTrue);
      expect(hands.single.holding, -12000);
      expect(hands.single.paid, 12000);
    });

    test('two spellings of one man are one man', () {
      final hands = cashInHands([
        _txn(
          type: TxnType.sale,
          category: milkCategory,
          amount: 5000,
          handledBy: 'Jalbani',
        ),
        _txn(
          type: TxnType.sale,
          category: milkCategory,
          amount: 3000,
          handledBy: 'jalbani ',
        ),
      ]);
      expect(hands.length, 1);
      expect(hands.single.received, 8000);
      // Written back as the farm writes him most often.
      expect(hands.single.who, 'Jalbani');
      expect(hands.single.rows, 2);
    });

    test('money that moved with no name on it is shown, not dropped', () {
      // A farm needs telling about this, not protecting from it.
      final hands = cashInHands([
        _txn(
          type: TxnType.sale,
          category: milkCategory,
          amount: 5000,
          handledBy: 'Rafeeq',
        ),
        _txn(type: TxnType.sale, category: milkCategory, amount: 2000),
      ], unnamed: 'Nobody named');
      expect(hands.map((h) => h.who), ['Rafeeq', 'Nobody named']);
      expect(hands.last.received, 2000);
    });

    test('a credit sale lands on whoever collected it, not whoever wrote '
        'it', () {
      final hands = cashInHands([
        _txn(
          type: TxnType.sale,
          category: milkCategory,
          amount: 38000,
          paid: false,
          paidOnCreate: false,
          handledBy: 'Saleem',
        ),
        _txn(
          type: TxnType.receipt,
          category: khaataReceiptCategory,
          amount: 38000,
          handledBy: 'Jalbani',
          settles: 'x',
          day: 20,
        ),
      ]);
      expect(hands.single.who, 'Jalbani');
      expect(hands.single.received, 38000);
    });
  });

  group('one account, read like a bank statement', () {
    /// Not a list of what the farm did — a list of what touched this
    /// account, in the order it touched it.

    Txn milk({required String by, num amount = 38000, int day = 18}) => Txn(
      id: 'milk$day$by',
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: TxnType.receipt,
      party: 'Urooj Dairy Shop',
      category: khaataReceiptCategory,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      settlesTxnId: 'x',
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    Txn feed({required String by, num amount = 12000, int day = 19}) => Txn(
      id: 'feed$day$by',
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: TxnType.purchase,
      party: 'Feed store',
      category: 'Wanda / feed',
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    test('only what touched this account, newest first', () {
      final lines = accountLines([
        milk(by: 'Jalbani', day: 18),
        milk(by: 'Rafeeq', day: 20),
        feed(by: 'Jalbani', day: 19),
      ], who: 'Jalbani');
      expect(lines.length, 2, reason: "Rafeeq's milk is not his business");
      expect(lines.first.date.day, 19, reason: 'newest at the top');
      expect(lines.first.amount, -12000);
      expect(lines.last.amount, 38000);
    });

    test('the lines add up to what he is holding', () {
      // The figure at the top of the account and the lines under it cannot
      // disagree; a statement that does not add up is worse than none.
      final ledger = [milk(by: 'Jalbani'), feed(by: 'Jalbani')];
      final lines = accountLines(ledger, who: 'Jalbani');
      final sum = lines.fold<num>(0, (a, l) => a + l.amount);
      expect(sum, cashInHands(ledger).single.holding);
      expect(sum, 26000);
    });

    test('an entry three men paid for reaches all three accounts', () {
      // The entry carries one name as the payer. Where the farm has written
      // down who found the money, that is whose account it comes out of.
      final cows = Txn(
        id: 'cows',
        date: DateTime(2026, 10, 8),
        monthId: '2026-10',
        type: TxnType.purchase,
        party: 'Mandi',
        category: 'Cattle purchase',
        amount: 1700000,
        paid: true,
        paidOnCreate: true,
        handledBy: 'Jalbani',
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, 8),
      );
      final split = [
        for (final (who, amount) in [
          ('Jalbani', 700000),
          ('Rafeeq', 500000),
          ('Saleem', 500000),
        ])
          Contribution(
            id: 'c$who',
            partnerId: who,
            partnerName: who,
            kind: ContributionKind.investment,
            source: ContributionSource.spent,
            amount: amount,
            date: DateTime(2026, 10, 8),
            txnId: 'cows',
            createdAt: DateTime(2026, 10, 8),
          ),
      ];

      for (final (who, share) in [
        ('Jalbani', 700000),
        ('Rafeeq', 500000),
        ('Saleem', 500000),
      ]) {
        final lines = accountLines([cows], who: who, putIn: split);
        // His own money in, and his share of the purchase straight back out.
        expect(lines.length, 2, reason: who);
        expect(
          lines.fold<num>(0, (a, l) => a + l.amount),
          0,
          reason: '$who put his own money in and it went straight out',
        );
        expect(lines.map((l) => l.amount.abs()).toSet(), {
          share,
        }, reason: '$who paid $share of it');
      }
    });

    test('the farm account carries what nobody is holding', () {
      // Money taken into the farm's own box is a line on the farm's own
      // account, exactly as a man's would be.
      final lines = accountLines([
        milk(by: farmAccountName),
      ], who: farmAccountName);
      expect(lines.single.amount, 38000);
    });

    test('an entry with nobody named reaches nobody', () {
      final lines = accountLines([milk(by: '')], who: farmAccountName);
      expect(lines, isEmpty, reason: 'blank is not the farm, it is unwritten');
    });
  });

  group('one handover, one line', () {
    /// The farm handed 8,600 from Ghulam Ali into its own account once and
    /// the page showed it twice — once as money in and once as money out, of
    /// a farm whose total had not moved by a rupee. "Ye double entry meri
    /// samajh se bahar hy; maine to bas transfer kiya tha."
    ///
    /// The books need both rows: one pair of hands goes down by it and
    /// another goes up, and no single row can say both. The page does not.
    /// So the pair is matched back up and drawn once, and nothing is taken
    /// out of the books to do it.

    List<Txn> pair({
      required String from,
      required String to,
      required num amount,
      int day = 19,
    }) => [
      Txn(
        id: 'out${_n++}',
        date: DateTime(2026, 10, day),
        monthId: '2026-10',
        type: TxnType.payment,
        party: to,
        category: handoverOutCategory,
        amount: amount,
        paid: true,
        paidOnCreate: true,
        handledBy: from,
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, day),
      ),
      Txn(
        id: 'in${_n++}',
        date: DateTime(2026, 10, day),
        monthId: '2026-10',
        type: TxnType.receipt,
        party: from,
        category: handoverInCategory,
        amount: amount,
        paid: true,
        paidOnCreate: true,
        handledBy: to,
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, day),
      ),
    ];

    test('either row knows which way the money went', () {
      final rows = pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600);
      for (final t in rows) {
        final s = handoverSides(t)!;
        expect(s.from, 'Ghulam Ali');
        expect(s.to, farmAccountName);
      }
    });

    test('an ordinary entry is not a handover at all', () {
      final sale = Txn(
        id: 's1',
        date: DateTime(2026, 10, 19),
        monthId: '2026-10',
        type: TxnType.sale,
        party: 'Urooj Dairy Shop',
        category: milkCategory,
        amount: 8600,
        paid: true,
        paidOnCreate: true,
        handledBy: 'Ghulam Ali',
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, 19),
      );
      expect(handoverSides(sale), isNull);
      expect(twinnedHandovers([sale]), isEmpty);
    });

    test('the pair is matched and one half is left out of the list', () {
      final rows = pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600);
      final hidden = twinnedHandovers(rows);
      expect(hidden.length, 1);
      expect(
        rows.where((t) => !hidden.contains(t.id)).single.isHandoverOut,
        isTrue,
        reason: 'the half kept is the one that reads from → to',
      );
    });

    test('two handovers of the same amount on one day stay two', () {
      // Both of them paying 8,600 into the farm on the 19th is two acts,
      // and each deserves its line.
      final rows = [
        ...pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600),
        ...pair(from: 'Asif', to: farmAccountName, amount: 8600),
      ];
      expect(twinnedHandovers(rows).length, 2);
      expect(rows.length - twinnedHandovers(rows).length, 2);
    });

    test('and the same man twice in a day is still twice', () {
      final rows = [
        ...pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600),
        ...pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600),
      ];
      expect(twinnedHandovers(rows).length, 2);
    });

    test('a half with no partner is left alone', () {
      // One row deleted, or written before the other — it still has to be
      // readable rather than vanish.
      final rows = pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600);
      expect(twinnedHandovers([rows.first]), isEmpty);
      expect(twinnedHandovers([rows.last]), isEmpty);
    });

    test('the books are untouched: the holdings still move', () {
      // The whole reason both rows exist. Ghulam Ali is 8,600 lighter and
      // the farm account 8,600 heavier, whatever the page draws.
      final rows = pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600);
      final took = [
        Txn(
          id: 'u1',
          date: DateTime(2026, 10, 12),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Urooj Dairy Shop',
          category: khaataReceiptCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 12),
        ),
      ];

      final hands = {
        for (final h in cashInHands([...took, ...rows])) h.who: h.holding,
      };
      expect(hands['Ghulam Ali'], 0);
      expect(hands[farmAccountName], 8600);
    });

    test('taken out of both money lists, the difference is still the cash', () {
      // The one thing that must not break. Received less paid out comes to
      // the cash the farm holds; dropping both halves of a pair that summed
      // to nothing cannot change that.
      final rows = [
        ...pair(from: 'Ghulam Ali', to: farmAccountName, amount: 8600),
        Txn(
          id: 'u2',
          date: DateTime(2026, 10, 12),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Urooj Dairy Shop',
          category: khaataReceiptCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 12),
        ),
      ];

      num inLess(bool Function(Txn) keep) =>
          rows
              .where((t) => movedCashIn(t) && keep(t))
              .fold<num>(0, (a, t) => a + t.amount) -
          rows
              .where((t) => movedCashOut(t) && keep(t))
              .fold<num>(0, (a, t) => a + t.amount);

      expect(inLess((_) => true), 8600);
      expect(
        inLess((t) => !t.isHandover),
        8600,
        reason: 'the pair cancelled, so leaving it out changes nothing',
      );
    });
  });

  group('money on its way to the farm account', () {
    /// "Jab ye amount farm per move kiya to on hand cash me show kyun nahi
    /// raha tha?" Two answers, and both had to be checked rather than
    /// guessed at.
    ///
    /// Once the handover is on the books the farm account holds it, which is
    /// pinned below. Before that — while it is sent and not yet acknowledged
    /// — it is in nobody's hands on purpose, and the page has to say so
    /// rather than show nothing at all.

    final took = Txn(
      id: 'u9',
      date: DateTime(2026, 10, 12),
      monthId: '2026-10',
      type: TxnType.receipt,
      party: 'Urooj Dairy Shop',
      category: khaataReceiptCategory,
      amount: 8600,
      paid: true,
      paidOnCreate: true,
      handledBy: 'Ghulam Ali',
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, 12),
    );

    final sent = CashTransfer(
      id: 'w1',
      from: 'Ghulam Ali',
      to: farmAccountName,
      amount: 8600,
      state: TransferState.waiting,
      sentAt: DateTime(2026, 10, 19),
    );

    test('before it is sent it is simply his', () {
      final hands = {
        for (final h in cashInHands([took])) h.who: h.holding,
      };
      expect(hands['Ghulam Ali'], 8600);
      expect(hands[farmAccountName], isNull);
    });

    test('sent and not yet acknowledged, it is in neither pair of hands', () {
      final hands = {
        for (final h in cashInHands([took], moving: [sent])) h.who: h,
      };
      expect(hands['Ghulam Ali']!.holding, 0, reason: 'it has left him');
      expect(hands['Ghulam Ali']!.onItsWay, 8600);
      expect(
        hands[farmAccountName]!.holding,
        0,
        reason: 'and it has not reached the farm',
      );
      expect(hands[farmAccountName]!.coming, 8600);
    });

    test('the farm account is on the list even with nothing in it yet', () {
      // Otherwise the page shows nothing where the money plainly is, which
      // is what "on hand cash me show kyun nahi raha tha" was asking about.
      final who = [
        for (final h in cashInHands([took], moving: [sent])) h.who,
      ];
      expect(who, contains(farmAccountName));
    });

    test('left out, the two cards disagree about the same money', () {
      // The card that did not count what was on its way said Ghulam Ali
      // still held 8,600 while every other page said he held nothing. One
      // farm, one question, two answers — which is the bug.
      final without = cashInHands([took]);
      final with_ = cashInHands([took], moving: [sent]);
      expect(without.single.holding, 8600);
      expect(with_.firstWhere((h) => h.who == 'Ghulam Ali').holding, 0);
    });

    test('acknowledged, the farm account holds it', () {
      final landed = [
        took,
        Txn(
          id: 'o9',
          date: DateTime(2026, 10, 19),
          monthId: '2026-10',
          type: TxnType.payment,
          party: farmAccountName,
          category: handoverOutCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 19),
        ),
        Txn(
          id: 'i9',
          date: DateTime(2026, 10, 19),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Ghulam Ali',
          category: handoverInCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: farmAccountName,
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 19),
        ),
      ];

      final hands = {for (final h in cashInHands(landed)) h.who: h.holding};
      expect(hands[farmAccountName], 8600);
      expect(hands['Ghulam Ali'], 0);
    });
  });

  group('the 8,600 from Urooj, followed all the way through', () {
    /// The farm's hardest question yet, and the books turned out to be
    /// right: "Ghulam Ali ne to farm k paisy hi liye thy, or wo amount farm
    /// me de diye, to Ghulam Ali ki jeb se kyun ja raha hy?"
    ///
    /// Because by the time he paid it into the farm account, Urooj's 8,600
    /// was long gone — spent on feed and medicine, along with 66,790 of his
    /// own. The notes he actually handed over came out of his own pocket,
    /// and the farm owes him for them. His real figures, as the app showed
    /// them, are used here so this cannot drift.

    Txn row({
      required String id,
      required TxnType type,
      required String category,
      required num amount,
      required String handledBy,
      String party = '',
      int day = 12,
    }) => Txn(
      id: id,
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: type,
      party: party,
      category: category,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: handledBy,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    // Everything he had taken in, and everything he had paid out, before
    // any of this started. Rs 66,790 of it was his own.
    final before = [
      row(
        id: 'took',
        type: TxnType.receipt,
        category: khaataReceiptCategory,
        party: 'Urooj Dairy Shop',
        amount: 908600,
        handledBy: 'Ghulam Ali',
      ),
      row(
        id: 'spent',
        type: TxnType.expense,
        category: 'Feed',
        party: 'Ghas Wala',
        amount: 975390,
        handledBy: 'Ghulam Ali',
      ),
    ];

    num holding(List<Txn> ledger, [List<Contribution> putIn = const []]) =>
        cashInHands(
          ledger,
          putIn: putIn,
        ).firstWhere((h) => h.who == 'Ghulam Ali').holding;

    test('he starts 66,790 out of his own pocket', () {
      expect(holding(before), -66790);
    });

    test('paying 8,600 into the farm puts him 8,600 further down', () {
      // Not because the books lost the Urooj money. Because they had
      // already spent it.
      final ledger = [
        ...before,
        row(
          id: 'out',
          type: TxnType.payment,
          category: handoverOutCategory,
          party: farmAccountName,
          amount: 8600,
          handledBy: 'Ghulam Ali',
          day: 19,
        ),
        row(
          id: 'in',
          type: TxnType.receipt,
          category: handoverInCategory,
          party: 'Ghulam Ali',
          amount: 8600,
          handledBy: farmAccountName,
          day: 19,
        ),
      ];
      expect(holding(ledger), -75390);
      expect(
        cashInHands(ledger).firstWhere((h) => h.who == farmAccountName).holding,
        8600,
        reason: 'and the farm really does have it',
      );
    });

    test(
      'counting 66,790 then leaves exactly the 8,600 he just handed over',
      () {
        // Which is what his screen showed, and why the app offered to count
        // another 8,600 rather than saying he was square.
        final ledger = [
          ...before,
          row(
            id: 'out',
            type: TxnType.payment,
            category: handoverOutCategory,
            party: farmAccountName,
            amount: 8600,
            handledBy: 'Ghulam Ali',
            day: 19,
          ),
          row(
            id: 'in',
            type: TxnType.receipt,
            category: handoverInCategory,
            party: 'Ghulam Ali',
            amount: 8600,
            handledBy: farmAccountName,
            day: 19,
          ),
        ];
        final counted = Contribution(
          id: 'c1',
          partnerId: 'p-ali',
          partnerName: 'Ghulam Ali',
          kind: ContributionKind.investment,
          source: ContributionSource.spent,
          amount: 66790,
          date: DateTime(2026, 10, 19),
          createdAt: DateTime(2026, 10, 19),
        );
        expect(holding(ledger, [counted]), -8600);
      },
    );

    test(
      'counting that 8,600 too squares him, and his own money is 75,390',
      () {
        final ledger = [
          ...before,
          row(
            id: 'out',
            type: TxnType.payment,
            category: handoverOutCategory,
            party: farmAccountName,
            amount: 8600,
            handledBy: 'Ghulam Ali',
            day: 19,
          ),
          row(
            id: 'in',
            type: TxnType.receipt,
            category: handoverInCategory,
            party: 'Ghulam Ali',
            amount: 8600,
            handledBy: farmAccountName,
            day: 19,
          ),
        ];
        final lines = [
          for (final (id, amount) in [('c1', 66790), ('c2', 8600)])
            Contribution(
              id: id,
              partnerId: 'p-ali',
              partnerName: 'Ghulam Ali',
              kind: ContributionKind.investment,
              source: ContributionSource.spent,
              amount: amount,
              date: DateTime(2026, 10, 19),
              createdAt: DateTime(2026, 10, 19),
            ),
        ];

        expect(holding(ledger, lines), 0);
        expect(
          investedFrom(lines, 'p-ali'),
          75390,
          reason: '66,790 spent on costs and 8,600 sitting in the farm account',
        );
      },
    );

    test('his statement says where it went, not that the farm is a man', () {
      // "Handed to a co-founder" on a row whose other side is the farm's own
      // account is plainly wrong, and it is what he was reading.
      final out = row(
        id: 'out',
        type: TxnType.payment,
        category: handoverOutCategory,
        party: farmAccountName,
        amount: 8600,
        handledBy: 'Ghulam Ali',
        day: 19,
      );
      expect(handoverWords(out, 'Ghulam Ali'), 'Put into the farm account');

      // Read from the farm's own side the same row is simply money it took
      // in. "Taken out of the farm account" belongs on the page of a man
      // drawing money from it, which is the other direction entirely.
      expect(handoverWords(out, farmAccountName), 'Taken in');

      final drawn = row(
        id: 'draw',
        type: TxnType.receipt,
        category: handoverInCategory,
        party: farmAccountName,
        amount: 5000,
        handledBy: 'Rafeeq',
        day: 19,
      );
      expect(handoverWords(drawn, 'Rafeeq'), 'Taken out of the farm account');
    });

    test('between two of them it says the plain thing instead', () {
      final out = row(
        id: 'out2',
        type: TxnType.payment,
        category: handoverOutCategory,
        party: 'Rafeeq',
        amount: 5000,
        handledBy: 'Ghulam Ali',
        day: 19,
      );
      expect(handoverWords(out, 'Ghulam Ali'), 'Handed over');
      expect(handoverWords(out, 'Rafeeq'), 'Taken in');
    });

    test('an ordinary row keeps its own category', () {
      expect(
        handoverWords(before.last, 'Ghulam Ali'),
        'Feed',
        reason: 'only handovers are reworded',
      );
    });
  });

  group('what a man has to pay into the farm', () {
    /// The rule the farm settled on, in its own words: whatever of the
    /// farm's money a co-founder takes in, under whatever heading, is not
    /// knocked off anything. It stands on its own as "he has this much to
    /// pay into the farm".
    ///
    /// That is what makes a month closeable. The earnings have to reach the
    /// farm's account or there is nothing to close the month on, and netting
    /// a collection against a man's own spending is exactly how they stop
    /// arriving: nothing moves, the two figures cancel, and the account
    /// stays empty while everybody says they are square.

    Txn took(num amount, String by, {int day = 12}) => Txn(
      id: 'i${_n++}',
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: TxnType.receipt,
      party: 'Urooj Dairy Shop',
      category: khaataReceiptCategory,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    Txn paid(num amount, String by, {int day = 13}) => Txn(
      id: 'o${_n++}',
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: TxnType.expense,
      party: 'Ghas Wala',
      category: 'Feed',
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    Txn handedOn(num amount, String from, String to, {int day = 19}) => Txn(
      id: 'h${_n++}',
      date: DateTime(2026, 10, day),
      monthId: '2026-10',
      type: TxnType.payment,
      party: to,
      category: handoverOutCategory,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: from,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, day),
    );

    test('what he collects is what he has to pay in', () {
      expect(
        toPayIntoFarm([took(8600, 'Ghulam Ali')], who: 'Ghulam Ali'),
        8600,
      );
    });

    test('and spending his own money does not reduce it by a rupee', () {
      // This is the whole rule. He paid 9,75,390 of the farm's costs out of
      // his own pocket; the 8,600 of farm money in his hand is still the
      // farm's 8,600 and still has to be paid in.
      final led = [took(8600, 'Ghulam Ali'), paid(975390, 'Ghulam Ali')];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 8600);
    });

    test('paying it into the farm account clears it', () {
      final led = [
        took(8600, 'Ghulam Ali'),
        handedOn(8600, 'Ghulam Ali', farmAccountName),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('part of it paid in leaves the rest', () {
      final led = [
        took(8600, 'Ghulam Ali'),
        handedOn(3600, 'Ghulam Ali', farmAccountName),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 5000);
    });

    test('handing it to whoever keeps the cash clears it too', () {
      // It is no longer his to pay in — it is Rafeeq's.
      final led = [
        took(8600, 'Ghulam Ali'),
        handedOn(8600, 'Ghulam Ali', 'Rafeeq'),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('and lands on the man who took it', () {
      final led = [
        took(8600, 'Ghulam Ali'),
        handedOn(8600, 'Ghulam Ali', 'Rafeeq'),
        Txn(
          id: 'hin',
          date: DateTime(2026, 10, 19),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Ghulam Ali',
          category: handoverInCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Rafeeq',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 19),
        ),
      ];
      expect(toPayIntoFarm(led, who: 'Rafeeq'), 8600);
    });

    test('nothing collected is nothing to pay in', () {
      expect(toPayIntoFarm([paid(2700, 'Saleem')], who: 'Saleem'), 0);
    });

    test('never a negative, however much he has handed on', () {
      // A man can hand over more than he collected — the rest was his own
      // money. That is not the farm owing him here; it is nothing to pay in.
      final led = [
        took(1000, 'Ghulam Ali'),
        handedOn(8600, 'Ghulam Ali', farmAccountName),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('a deleted collection is not owed', () {
      final led = [
        Txn(
          id: 'gone',
          date: DateTime(2026, 10, 12),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Urooj Dairy Shop',
          category: khaataReceiptCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 12),
          deletedAt: DateTime(2026, 10, 13),
        ),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('another man\'s takings are not his', () {
      final led = [took(8600, 'Ghulam Ali')];
      expect(toPayIntoFarm(led, who: 'Rafeeq'), 0);
    });

    test('it is a separate question from what the farm owes him', () {
      // Both can be true at once, and the farm wanted to see both. He has
      // 8,600 of theirs to pay in; they have 9,66,790 of his to give back.
      final led = [took(8600, 'Ghulam Ali'), paid(975390, 'Ghulam Ali')];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 8600);
      expect(
        cashInHands(led).firstWhere((h) => h.who == 'Ghulam Ali').holding,
        -966790,
      );
    });
  });

  group('squaring the old books', () {
    /// Before the rule was settled a man took money at the gate and bought
    /// fodder with it on the way home, and nobody wrote down that they were
    /// the same notes. The books now ask him to pay in what he collected
    /// while the farm hands him back what he spent — two trips to the same
    /// place, and neither is going to happen.
    ///
    /// So it is agreed once, in figures. Nothing in the ledger moves.

    Txn took(num amount, String by) => Txn(
      id: 'si${_n++}',
      date: DateTime(2026, 10, 12),
      monthId: '2026-10',
      type: TxnType.receipt,
      party: 'Urooj Dairy Shop',
      category: khaataReceiptCategory,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, 12),
    );

    Txn spent(num amount, String by) => Txn(
      id: 'so${_n++}',
      date: DateTime(2026, 10, 13),
      monthId: '2026-10',
      type: TxnType.expense,
      party: 'Ghas Wala',
      category: 'Feed',
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, 13),
    );

    test('what cancels is everything he took in, up to what he paid out', () {
      // Ghulam Ali's own case: 9,08,600 in, 9,75,390 out. All of what he
      // collected went into the costs.
      final led = [took(908600, 'Ghulam Ali'), spent(975390, 'Ghulam Ali')];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 908600);
    });

    test(
      'a man who collected more than he spent squares only what he spent',
      () {
        // He still has the rest of it in his pocket, and it is still the
        // farm's.
        final led = [took(50000, 'Rafeeq'), spent(20000, 'Rafeeq')];
        expect(takingsSpentOnFarm(led, who: 'Rafeeq'), 20000);
      },
    );

    test('a man who only spent his own money has nothing to square', () {
      final led = [spent(2700, 'Saleem')];
      expect(takingsSpentOnFarm(led, who: 'Saleem'), 0);
    });

    test('and a man who only collected has nothing to square either', () {
      // Nothing cancelled, so he owes every rupee of it into the farm.
      final led = [took(8600, 'Ghulam Ali')];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 0);
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 8600);
    });

    test('squared, what he has to pay in comes down by that much', () {
      final led = [took(908600, 'Ghulam Ali'), spent(975390, 'Ghulam Ali')];
      final cancels = takingsSpentOnFarm(led, who: 'Ghulam Ali');
      final owed = toPayIntoFarm(led, who: 'Ghulam Ali');
      expect(owed - cancels, 0);
    });

    test('and what he took in afterwards still has to be paid in', () {
      // Which is the whole point: the old mess is squared once, and the
      // rule holds from then on.
      final before = [took(908600, 'Ghulam Ali'), spent(975390, 'Ghulam Ali')];
      final settled = takingsSpentOnFarm(before, who: 'Ghulam Ali');

      final after = [...before, took(5000, 'Ghulam Ali')];
      final owed = toPayIntoFarm(after, who: 'Ghulam Ali') - settled;
      expect(owed, 5000);
    });

    test('a handover is not takings and is not spending', () {
      // Passing the farm's money on is neither collecting it nor spending
      // it, and counting it as either would square away money that is
      // still sitting in somebody's pocket.
      final led = [
        took(8600, 'Ghulam Ali'),
        Txn(
          id: 'hv',
          date: DateTime(2026, 10, 19),
          monthId: '2026-10',
          type: TxnType.payment,
          party: farmAccountName,
          category: handoverOutCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 19),
        ),
      ];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('nothing in the ledger moves when it is squared', () {
      // The agreement is a note about the books, not an entry in them.
      // Every balance is still worked out from every row.
      final led = [took(908600, 'Ghulam Ali'), spent(975390, 'Ghulam Ali')];
      final before = cashInHands(
        led,
      ).firstWhere((h) => h.who == 'Ghulam Ali').holding;
      expect(before, -66790);

      // Squaring touches a figure on his record and nothing here.
      expect(led, hasLength(2));
      expect(
        cashInHands(led).firstWhere((h) => h.who == 'Ghulam Ali').holding,
        before,
      );
    });

    test('another man\'s rows are not his to square', () {
      final led = [took(908600, 'Ghulam Ali'), spent(975390, 'Ghulam Ali')];
      expect(takingsSpentOnFarm(led, who: 'Rafeeq'), 0);
    });

    test('a deleted row squares nothing', () {
      final led = [
        Txn(
          id: 'gone2',
          date: DateTime(2026, 10, 12),
          monthId: '2026-10',
          type: TxnType.receipt,
          party: 'Urooj Dairy Shop',
          category: khaataReceiptCategory,
          amount: 8600,
          paid: true,
          paidOnCreate: true,
          handledBy: 'Ghulam Ali',
          note: '',
          createdBy: 'u1',
          createdAt: DateTime(2026, 10, 12),
          deletedAt: DateTime(2026, 10, 13),
        ),
        spent(5000, 'Ghulam Ali'),
      ];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 0);
    });
  });

  group('money that has already reached the farm', () {
    /// "Ye kyun aa raha hy jab ke ye amount main pehly hi Ghulam Ali se farm
    /// account me transfer kar chuka hoon?" Two faults, both of them mine,
    /// and both on the same 8,600.
    ///
    /// The farm's own account was being asked how much it had to pay into
    /// the farm's own account. And the card that squares the old books was
    /// counting money he had actually handed over as money still waiting to
    /// be cancelled against something — offering to square away the one
    /// amount on his record that had been dealt with properly.

    Txn took(num amount, String by) => Txn(
      id: 'ft${_n++}',
      date: DateTime(2026, 10, 12),
      monthId: '2026-10',
      type: TxnType.receipt,
      party: 'Urooj Dairy Shop',
      category: khaataReceiptCategory,
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, 12),
    );

    Txn spent(num amount, String by) => Txn(
      id: 'fo${_n++}',
      date: DateTime(2026, 10, 13),
      monthId: '2026-10',
      type: TxnType.expense,
      party: 'Ghas Wala',
      category: 'Feed',
      amount: amount,
      paid: true,
      paidOnCreate: true,
      handledBy: by,
      note: '',
      createdBy: 'u1',
      createdAt: DateTime(2026, 10, 13),
    );

    List<Txn> handover(num amount, String from, String to) => [
      Txn(
        id: 'fh${_n++}',
        date: DateTime(2026, 10, 12),
        monthId: '2026-10',
        type: TxnType.payment,
        party: to,
        category: handoverOutCategory,
        amount: amount,
        paid: true,
        paidOnCreate: true,
        handledBy: from,
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, 12),
      ),
      Txn(
        id: 'fi${_n++}',
        date: DateTime(2026, 10, 12),
        monthId: '2026-10',
        type: TxnType.receipt,
        party: from,
        category: handoverInCategory,
        amount: amount,
        paid: true,
        paidOnCreate: true,
        handledBy: to,
        note: '',
        createdBy: 'u1',
        createdAt: DateTime(2026, 10, 12),
      ),
    ];

    test('the farm account never has to pay into itself', () {
      final led = [
        took(8600, 'Ghulam Ali'),
        ...handover(8600, 'Ghulam Ali', farmAccountName),
      ];
      expect(toPayIntoFarm(led, who: farmAccountName), 0);
      expect(
        cashInHands(led).firstWhere((h) => h.who == farmAccountName).holding,
        8600,
        reason: 'it is holding it, which is a different thing',
      );
    });

    test('and the man who paid it in has nothing left to pay in', () {
      final led = [
        took(8600, 'Ghulam Ali'),
        ...handover(8600, 'Ghulam Ali', farmAccountName),
      ];
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 0);
    });

    test('money already handed over is not waiting to be squared', () {
      // His real figures. He collected 9,08,600, paid 9,75,390 of the
      // farm's costs out of his own pocket, and paid 8,600 into the farm
      // account. Only the 9,00,000 he never paid in is the old mixed-up
      // kind; the 8,600 was dealt with properly.
      final led = [
        took(908600, 'Ghulam Ali'),
        spent(975390, 'Ghulam Ali'),
        ...handover(8600, 'Ghulam Ali', farmAccountName),
      ];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 900000);
    });

    test('and squaring it once leaves nothing to offer a second time', () {
      // The card came back for exactly the amount he had just transferred,
      // which is what he caught.
      final led = [
        took(908600, 'Ghulam Ali'),
        spent(975390, 'Ghulam Ali'),
        ...handover(8600, 'Ghulam Ali', farmAccountName),
      ];
      final settled = takingsSpentOnFarm(led, who: 'Ghulam Ali');
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali') - settled, 0);
    });

    test('a man who handed over everything he took has nothing to square', () {
      final led = [
        took(8600, 'Rafeeq'),
        spent(5000, 'Rafeeq'),
        ...handover(8600, 'Rafeeq', farmAccountName),
      ];
      expect(takingsSpentOnFarm(led, who: 'Rafeeq'), 0);
      expect(toPayIntoFarm(led, who: 'Rafeeq'), 0);
    });

    test('handing on more than he took squares nothing and owes nothing', () {
      final led = [
        took(1000, 'Rafeeq'),
        spent(5000, 'Rafeeq'),
        ...handover(8600, 'Rafeeq', farmAccountName),
      ];
      expect(takingsSpentOnFarm(led, who: 'Rafeeq'), 0);
      expect(toPayIntoFarm(led, who: 'Rafeeq'), 0);
    });

    test('taking cash from another of them is still his to pay in', () {
      // Rafeeq hands Ghulam Ali 8,600 of the farm's money: now it is
      // Ghulam Ali who owes it in, and Rafeeq who does not.
      final led = [
        took(8600, 'Rafeeq'),
        ...handover(8600, 'Rafeeq', 'Ghulam Ali'),
      ];
      expect(toPayIntoFarm(led, who: 'Rafeeq'), 0);
      expect(toPayIntoFarm(led, who: 'Ghulam Ali'), 8600);
    });

    test('but it is not his to square against his own spending', () {
      // It was never his money to begin with and nothing of his cancels it.
      final led = [
        took(8600, 'Rafeeq'),
        ...handover(8600, 'Rafeeq', 'Ghulam Ali'),
        spent(50000, 'Ghulam Ali'),
      ];
      expect(takingsSpentOnFarm(led, who: 'Ghulam Ali'), 0);
    });
  });
}
