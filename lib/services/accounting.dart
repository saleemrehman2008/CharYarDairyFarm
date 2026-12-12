import '../models/models.dart';

/// The farm's figures, derived from the ledger rather than stored — so a
/// corrected entry immediately corrects every card that shows it.
class Books {
  Books({
    required this.monthId,
    required this.openingCash,
    required this.capital,
    required List<Txn> monthTxns,
    required List<Txn> unpaidTxns,
    this.withRider = 0,
    this.founderFloat = 0,
  }) : // The farm's own sales, which is what the farm's profit is made of.
       //
       // Milk the farm sold for the other farm is money it collected and
       // owes on, never money it earned, so it is not in here. The rupees
       // are still in the farm's hand and the cash figures below still
       // count all of them — see [otherFarmMilk], and [Txn.otherAmount]
       // for why it is said as a part of the row rather than as a row of
       // its own.
       //
       // Every row written before the other farm existed says nothing
       // about it, so this is the figure it has always been.
       sales = monthTxns
           .where((t) => t.type == TxnType.sale)
           .fold<num>(0, (a, t) => a + t.ourAmount),
       // The part of those sales that was the other farm's milk. Kept as
       // its own figure rather than quietly dropped, because the four of
       // them have to be able to see where the difference went.
       otherFarmMilk = monthTxns
           .where((t) => t.type == TxnType.sale)
           .fold<num>(0, (a, t) => a + t.otherAmount),
       // His part of what the farm bought and spent — the feed for his
       // cattle, his share of the rent on the place they took together.
       // Off the costs for the same reason his milk is off the sales, and
       // onto his account as money he owes.
       otherFarmSpent = monthTxns
           .where(
             (t) =>
                 t.type == TxnType.purchase ||
                 (t.type == TxnType.expense && !t.isWageAdvance),
           )
           .fold<num>(0, (a, t) => a + t.otherAmount),
       // The farm's own, like [sales]: wanda bought on one bill for two
       // farms is only the farm's cost as far as its own cattle ate it.
       // The rest is money the other farm owes back, which is on his
       // account, and counting it here would have the farm showing a loss
       // for feed it will be paid for.
       purchases = monthTxns
           .where((t) => t.type == TxnType.purchase)
           .fold<num>(0, (a, t) => a + t.ourAmount),
       // A wage advance is not one of these. It is money lent against a
       // wage still to come, and the cost is that wage, in the month the
       // man worked. Written as an expense until the farm asked for the
       // taking-back to have a row of its own, so it is kept out by what
       // it is rather than by how it was typed — see [Txn.isWageAdvance].
       //
       // The cash still goes, through paidExpenses below. What changes is
       // only whether the month calls it a cost.
       expenses = monthTxns
           .where((t) => t.type == TxnType.expense && !t.isWageAdvance)
           .fold<num>(0, (a, t) => a + t.ourAmount),
       // The farm's own, like [purchases]. A chaff cutter bought on one
       // bill for two farms is the farm's asset only as far as the farm
       // paid for it; his half is money he owes, and it is on his account.
       // Counted in full here it was counted twice — once as a thing the
       // farm owns and once as a thing it is owed.
       assetsBought = monthTxns
           .where((t) => t.isCapitalAsset)
           .fold<num>(0, (a, t) => a + t.ourAmount),
       receipts = _sum(monthTxns, TxnType.receipt),
       loosePayments = monthTxns
           .where((t) => t.isLoosePayment)
           .fold<num>(0, (a, t) => a + t.amount),
       otherIncome = monthTxns
           .where((t) => t.isLooseReceipt)
           .fold<num>(0, (a, t) => a + t.amount),
       payments = _sum(monthTxns, TxnType.payment),
       paidSales = _sum(monthTxns, TxnType.sale, cashAtEntryOnly: true),
       paidPurchases = _sum(monthTxns, TxnType.purchase, cashAtEntryOnly: true),
       // Write-offs are deliberately not in here. An animal coming off the
       // books is a cost, but no rupee moves on the day it is written — the
       // money went when she was bought — so the cash must not see it.
       // Gathered by hand rather than through [_sum] because of the
       // write-offs, and counting what actually moved for the same reason
       // everything else here does — a salary part-paid is cash gone, and
       // the flag alone says it is not.
       paidExpenses = _movedOut(monthTxns, TxnType.expense),
       writeOffs = monthTxns
           .where((t) => t.isWriteOff)
           .fold<num>(0, (a, t) => a + t.amount),
       // What is still owed, not what was booked. An entry half settled is
       // half a receivable; counting the whole of it would have the farm
       // chasing money it has already taken.
       receivable = unpaidTxns
           .where((t) => t.isReceivable)
           .fold<num>(0, (a, t) => a + t.outstanding),
       payable = unpaidTxns
           .where((t) => t.isPayable)
           .fold<num>(0, (a, t) => a + t.outstanding),
       // The other farm's share inside each of those two, in the same
       // place everything else of his sits: inside the parent figure,
       // never on top of it. The farm will collect the whole of what is
       // owed and pay the whole of what it owes — but it is not all the
       // farm's, and the two of them settle on what is left.
       receivableOther = unpaidTxns
           .where((t) => t.isReceivable)
           .fold<num>(0, (a, t) => a + t.otherOutstanding),
       payableOther = unpaidTxns
           .where((t) => t.isPayable)
           .fold<num>(0, (a, t) => a + t.otherOutstanding);

  final String monthId;

  /// Operating cash carried in from the months already closed. Partner capital
  /// is deliberately not folded in here — it is added fresh from [capital], so
  /// a new investment shows up the moment it is entered.
  /// The other farm's milk inside this period's sales — taken off [sales],
  /// and shown beside it so the two figures add up in plain sight.
  final num otherFarmMilk;

  /// His part of what the farm bought and spent — taken off the costs.
  final num otherFarmSpent;

  /// Everything the farm billed, its own milk and the other farm's. What
  /// the buyers owe between them, which is not what the farm earned.
  num get billed => sales + otherFarmMilk;

  /// Everything the farm paid out, its own and his. What left the farm,
  /// which is not what the farm's own month cost.
  num get spent => costs + otherFarmSpent;

  /// Whether the other farm is anywhere in this period's figures, and so
  /// whether there is a second column worth drawing at all.
  bool get hasOtherFarm => otherFarmMilk > 0 || otherFarmSpent > 0;

  final num openingCash;

  /// Money the partners put into the farm from their own pockets. This is what
  /// the first cattle and the first feed are bought with, so it is part of the
  /// balance, not something separate from it.
  ///
  /// Only `invested` counts. Reinvested profit was earned by the farm and is
  /// already sitting in the cash it came from; counting it again would inflate
  /// the balance.
  final num capital;

  /// Cash a rider has taken at doors and not yet handed in.
  ///
  /// The sale is real and the money exists, but it is in somebody's pocket on
  /// a motorcycle, not in the farm's box. Counting it as the farm's own would
  /// say the farm can spend what it cannot reach, so it is held out of [cash]
  /// and shown on its own until a founder takes it in.
  final num withRider;

  /// Co-founders' own money the farm is holding and has to give back.
  ///
  /// A founder pays for a load of feed out of his own pocket. The feed is
  /// the farm's cost and the rupees left the farm's books — but they were
  /// never the farm's rupees, and without this the cash reads short by
  /// exactly what he laid out, every time any of them does it.
  ///
  /// So it goes in the cash, because it is in the box and can be spent, and
  /// it comes off what the farm is worth, because it is owed. The same two
  /// places a customer's security sits, for the same reason.
  final num founderFloat;

  /// Booked this month, paid or not.
  final num sales;
  final num purchases;
  final num expenses;

  /// Cattle and equipment bought this month. The cash for these is gone, but
  /// the farm owns them, so they are not part of [costs].
  final num assetsBought;

  /// Every receipt and payment this month, settlements included — these rows
  /// *are* the moment the money moved, which is exactly what cash wants.
  final num receipts;
  final num payments;

  /// Payments that settle nothing — rent or a bill paid without the cost ever
  /// having been booked. Real money out, so it belongs in [costs].
  final num loosePayments;

  /// Receipts that settle nothing — money in with no sale booked against it.
  ///
  /// The mirror of [loosePayments], and counted the same way round: real
  /// money in, so the profit has to see it. Not folded into [sales], because
  /// nothing was sold and the sales figure has to stay the sales figure.
  final num otherIncome;

  /// Animals that left the farm this period, at what they cost.
  ///
  /// A cost of the period they left in — a buffalo that dies is money the
  /// farm has genuinely lost, and one that is sold has to give up what she
  /// cost before the sale price counts as earnings. Not cash either way.
  final num writeOffs;

  /// Only the entries whose money moved as they were written. An entry booked
  /// on credit is left out here even once it is settled, because its cash is
  /// counted on the settlement row instead — possibly in a later month.
  final num paidSales;
  final num paidPurchases;
  final num paidExpenses;

  /// Cash actually paid out this month, for the balance card.
  num get paidOut => paidPurchases + paidExpenses + payments;

  /// Outstanding across every month, not just this one.
  final num receivable;

  /// How much of [receivable] is the other farm's milk money, which the
  /// farm will be holding for him the moment the buyer pays.
  final num receivableOther;

  /// How much of [payable] is the other farm's share of a bill the farm
  /// will settle whole and then take back off him.
  final num payableOther;

  /// What is still to collect that is the farm's own.
  num get receivableOurs {
    final ours = receivable - receivableOther;
    return ours > 0 ? ours : 0;
  }

  /// What is still to pay that is the farm's own.
  num get payableOurs {
    final ours = payable - payableOther;
    return ours > 0 ? ours : 0;
  }

  final num payable;

  /// What it cost to run the farm this month — feed, salaries, bills, vet.
  /// Cattle and equipment are deliberately left out; see [assetsBought].
  num get costs => purchases + expenses - assetsBought + loosePayments;

  /// Profit for the open month, on an accrual basis. Neither the partners'
  /// capital nor the cattle they bought with it is income or cost, so neither
  /// touches this figure.
  num get profit => sales + otherIncome - costs;

  /// Everything the farm has trading with, including what the partners put in.
  num get cash => capital + founderFloat + operatingCash - withRider;

  /// Cash the farm can actually put its hand on, plus what a rider is still
  /// carrying. This is every rupee the sales have brought in.
  num get cashIncludingRiders => cash + withRider;

  /// The same figure with partner capital taken back out — what the farm has
  /// made or lost in cash terms, which is what carries into the next month.
  num get operatingCash =>
      openingCash +
      paidSales +
      receipts -
      paidPurchases -
      paidExpenses -
      payments;

  /// Bar width on the "Month to date" card.
  double get profitBar =>
      sales <= 0 ? 0 : (profit / sales).clamp(0, 1).toDouble();

  /// What a period close would share out.
  ///
  /// With [arIncluded] the profit is shared as it was earned: a sale made on
  /// credit belongs to the period it was made in, whether the money has
  /// arrived or not, and the receipt that settles it later is not income a
  /// second time.
  ///
  /// Without it, only cash is shared. That needs [carriedReceivable] — what
  /// the period before held back — added in, or the money is taken off on the
  /// way out and never put back on the way in, and a credit sale ends up
  /// shared by nobody, ever. With it the two cancel period by period and every
  /// rupee is shared exactly once.
  ///
  /// [carriedReceivable] comes in either way, and that is the part this used
  /// to get wrong. It was added only when this period was being shared on
  /// cash, so a period shared on cash followed by one shared as earned — and
  /// shared as earned is what the screen offers first — dropped whatever the
  /// first had held back. Fifty thousand rolled forward in September was in
  /// neither September's shares nor October's, and the chain was broken for
  /// good: every partner short his ratio of it, for ever, with no figure
  /// anywhere left saying so.
  ///
  /// It belongs in both because it is not about this period at all. It is
  /// money a period before took off its own shares and promised to the next
  /// one, and that promise is owed whichever way this one is settled.
  num profitToShare({required bool arIncluded, num carriedReceivable = 0}) =>
      carriedReceivable + (arIncluded ? profit : profit - receivable);

  /// What of one kind of row has actually left somebody's hands.
  ///
  /// A write-off is left out on purpose: an animal coming off the books
  /// is a cost, but no rupee moves on the day it is written — the money
  /// went when she was bought — so the cash must not see it.
  static num _movedOut(List<Txn> txns, TxnType type) {
    final onRows = settledByRows(txns);
    return txns
        .where((t) => t.type == type && !t.movedNoCash)
        .fold<num>(
          0,
          (a, t) => a + cashMovedOn(t, alreadyOnARow: onRows[t.id] ?? 0),
        );
  }

  static num _sum(
    List<Txn> txns,
    TxnType type, {
    bool cashAtEntryOnly = false,
  }) {
    final rows = txns.where((t) => t.type == type);
    if (!cashAtEntryOnly) {
      return rows.fold<num>(0, (a, t) => a + t.amount);
    }
    // What has actually passed through somebody's hands, which is not
    // the same question as whether the row is settled. A purchase
    // booked on credit and part-paid afterwards moved what has been
    // paid so far — and that is the case this used to miss entirely,
    // because the flag it read is only true when the whole of a row
    // moved at once. See [cashMovedOn].
    final onRows = settledByRows(txns);
    return rows.fold<num>(
      0,
      (a, t) => a + cashMovedOn(t, alreadyOnARow: onRows[t.id] ?? 0),
    );
  }

  static Books empty(String monthId) => Books(
    monthId: monthId,
    openingCash: 0,
    capital: 0,
    monthTxns: const [],
    unpaidTxns: const [],
  );
}

/// Rows where money actually came in, and rows where it actually went out —
/// every rupee exactly once.
///
/// The farm went looking at its own ledger for "what has come in" and found
/// the same money written twice: a sale on credit, and then the receipt that
/// settled it weeks later. Both rows are right and both have to stay — one
/// is the trade, the other is the day the money arrived — but a list that
/// counts both says the farm took twice what it took.
///
/// So these two pick the rows the cash moved on and nothing else. An entry
/// settled as it was written is counted on itself; one booked on credit is
/// counted on the settlement row instead, which may well be in a later
/// month. Add either list up and it comes to the same figure the balance
/// card shows — a test holds them to that.
///
/// A write-off is the one row that looks like money going out and is not.
/// The rupees left when the animal was bought; nothing moves on the day she
/// is written off.
bool movedCashIn(Txn t) =>
    t.type.isIncoming && t.paidOnCreate && !t.movedNoCash;

bool movedCashOut(Txn t) =>
    !t.type.isIncoming && t.paidOnCreate && !t.movedNoCash;

/// How many rupees of this row have actually passed through somebody's
/// hands, which is not the same question as whether it is settled.
///
/// An entry paid as it was written moved all of itself. One booked on
/// credit and part-paid afterwards moved what has been paid so far — and
/// that is the case the cash card used to miss entirely, because the flag
/// it read is only true when the whole of a row moved at once.
///
/// [alreadyOnARow] is what settlement rows against this entry already
/// carry. Money settled through "Mark paid" lands on a payment or receipt
/// row of its own, and that row is counted here in its own right; adding
/// the parent's figure on top would count the same rupees twice.
num cashMovedOn(Txn t, {num alreadyOnARow = 0}) {
  if (t.isDeleted || t.movedNoCash) return 0;
  if (t.paidOnCreate) return t.amount;
  final own = t.paidSoFar - alreadyOnARow;
  return own > 0 ? own : 0;
}

/// What has been settled against each entry by a row of its own.
///
/// The advance and the loan coming back off a wage point at that wage so
/// they can be found again — they do not settle it, and counting them
/// here would hide a wage that really was part-paid.
Map<String, num> settledByRows(List<Txn> ledger) {
  final out = <String, num>{};
  for (final t in ledger) {
    if (t.isDeleted) continue;
    final points = t.settlesTxnId;
    if (points == null || points.isEmpty) continue;
    if (t.isWageAdvanceBack || t.isStaffLoanBack) continue;
    out[points] = (out[points] ?? 0) + t.amount;
  }
  return out;
}

/// What one pair of hands has taken in, handed out, and is left holding.
class HandsOn {
  const HandsOn({
    required this.who,
    required this.received,
    required this.paid,
    required this.rows,
    this.onItsWay = 0,
    this.coming = 0,
  });

  /// The name as the farm writes it most often.
  final String who;

  final num received;
  final num paid;

  /// How many entries their name is on, so a figure can be looked into.
  final int rows;

  /// Handed to somebody else and not yet acknowledged by him.
  ///
  /// Out of this man's hands already — he has given it away — and not in
  /// anybody else's until the other man says he has it. It belongs to
  /// neither of them in between, which is the only honest place to put it.
  final num onItsWay;

  /// Sent to him and waiting on his own word. Shown beside his balance and
  /// deliberately not in it: a man is answerable for money when he says he
  /// has it, not when somebody says they sent it.
  final num coming;

  /// What they should have in their hand.
  ///
  /// Below nothing means the opposite and is just as useful: they have paid
  /// more of the farm's costs than they have taken in, out of their own
  /// pocket, and the farm owes them the difference.
  num get holding => received - paid - onItsWay;

  bool get outOfPocket => holding < 0;
}

/// Who is holding the farm's cash, read off the ledger.
///
/// Four friends run this place and none of them is an accountant. Money
/// comes in at the gate to whoever is standing there, feed gets paid for out
/// of whoever's pocket is nearest, and at the end of the week nobody can say
/// what is owed to whom without an argument. Every entry already carries the
/// name of the person who actually handled the money — it is asked for on
/// the form and has been from the start — so the answer was in the books the
/// whole time and was never once added up.
///
/// Only rows where cash really moved are counted, so a credit sale lands on
/// the person who collected it rather than the person who wrote it down, and
/// a debt given up on lands on nobody. Money passed from one of them to
/// another moves the holding and nothing else: it is a payment out of one
/// pair of hands and a receipt into the other, and the two cancel in every
/// figure except these.
///
/// Spellings are folded together — Jalbani and jalbani are one man — and the
/// name that comes back is whichever he is written as most often. Entries
/// with nobody's name on them are gathered under one heading rather than
/// dropped, because money that moved with no name against it is exactly what
/// a farm needs to be told about.
List<HandsOn> cashInHands(
  List<Txn> ledger, {
  String unnamed = 'Not recorded',

  /// Co-founders' own money coming in. Only the part that was handed to
  /// somebody counts here: money one of them spent straight on a load of
  /// feed never passed through the farm's hands, so no holding moves for
  /// it. Without this the card would read short by every rupee of capital
  /// that has been paid in, which is most of what the farm has.
  List<Contribution> putIn = const [],

  /// Cash handed over and not yet acknowledged. It comes off the sender's
  /// balance and does not go onto the receiver's — in between it is in
  /// neither pair of hands, which is where it actually is.
  List<CashTransfer> moving = const [],

  /// The farm's own people, each with the spellings he has been written
  /// under. A co-founder is known by his record and never by the letters
  /// on a row: his capital record and his sign-in can spell him two ways,
  /// and the card showed one man standing in two places because of it.
  ///
  /// It cuts the other way too, which is the half that matters more: a
  /// customer or a supplier whose name happens to match a co-founder's is
  /// not that co-founder, and only the fields that mean "one of us" are
  /// put through this at all.
  List<FarmPerson> founders = const [],

  /// What each co-founder record is called today, by its id. A line
  /// carries the name it was written under; this is who that is now.
  Map<String, String> nameOf = const {},
}) {
  final received = <String, num>{};
  final paid = <String, num>{};
  final rows = <String, int>{};
  final spellings = <String, Map<String, int>>{};

  /// What to file a written name under: the man's own id where the farm
  /// knows him, and the name itself for everybody else.
  String keyFor(String name) {
    if (name.isEmpty) return '';
    final mine = founderNamed(name, founders);
    return mine == null ? partyKey(name) : 'uid:${mine.uid}';
  }

  /// And what to call him on screen, which for one of the farm's own is
  /// the name on his record rather than whichever spelling a row carries.
  final shownAs = <String, String>{
    for (final p in founders) 'uid:${p.uid}': p.name,
  };

  void note(String said, num amount, {required bool incoming}) {
    if (amount <= 0) return;
    final name = said.trim();
    final key = keyFor(name);
    (incoming ? received : paid).update(
      key,
      (v) => v + amount,
      ifAbsent: () => amount,
    );
    rows.update(key, (v) => v + 1, ifAbsent: () => 1);
    if (name.isNotEmpty) {
      spellings
          .putIfAbsent(key, () => <String, int>{})
          .update(name, (v) => v + 1, ifAbsent: () => 1);
    }
  }

  // Whose money paid for which entry, where the four of them clubbed
  // together on one.
  final split = <String, List<Contribution>>{};
  for (final c in putIn) {
    final id = c.txnId;
    if (c.isDeleted || id == null) continue;
    split.putIfAbsent(id, () => []).add(c);
  }

  // What each entry has already had settled on a row of its own, so the
  // same rupees are never counted twice. See [cashMovedOn].
  final onRows = settledByRows(ledger);

  for (final t in ledger) {
    if (t.isDeleted) continue;
    final moved = cashMovedOn(t, alreadyOnARow: onRows[t.id] ?? 0);
    if (moved <= 0) continue;
    if (t.type.isIncoming) {
      note(t.handledBy, moved, incoming: true);
      continue;
    }

    // An entry carries one name as the payer, and three men can have paid
    // for it. Where the farm has written down who found the money, that is
    // who it comes out of.
    //
    // What is left over is the farm's own, and it comes off the farm's own
    // account. Writing a split is the farm saying "this much was these
    // men's own money" — so the rest, by its own account of it, was not
    // anybody's own money. The sheet has said so from the first day: "that
    // part came out of the farm's own cash."
    //
    // It used to go against whoever handled the entry, and that is the bug
    // the farm hit. A purchase of 15,09,000 split two ways left 3,41,500
    // sitting on Rafeeq as money out of his own pocket, because his name
    // was on the entry — while the sheet he had just saved told him the
    // farm's own cash had paid it. One purchase, two answers, and the one
    // on screen was not the one in the books.
    //
    // Without a split nothing changes: the whole of it goes out through
    // the hands the entry names, which is an ordinary payment and is what
    // brings a man's holding down when he spends the farm's cash.
    // What went out of somebody's hands is what actually moved, which on a
    // part-paid entry is less than what the entry is for.
    var left = moved;
    final shared = split[t.id] ?? const <Contribution>[];
    for (final c in shared) {
      note(whoseLine(c, nameOf), c.amount, incoming: false);
      left -= c.amount;
    }
    note(shared.isEmpty ? t.handledBy : farmAccountName, left, incoming: false);
  }
  for (final c in putIn) {
    if (c.isDeleted) continue;

    // A correction moves no money. The master putting a figure right is a
    // note about the books, not a rupee changing hands — counted here it
    // read as a man taking in minus ten lakh, which is not a thing.
    if (c.source == ContributionSource.correction) continue;
    if (c.amount <= 0) continue;

    // Money handed to somebody lands in that pair of hands.
    //
    // Money spent straight on something the farm bought lands in the
    // giver's own hands and goes out again on the purchase row, which
    // carries his name as the payer. Without this half of it his account
    // reads as though he had paid eighteen lakh of the farm's costs with
    // the farm's money, when it was his own and is already his capital.
    final who = c.wasHandedOver ? c.receivedBy : whoseLine(c, nameOf);
    if (who.trim().isEmpty) continue;

    final key = keyFor(who.trim());
    received.update(key, (v) => v + c.amount, ifAbsent: () => c.amount);
    rows.update(key, (v) => v + 1, ifAbsent: () => 1);
    spellings
        .putIfAbsent(key, () => <String, int>{})
        .update(who, (v) => v + 1, ifAbsent: () => 1);
  }

  // Anybody with money on its way to or from him belongs on the list even
  // if he has never handled a rupee otherwise — that is exactly the man
  // the farm needs to be asked about.
  final waiting = <String, String>{};
  for (final t in moving) {
    if (!t.isWaiting) continue;
    waiting.putIfAbsent(keyFor(t.from.trim()), () => t.from);
    waiting.putIfAbsent(keyFor(t.to.trim()), () => t.to);
  }

  final out = [
    for (final key in {...received.keys, ...paid.keys, ...waiting.keys})
      HandsOn(
        who: key.isEmpty
            ? unnamed
            // One of the farm's own is shown under the name on his
            // record, whatever a row happens to spell him.
            : shownAs[key] ??
                  _mostWritten(spellings[key]) ??
                  waiting[key] ??
                  key,
        received: received[key] ?? 0,
        paid: paid[key] ?? 0,
        rows: rows[key] ?? 0,
        onItsWay: sentWaitingBy(moving, waiting[key] ?? key),
        coming: comingTo(moving, waiting[key] ?? key),
      ),
  ];

  // Whoever is holding the most first, because that is the person the farm
  // is relying on. Anything unnamed goes last whatever it comes to.
  out.sort((a, b) {
    if ((a.who == unnamed) != (b.who == unnamed)) {
      return a.who == unnamed ? 1 : -1;
    }
    final byHeld = b.holding.compareTo(a.holding);
    return byHeld != 0 ? byHeld : a.who.compareTo(b.who);
  });
  return out;
}

String? _mostWritten(Map<String, int>? spellings) {
  if (spellings == null || spellings.isEmpty) return null;
  var best = spellings.keys.first;
  for (final e in spellings.entries) {
    if (e.value > (spellings[best] ?? 0)) best = e.key;
  }
  return best;
}

/// The order a ledger is read in: by the day it happened, newest first.
///
/// It is a diary before it is a book of accounts. Somebody reads down it
/// looking for what happened on the sixteenth, so an entry from the
/// sixteenth has to be where the sixteenth is — whatever period it was
/// booked into, and whenever it was typed.
///
/// Two entries on the same day keep the order they were written in, which
/// is the only other order anybody can check.
List<Txn> ledgerOrder(List<Txn> rows) => rows.toList()
  ..sort((a, b) {
    final byDate = b.date.compareTo(a.date);
    return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
  });

/// One period's worth of the farm, for the column chart on the dashboard.
class PeriodBar {
  const PeriodBar({
    required this.id,
    required this.label,
    required this.sales,
    required this.costs,
    required this.profit,
    required this.isOpen,
  });

  final String id;

  /// Short — `Sep` — because six of them share a phone's width.
  final String label;

  final num sales;
  final num costs;
  final num profit;

  /// The period still being written. Drawn faint, because it is not finished
  /// and reading a half month against five whole ones is how a farm talks
  /// itself into a bad decision.
  final bool isOpen;

  num get most => sales > costs ? sales : costs;
}

/// The last few periods, oldest first, for drawing.
///
/// The farm could see what this month has done and had no way of seeing what
/// the month before did, or the one before that. Four figures say where it
/// stands; six columns say which way it is going, which is the question
/// anybody actually asks at the gate.
///
/// A settled period is read from the figures frozen into it at the seal,
/// never worked out again — that is the whole point of freezing them. The
/// open one is read live.
List<PeriodBar> periodBars(
  List<FarmMonth> periods, {
  required FarmMonth open,
  required Books books,
  required String Function(String monthId) shortName,
  int last = 6,
}) {
  final done = periods.where((m) => m.isFrozen).toList()
    ..sort((a, b) => a.id.compareTo(b.id));

  final bars = [
    for (final m in done)
      PeriodBar(
        id: m.id,
        label: shortName(m.id),
        sales: (m.sales ?? 0) + (m.otherIncome ?? 0),
        costs: m.runningCosts,
        profit: m.profit ?? 0,
        isOpen: false,
      ),
    PeriodBar(
      id: open.id,
      label: shortName(open.id),
      sales: books.sales + books.otherIncome,
      costs: books.costs,
      profit: books.profit,
      isOpen: true,
    ),
  ];

  return bars.length <= last ? bars : bars.sublist(bars.length - last);
}

/// One line of an account: what happened, and which way the money went.
class AccountLine {
  const AccountLine({
    required this.date,
    required this.what,
    required this.detail,
    required this.amount,
  });

  final DateTime date;

  /// Who it was with, or what it was for — the first line on the row.
  final String what;

  final String detail;

  /// Into these hands when it is more than nothing, out of them when less.
  final num amount;
}

/// Everything that has passed through one pair of hands, newest first.
///
/// The farm asked for its accounts to read like a bank's, and this is what
/// a bank statement is: not a list of what the farm did, but a list of what
/// touched this account, in the order it touched it.
///
/// Four kinds of line reach it. Cash that came in through him and cash that
/// went out through him; his own money going in, which lands in his hands on
/// the way past; and his share of something the farm bought, which is the
/// other half of that — an entry carries one name as the payer and three men
/// can have paid for it, so where the farm has written down who found the
/// money, that is who it comes out of.
/// Farm money in a man's hands that belongs in the farm's own account.
///
/// The rule the farm settled on, in its own words: whatever of the farm's
/// money a co-founder takes in, under whatever heading, is not knocked off
/// anything — it stands on its own as "he has this much to pay into the
/// farm". Milk money, a khaata receipt, cash another of them handed him: it
/// is all the farm's, none of it is his, and none of it is settled by his
/// having spent money of his own somewhere else.
///
/// That is what makes a month closeable. The farm's earnings have to reach
/// the farm's account or there is nothing to close the month on, and netting
/// a collection against a man's own spending is exactly how they stop
/// arriving: the money never moves, the two figures cancel, and the account
/// stays empty while everybody says they are square.
///
/// What he spent of his own is a separate matter with a separate answer —
/// see [splitByPledge]. The two never touch.
/// Whether a written name is the man being asked about.
///
/// A co-founder has two records — the capital record the master opened
/// and the user document his own sign-in made — and they can spell him
/// differently. Both spellings end up on real rows, so asking "is this
/// his?" has to know every name he has been written under.
///
/// [alsoCalled] carries them, and it is empty for everybody who is not
/// one of the farm's own. Then this is the plain comparison it always
/// was, which is the half that matters most: a customer or a supplier
/// whose name happens to match a co-founder's is still only himself.
/// See [FarmPerson.alsoKnownAs].
/// Whose line this is, by the record it hangs off rather than the name
/// written on it.
///
/// A contribution stores the man's name as it stood the day it was
/// written, so a line still reads properly on its own. Renaming his
/// record does not go back and change them — and it should not: those
/// are what the books said at the time.
///
/// But a figure about a man is not a line read on its own. The farm
/// opened Munawar's record as "Munawar Soomro", wrote 3,85,675 of
/// capital against it, and later put the name right to "Munawar Ali".
/// His card still totalled everything, because capital hangs off the
/// record — but the card that says who is holding what read the name on
/// each line, so he stood in two places and the farm was asked to
/// believe its own books disagreed about who he was.
///
/// The line carries his record's id. That is what he is.
String whoseLine(Contribution c, Map<String, String> nameOf) {
  final live = nameOf[c.partnerId];
  return live == null || live.trim().isEmpty ? c.partnerName : live.trim();
}

bool Function(String) isHim(String who, List<String> alsoCalled) {
  final keys = <String>{
    partyKey(who),
    for (final other in alsoCalled) partyKey(other),
  }..remove('');
  return (said) => keys.contains(partyKey(said));
}

num toPayIntoFarm(
  List<Txn> ledger, {
  required String who,

  /// Every other way this man has been written down. See [isHim].
  List<String> alsoCalled = const [],
}) {
  // The farm's own account is where this money is going. Asked the same
  // question it answered that it had 8,600 of its own to pay into itself,
  // for money that had just arrived there — the one place on the page where
  // the figure could only ever be nothing.
  if (partyKey(who) == partyKey(farmAccountName)) return 0;

  final mine = isHim(who, alsoCalled);
  var owed = 0 as num;

  for (final t in ledger) {
    if (t.isDeleted) continue;

    // Farm money reaching him: takings at the gate, and cash another of
    // them has passed to him.
    if (movedCashIn(t) && mine(t.handledBy)) {
      owed += t.amount;
      continue;
    }

    // Money he has passed on — into the farm's account, or to whoever is
    // holding the cash this week. Either way it is no longer his to deposit.
    if (t.isHandoverOut && mine(t.handledBy)) {
      owed -= t.amount;
    }
  }

  return owed < 0 ? 0 : owed;
}

/// The same, for everybody who has handled a rupee of it.
Map<String, num> toPayIntoFarmByName(
  List<Txn> ledger, {
  required List<String> names,
}) => {
  for (final who in names)
    if (partyKey(who) != partyKey(farmAccountName))
      who: toPayIntoFarm(ledger, who: who),
};

/// Farm money a man took in that went straight back out on the farm's costs.
///
/// How the farm actually ran before any of this was written down: Ghulam Ali
/// takes 8,600 from Urooj at the gate and buys fodder with it on the way
/// home. Under the rule the four of them have now settled on, those are two
/// separate things — the 8,600 is the farm's and belongs in its account, and
/// what he spends of his own goes onto his promise. Going forward that is
/// right and it is what keeps the account filling up.
///
/// Looking backwards it is not. The money he collected and the money he
/// spent were the same notes, and asking him to pay in 9,08,600 he no longer
/// has while the farm hands him 9,08,600 back is two trips to the same
/// place. This is how much of it cancels: everything he took in, up to what
/// he paid out.
///
/// What is left over after it is the real answer either way — his own money
/// if he spent more than he collected, the farm's if he collected more.
num takingsSpentOnFarm(
  List<Txn> ledger, {
  required String who,

  /// Every other way this man has been written down. See [isHim].
  List<String> alsoCalled = const [],
}) {
  if (partyKey(who) == partyKey(farmAccountName)) return 0;

  final mine = isHim(who, alsoCalled);
  var tookIn = 0 as num;
  var paidOut = 0 as num;
  var handedOn = 0 as num;

  for (final t in ledger) {
    if (t.isDeleted) continue;
    if (!mine(t.handledBy)) continue;

    // Money he has actually paid over is settled the proper way and is no
    // part of this. Counted in, the farm was offered the chance to square
    // away 8,600 it had just watched arrive in its own account — the one
    // amount on his record that had been dealt with correctly.
    if (t.isHandoverOut) {
      handedOn += t.amount;
      continue;
    }
    if (t.isHandoverIn) continue;

    if (movedCashIn(t)) {
      tookIn += t.amount;
    } else if (movedCashOut(t)) {
      paidOut += t.amount;
    }
  }

  final left = tookIn - handedOn;
  if (left <= 0) return 0;

  final cancels = left < paidOut ? left : paidOut;
  return cancels < 0 ? 0 : cancels;
}

/// Wage money a man has already taken against a month, still to come off it.
///
/// He asks for five thousand on the 12th and says take it off my salary. The
/// farm has always said yes and then had to remember, so whether the
/// deduction happened depended on who was doing the paying at the end of the
/// month. The entries know, so they can do the remembering.
///
/// Dated inside the month being paid, because an advance belongs to the wage
/// it was taken against: one drawn in October comes off October's pay, and if
/// it was not deducted then it is not quietly taken out of November's.
num advanceTaken(
  List<Txn> ledger, {
  required String who,
  required DateTime from,
  required DateTime to,
}) {
  final key = partyKey(who);
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59);

  return ledger
      .where(
        (t) =>
            !t.isDeleted &&
            t.category == salaryAdvanceCategory &&
            partyKey(t.party) == key &&
            !t.date.isBefore(start) &&
            !t.date.isAfter(end),
      )
      .fold<num>(0, (a, t) => a + t.amount);
}

/// What a man still owes the farm against advances he has drawn.
///
/// An advance was money against a particular month, and it came off that
/// month's wage in one piece whether or not there was a wage left to take
/// it out of. Sixteen thousand against a twenty-four thousand wage handed
/// a man eight thousand to live on for a month, and an advance bigger than
/// the wage was worse than that: the next month's window did not reach
/// back to it, so whatever could not be recovered simply fell off the
/// books — in the farm's favour, against a man who had already spent it.
///
/// So an advance is a debt and stays one until it is recovered. Each wage
/// says how much of it it took — [Txn.advanceCut] — and what is left here
/// is what the next wage will be offered.
///
/// [ignoring] is the entry being corrected, left out so that editing a
/// wage sees the debt as it stood before that wage was written.
num advanceOwed(List<Txn> ledger, {required String who, String? ignoring}) {
  final key = partyKey(who);
  var drawn = 0 as num;
  var back = 0 as num;

  for (final t in ledger) {
    if (t.isDeleted || t.id == ignoring) continue;
    if (partyKey(t.party) != key) continue;
    if (t.isWageAdvance) {
      drawn += t.amount;
    } else if (t.isWageAdvanceBack || t.isAdvanceGivenUpOn) {
      // Its own row now: what the wage took back, or what the farm has
      // written off as not coming back. Both close the debt by what they
      // say, and both are visible, which is why they exist.
      back += t.amount;
    } else if (t.category == salariesCategory) {
      // A wage written before the taking-back had a row of its own says
      // on itself what it recovered. One written since says nothing —
      // it carries a zero — because its row does the saying.
      back += t.advanceCut ?? _tookItsOwnMonth(ledger, t);
    }
  }

  final left = drawn - back;
  return left <= 0 ? 0 : left;
}

/// What the wage list owes the farm against advances, all of them.
///
/// The farm's money, in somebody else's pocket. It belongs in what the
/// farm is worth for the same reason a loan to a co-founder does: it went
/// out of the cash and it is coming back.
///
/// Counted man by man and never below nothing for any of them, so one man
/// who has somehow been recovered from twice cannot quietly pay down
/// another man's advance.
num wageAdvancesOwed(List<Txn> ledger) {
  final drawn = <String, num>{};
  final back = <String, num>{};

  for (final t in ledger) {
    if (t.isDeleted) continue;
    final key = partyKey(t.party);
    if (key.isEmpty) continue;
    if (t.isWageAdvance) {
      drawn[key] = (drawn[key] ?? 0) + t.amount;
    } else if (t.isWageAdvanceBack || t.isAdvanceGivenUpOn) {
      back[key] = (back[key] ?? 0) + t.amount;
    } else if (t.category == salariesCategory) {
      back[key] =
          (back[key] ?? 0) + (t.advanceCut ?? _tookItsOwnMonth(ledger, t));
    }
  }

  var out = 0 as num;
  for (final entry in drawn.entries) {
    final left = entry.value - (back[entry.key] ?? 0);
    if (left > 0) out += left;
  }
  return out;
}

/// What a wage written before any of this took off, which was all of its
/// own month's advances and nothing else.
///
/// The month is guessed the way the form guessed it — paying in the first
/// days of a month means the month just gone — because that is the window
/// the figure was worked out against.
///
/// And it stops at the day the wage was paid. An advance drawn on the 25th
/// was not taken off a wage handed over on the 20th; the window reached
/// over it because a window is a month, and the man would have had the
/// money taken off him by a payment made before he asked for it. Where
/// this guess is wrong it is wrong in the direction that shows: an advance
/// read as still owed appears on the next wage, where somebody can see it
/// and set it to nothing.
num advanceTakenInMonthOf(List<Txn> ledger, Txn wage) =>
    _tookItsOwnMonth(ledger, wage);

num _tookItsOwnMonth(List<Txn> ledger, Txn wage) {
  final start = wage.date.day <= 10
      ? DateTime(wage.date.year, wage.date.month - 1, 1)
      : DateTime(wage.date.year, wage.date.month, 1);
  final monthEnd = DateTime(start.year, start.month + 1, 0);
  return advanceTaken(
    ledger,
    who: wage.party,
    from: start,
    to: wage.date.isBefore(monthEnd) ? wage.date : monthEnd,
  );
}

/// Whether his wage for that month has already been paid.
///
/// Once it has, the advance has come off it and must not come off again —
/// the farm correcting an entry a week later should not watch five thousand
/// disappear twice.
bool wagePaidIn(
  List<Txn> ledger, {
  required String who,
  required DateTime from,
  required DateTime to,
}) {
  final key = partyKey(who);
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59);

  return ledger.any(
    (t) =>
        !t.isDeleted &&
        t.category == salariesCategory &&
        partyKey(t.party) == key &&
        !t.date.isBefore(start) &&
        !t.date.isAfter(end),
  );
}

/// What a handover row should say on one man's own statement.
///
/// The categories on the rows are written for the books: "Handed to a
/// co-founder", "Taken from a co-founder". On the farm's own account that is
/// plainly wrong — the farm is not a co-founder — and on a man's page it
/// hides the one thing he wants to read, which is whether the money went
/// into the farm or to one of the others.
String handoverWords(Txn t, String forWhom) {
  final s = handoverSides(t);
  if (s == null) return t.category;

  final key = partyKey(forWhom);
  final gave = partyKey(s.from) == key;
  final farm = partyKey(gave ? s.to : s.from) == partyKey(farmAccountName);

  if (gave) return farm ? 'Put into the farm account' : 'Handed over';
  return farm ? 'Taken out of the farm account' : 'Taken in';
}

List<AccountLine> accountLines(
  List<Txn> ledger, {
  required String who,

  /// What each co-founder record is called today, by its id. See
  /// [whoseLine].
  Map<String, String> nameOf = const {},

  /// Every other way this man has been written down. See [isHim].
  List<String> alsoCalled = const [],
  List<Contribution> putIn = const [],
}) {
  final mine = isHim(who, alsoCalled);
  final out = <AccountLine>[];

  final split = <String, List<Contribution>>{};
  for (final c in putIn) {
    final id = c.txnId;
    if (c.isDeleted || id == null) continue;
    split.putIfAbsent(id, () => []).add(c);
  }

  // One handful of money is one line here too. The farm opened the farm
  // account and found twenty-four "Khaata receipt" lines of Babar Dairy,
  // all dated the same day, each a slice of one payment of 43,000 — a
  // statement you cannot read down because the thing that happened is not
  // on it. What happened is that Babar paid 43,000.
  final takes = <String, Txn>{};
  final takeTotals = <String, num>{};
  final takeRows = <String, int>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isPartOfATake) continue;
    if (!movedCashIn(t) && !movedCashOut(t)) continue;
    if (!mine(t.handledBy)) continue;
    final id = t.takeId!;
    final held = takes[id];
    if (held == null || t.date.isBefore(held.date)) takes[id] = t;
    takeTotals[id] = (takeTotals[id] ?? 0) + t.amount;
    takeRows[id] = (takeRows[id] ?? 0) + 1;
  }

  for (final t in ledger) {
    if (t.isDeleted) continue;

    // Drawn once, against the first slice of it; the rest are the same
    // money and are already in that line.
    if (t.isPartOfATake && takes[t.takeId]?.id != t.id) continue;
    final rows = t.isPartOfATake ? (takeRows[t.takeId] ?? 1) : 1;
    final whole = t.isPartOfATake ? (takeTotals[t.takeId] ?? t.amount) : null;

    if (movedCashIn(t) && mine(t.handledBy)) {
      out.add(
        AccountLine(
          date: t.date,
          what: t.party.isEmpty ? t.category : t.party,
          detail: rows > 1
              ? '${t.category} · $rows entries'
              : handoverWords(t, who),
          amount: whole ?? t.amount,
        ),
      );
      continue;
    }
    if (!movedCashOut(t)) continue;

    var left = t.amount;
    for (final c in split[t.id] ?? const <Contribution>[]) {
      left -= c.amount;
      if (!mine(whoseLine(c, nameOf))) continue;
      out.add(
        AccountLine(
          date: t.date,
          what: t.party.isEmpty ? t.category : t.party,
          detail: t.category,
          amount: -c.amount,
        ),
      );
    }
    if (left > 0 && mine(t.handledBy)) {
      out.add(
        AccountLine(
          date: t.date,
          what: t.party.isEmpty ? t.category : t.party,
          detail: rows > 1
              ? '${t.category} · $rows entries'
              : handoverWords(t, who),
          // A handful paid out is one line as much as one taken in.
          amount: whole != null ? -whole : -left,
        ),
      );
    }
  }

  // His own money going in. Handed to somebody, it lands in that man's
  // hands; spent straight on a purchase, it lands in his own and goes out
  // again on the row above.
  for (final c in putIn) {
    if (c.isDeleted) continue;
    if (c.source == ContributionSource.correction || c.amount <= 0) continue;
    final landedOn = c.wasHandedOver ? c.receivedBy : whoseLine(c, nameOf);
    if (!mine(landedOn)) continue;
    out.add(
      AccountLine(
        date: c.date,
        what: c.wasHandedOver
            ? '${whoseLine(c, nameOf)} put money in'
            : '${whoseLine(c, nameOf)} paid for something',
        detail: c.kind.label,
        amount: c.amount,
      ),
    );
  }

  out.sort((a, b) => b.date.compareTo(a.date));
  return out;
}

/// Which way round a handover went, read off either of its two rows.
///
/// The row that says "handed to" carries the receiver as its party and the
/// giver as its handler; the row that says "taken from" carries them the
/// other way about. Asking the row itself saves every screen from having to
/// remember which is which.
({String from, String to})? handoverSides(Txn t) {
  if (t.isHandoverOut) return (from: t.handledBy, to: t.party);
  if (t.isHandoverIn) return (from: t.party, to: t.handledBy);
  return null;
}

/// One handover's second row, so the pair can be read as the one thing it is.
///
/// Money moving from one of them to another reaches the books as two rows,
/// and it has to: one pair of hands goes down by it and another goes up, and
/// a single row cannot say both. But the farm reads a ledger, not a double
/// entry system, and two rows for one act is what it called "double entry,
/// meri samajh se bahar" — it handed 8,600 to the farm account once and the
/// page showed it twice, as money in and money out, of a farm whose total
/// had not changed by a rupee.
///
/// So the pair is matched back up and the page draws it once. Nothing is
/// taken out of the books: both rows stay, every balance is worked out from
/// both, and the one that is hidden is hidden from a list on a screen.
///
/// Matched on what the pair cannot differ in — the day, the amount, and the
/// two names the opposite way round — because the rows were written before
/// anything linked them and his farm's are already on the books.
Set<String> twinnedHandovers(List<Txn> ledger) {
  final outs = <String, List<Txn>>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isHandoverOut) continue;
    final s = handoverSides(t)!;
    // By the id the pair was written with, where there is one. Day, amount
    // and the two names were all the older rows ever had, and a correction
    // to either of them was enough to tell the books these were two
    // separate trades.
    final key = t.hasPair
        ? t.pairId!
        : _twinKey(t.date, t.amount, s.from, s.to);
    outs.putIfAbsent(key, () => []).add(t);
  }

  final hidden = <String>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isHandoverIn) continue;
    final s = handoverSides(t)!;
    final key = t.hasPair
        ? t.pairId!
        : _twinKey(t.date, t.amount, s.from, s.to);
    final mates = outs[key];
    if (mates == null || mates.isEmpty) continue;

    // One for one. Two men handing the same amount to the same place on the
    // same day is two handovers, and both deserve their line.
    mates.removeLast();
    hidden.add(t.id);
  }
  return hidden;
}

/// The rows of one handful of money, kept behind the first of them.
///
/// A customer pays 43,000 against thirty-eight unpaid days and the books
/// write a receipt per day, because the question a month later is which
/// days he has paid for. On the day the question is the other one — what
/// did he hand over — and the ledger could not answer it: twenty-three
/// rows, none of them 43,000.
///
/// So the ledger draws the handful once and the days sit behind it. Every
/// row is still on the books and every balance is still worked out from
/// all of them; this says which ones not to draw a second time. The oldest
/// stands for the handful, because that is the one the money reached first
/// and the one its own id is written against.
Set<String> rowsBehindATake(List<Txn> ledger) {
  final first = <String, Txn>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isPartOfATake) continue;
    final held = first[t.takeId!];
    if (held == null || t.date.isBefore(held.date)) first[t.takeId!] = t;
  }

  final hidden = <String>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isPartOfATake) continue;
    if (first[t.takeId!]?.id != t.id) hidden.add(t.id);
  }
  return hidden;
}

/// The days one handful of money paid for, by the handful's own id.
///
/// A sale and the receipt that settles it are the same money, and the
/// ledger showing both reads as two trades — "double entry, meri samajh se
/// bahar", which is what the farm said the first time it met this, about a
/// handover. One payment of 43,000 made it twenty-five times over: its own
/// line, and twenty-four days of milk each marked received.
///
/// So the days sit behind the handful, the way the second half of a
/// handover sits behind the first. They are still on the books, still in
/// every balance, and still their own line under Sales and under the name
/// — this is about the one list that tries to show everything at once, and
/// about showing each rupee of it once.
Map<String, List<Txn>> daysBehindTakes(List<Txn> ledger) {
  final byId = {for (final t in ledger) t.id: t};
  final out = <String, List<Txn>>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isPartOfATake) continue;
    final day = byId[t.settlesTxnId];
    if (day == null || day.isDeleted) continue;
    out.putIfAbsent(t.takeId!, () => []).add(day);
  }
  for (final days in out.values) {
    days.sort((a, b) => b.date.compareTo(a.date));
  }
  return out;
}

/// What one handful came to, and how many entries it reached.
({num amount, int rows}) theTake(List<Txn> ledger, String takeId) {
  var amount = 0 as num;
  var rows = 0;
  for (final t in ledger) {
    if (t.isDeleted || t.takeId != takeId) continue;
    amount += t.amount;
    rows++;
  }
  return (amount: amount, rows: rows);
}

String _twinKey(DateTime on, num amount, String from, String to) =>
    '${on.year}-${on.month}-${on.day}|$amount|'
    '${partyKey(from)}|${partyKey(to)}';

/// One entry sitting behind what a man is holding, or behind what he is out
/// of pocket.
///
/// [AccountLine] says how a figure was arrived at and is enough to read. This
/// carries the entry's id as well, because the farm wants to pick them: a
/// handover of 8,600 should be able to say it is *these four* Urooj receipts
/// rather than 8,600 of an indistinguishable pile.
class InHand {
  const InHand({
    required this.txnId,
    required this.date,
    required this.what,
    required this.detail,
    required this.amount,
    required this.incoming,
    this.handedOnTo = '',
  });

  final String txnId;
  final DateTime date;

  /// Who it was with, falling back to what it was for.
  final String what;
  final String detail;

  /// Always positive. [incoming] says which way it went.
  final num amount;

  /// Money that came into his hands, as against money that went out of them.
  final bool incoming;

  /// Named by a handover already, so it is spoken for.
  final String handedOnTo;

  bool get isSpokenFor => handedOnTo.isNotEmpty;
}

/// The entries behind one man's figure, latest first.
///
/// Latest first because the farm asked for it that way, and it is right: the
/// money he is most likely to be handing over this morning is the money that
/// came in last night.
///
/// [incoming] true gives what came into his hands — what he has to hand over.
/// False gives what went out of them, which on a co-founder's page is the
/// spending the farm has yet to settle with him.
List<InHand> inHand(
  List<Txn> ledger, {
  required String who,

  /// What each co-founder record is called today, by its id. See
  /// [whoseLine].
  Map<String, String> nameOf = const {},

  /// Every other way this man has been written down. See [isHim].
  List<String> alsoCalled = const [],
  required bool incoming,
  List<Contribution> putIn = const [],
  List<CashTransfer> moving = const [],
}) {
  final mine = isHim(who, alsoCalled);
  final spokenFor = <String, String>{};
  for (final t in moving) {
    if (t.state == TransferState.refused) continue;
    for (final id in t.txnIds) {
      spokenFor[id] = t.to;
    }
  }

  final split = <String, List<Contribution>>{};
  for (final c in putIn) {
    final id = c.txnId;
    if (c.isDeleted || id == null) continue;
    split.putIfAbsent(id, () => []).add(c);
  }

  InHand line(Txn t, num amount, bool incoming) => InHand(
    txnId: t.id,
    date: t.date,
    what: t.party.isEmpty ? t.category : t.party,
    detail: t.category,
    amount: amount,
    incoming: incoming,
    handedOnTo: spokenFor[t.id] ?? '',
  );

  // The entries by id, so a capital line can name what it paid for.
  final byId = {for (final t in ledger) t.id: t};

  final out = <InHand>[];
  for (final t in ledger) {
    if (t.isDeleted) continue;

    // A handover is not money he is holding — it is the act of passing it
    // on. Offering it back would let the same rupees be handed over twice.
    if (t.isHandoverOut || t.isHandoverIn) continue;

    if (movedCashIn(t)) {
      if (incoming && mine(t.handledBy) && t.amount > 0) {
        out.add(line(t, t.amount, true));
      }
      continue;
    }
    if (!movedCashOut(t)) continue;
    if (incoming) continue;

    // An entry carries one payer's name and three men can have paid for it.
    // Where the farm has written down who found the money, that is whose
    // row this is; what is left over is the farm's own and belongs to the
    // farm's own account. Split the same way [cashInHands] splits it, or
    // the list behind a figure would not be the list the figure was added
    // up from.
    var left = t.amount;
    final shared = split[t.id] ?? const <Contribution>[];
    for (final c in shared) {
      left -= c.amount;
      if (!mine(whoseLine(c, nameOf)) || c.amount <= 0) continue;
      out.add(line(t, c.amount, false));
    }
    final rest = shared.isEmpty ? t.handledBy : farmAccountName;
    if (left > 0 && mine(rest)) {
      out.add(line(t, left, false));
    }
  }

  // His own money going in, which [cashInHands] counts and this list did
  // not — so a man could be shown holding 550 and find nothing behind it
  // when he pressed the figure. That silence is what sent the farm round
  // an evening of handovers after money that was never in anybody's hand.
  //
  // A line tied to an entry says which. One tied to nothing says that
  // too, in those words, because it is the thing worth knowing: it was
  // typed onto a card and has no purchase behind it, so correcting an
  // entry will never move it.
  if (incoming) {
    for (final c in putIn) {
      if (c.isDeleted || c.amount <= 0) continue;
      if (c.source == ContributionSource.correction) continue;
      final landedOn = c.wasHandedOver ? c.receivedBy : whoseLine(c, nameOf);
      if (!mine(landedOn)) continue;
      final paidFor = c.txnId == null || c.txnId!.isEmpty
          ? null
          : byId[c.txnId!];
      out.add(
        InHand(
          txnId: c.txnId ?? '',
          date: c.date,
          what: c.wasHandedOver ? 'He handed it in' : 'His own money',
          detail: paidFor != null
              ? '${paidFor.category} — ${paidFor.party}'
              : c.wasHandedOver
              ? 'Put onto what he has invested'
              : 'On his investment · no entry behind it',
          amount: c.amount,
          incoming: true,
        ),
      );
    }
  }

  out.sort((a, b) => b.date.compareTo(a.date));
  return out;
}

/// Capital that has never been written down as reaching anybody.
///
/// The farm's cash is its capital plus what it has earned less what it has
/// spent. The sum of what everybody is holding only counts money with a name
/// against it. The difference between the two is capital that went in without
/// a line saying where — a figure typed onto a card, with no day, no hands,
/// and nothing it paid for.
///
/// It is not an error and the books still balance with it there: the money is
/// real and the farm has it. What it means is that the per-person picture is
/// incomplete by exactly this much, and the fix is to write the lines — to
/// say who handed it over, or which purchase it paid for.
num capitalWithoutLines({
  required num capital,
  required List<Contribution> putIn,
}) {
  final written = putIn
      .where((c) => !c.isDeleted && c.isInvestment)
      .fold<num>(0, (a, c) => a + c.amount);
  final left = capital - written;
  return left > 0 ? left : 0;
}

/// Where every rupee the farm has ever handled currently sits.
///
/// The dashboard used to show only the closing figure, which left the farm
/// staring at a number with no way to check it. This lays out the whole route:
/// what the partners put in, what turned into cattle, what was spent running
/// the place, what came back from sales — and where that leaves the cash.
class MoneySummary {
  const MoneySummary({
    required this.capital,
    required this.assets,
    required this.runningCosts,
    required this.sales,
    required this.cash,
    required this.receivable,
    required this.payable,
    this.receivableOther = 0,
    this.payableOther = 0,
    this.withRider = 0,
    this.paidOut = 0,
    this.otherIncome = 0,
    this.securitiesHeld = 0,
    this.guaranteedForOtherFarm = 0,
    this.otherFarmName = '',
    this.loansOut = 0,
    this.securitiesOut = 0,
    this.profitHeld = 0,
    this.owedToFounders = 0,
    this.wagesAdvanced = 0,
  });

  /// Put in by the co-founders, all time.
  final num capital;

  /// Cattle and equipment the farm owns, all time.
  final num assets;

  /// A buyer's security the farm stands behind but never held — see
  /// [FarmStore.guaranteedForOtherFarm]. Not part of the cash, because
  /// these rupees never came into the box.
  final num guaranteedForOtherFarm;

  /// What the four of them call the other farm, for saying so on the line.
  final String otherFarmName;

  /// Feed, salaries, rent and the rest, all time.
  final num runningCosts;

  /// Everything sold, all time, collected or not.
  final num sales;

  /// Money in with no sale booked against it, all time.
  final num otherIncome;

  /// Advances customers have left with the farm and not had back.
  ///
  /// In the cash, but not the farm's. It comes off what the farm is worth
  /// the same way an unpaid bill does — both are money the farm is holding
  /// and owes to somebody else.
  final num securitiesHeld;

  /// Co-founders' own money in the farm's box that the farm owes back.
  ///
  /// Counted exactly as a customer's security is, and for the same reason:
  /// it is money the farm is holding and not money the farm has. A founder
  /// who pays for the feed himself has lent the farm that much until the
  /// four of them either pay him back or agree it comes off his promise.
  final num owedToFounders;

  /// Advances handed out against wages and not yet worked off. The farm's
  /// own money, in a farm hand's pocket, and coming back off a wage.
  final num wagesAdvanced;

  /// What the farm has lent its own co-founders and not had back.
  ///
  /// The mirror of an advance, and it belongs on the opposite side. An
  /// advance is money in the box that is not the farm's; a loan is money the
  /// farm owns that is not in the box. Both have to be said out loud or the
  /// waterfall and the holdings stop agreeing by exactly that much.
  final num loansOut;

  /// Advances the farm has handed out and not had back. The farm's own
  /// money, sitting in somebody else's pocket — so it counts towards what
  /// the farm is worth, exactly as a loan to a co-founder does, and for the
  /// same reason.
  final num securitiesOut;

  /// Profit the co-founders have earned and left in the farm.
  ///
  /// It is sitting in the cash, and it is not the farm's to spend freely —
  /// any of them can ask for it. Not taken off anything here, because it was
  /// never added: retaining profit moves no rupee, it only puts a name on
  /// cash that is already there. It is on the card so that fifty lakh in the
  /// box is not mistaken for fifty lakh to spend on buffaloes.
  final num profitHeld;

  /// Cash actually in hand right now.
  final num cash;

  /// Owed to the farm, and owed by it.
  final num receivable;
  final num payable;

  /// How much of [receivable] and [payable] is the other farm's, inside
  /// each figure rather than on top of it. Zero where no other farm runs.
  final num receivableOther;
  final num payableOther;

  /// What is still to collect and still to pay that is the farm's own.
  num get receivableOurs =>
      receivable - receivableOther > 0 ? receivable - receivableOther : 0;
  num get payableOurs =>
      payable - payableOther > 0 ? payable - payableOther : 0;

  /// Taken at a door and not yet handed in. Owed to the farm by its own
  /// rider, which is why it sits beside [receivable] rather than in [cash].
  final num withRider;

  /// Profit the co-founders have taken out, all time.
  ///
  /// Not a running cost — the farm's earnings going to the people who own them
  /// is not the price of running the place — but the cash is gone, so the
  /// route the money took has to show it leaving. Leave it out and the
  /// waterfall reads high by exactly what was withdrawn, from the first close
  /// onwards.
  final num paidOut;

  /// What the farm is actually worth in money: cash, what a rider is carrying,
  /// and what is still to come in, less what it still owes.
  num get farmMoney =>
      cash +
      withRider +
      receivable -
      payable -
      securitiesHeld -
      owedToFounders +
      loansOut +
      securitiesOut +
      wagesAdvanced;

  /// The same figure read down the waterfall — every rupee that came in, less
  /// every rupee that went out or turned into an animal. It should equal
  /// [farmMoney]; when it does not, an entry is missing or counted twice.
  num get expected =>
      capital - assets - runningCosts + sales + otherIncome - paidOut;

  bool get reconciles => (expected - farmMoney).abs() < 1;
}

/// Whole-rupee slices of a period, one per partner.
///
/// Takes the profit as it stands, which may be a loss. A loss is split the
/// same way a profit is and comes back negative — the four of them share what
/// the farm makes and they share what it loses, and a month that went badly
/// which left everybody's account untouched would be a month the books had
/// quietly paid for out of somebody's capital without saying whose.
///
/// Rounding each slice on its own would leave a rupee or two unaccounted for —
/// three partners on a profit of 100 would take 33 each. The odd rupee goes to
/// the largest slice, so the slices always add up to exactly what was made.
List<MonthShare> shareOut({
  required List<Partner> partners,
  required num profit,
}) {
  final ratios = ratiosOf(partners);
  final shares = [
    for (final p in partners)
      MonthShare(
        partnerId: p.id,
        name: p.name,
        ratio: ratios[p.id] ?? 0,
        share: (profit * (ratios[p.id] ?? 0)).round(),
      ),
  ];
  if (shares.isEmpty) return shares;

  final over =
      profit.round() - shares.fold<int>(0, (a, s) => a + s.share.round());
  if (over == 0) return shares;

  var biggest = 0;
  for (var i = 1; i < shares.length; i++) {
    if (shares[i].share.abs() > shares[biggest].share.abs()) biggest = i;
  }
  shares[biggest] = MonthShare(
    partnerId: shares[biggest].partnerId,
    name: shares[biggest].name,
    ratio: shares[biggest].ratio,
    share: shares[biggest].share + over,
  );
  return shares;
}

/// The same slices with a percentage of each handed over.
///
/// One percentage for all four, set by the master at the close. Nothing is
/// handed out of a loss: a negative slice stays whole and goes into that
/// partner's profit account, where it takes the balance down.
List<MonthShare> handOut(List<MonthShare> shares, int percent) {
  final pct = percent.clamp(0, 100);
  return [
    for (final s in shares)
      s.handing(s.share <= 0 ? 0 : (s.share * pct / 100).round()),
  ];
}

/// The milk trade on its own, split three ways: what the herd gave, what was
/// bought off another farm to sell on, and what the difference came to.
///
/// The farm took on a neighbouring farm's milk — a hundred litres at a
/// hundred and eighty, sold on at two hundred — and the books as they stood
/// could not answer the question that arrangement raises. Milk in and milk
/// out both ran through the same totals: sales went up by what the farm sold
/// and costs went up by what it paid, so the rupees came out right and the
/// month still looked like a month the buffaloes had had. They had not. Some
/// of it was somebody else's milk passing through.
///
/// So the two are counted apart. [ownLitres] is the herd's; [marginPk] is
/// what the trading itself earned, and it is the figure that says whether
/// buying milk in is worth doing at all.
class MilkBook {
  const MilkBook({
    required this.soldLitres,
    required this.soldPk,
    required this.boughtLitres,
    required this.boughtPk,
    required this.morningLitres,
    required this.eveningLitres,
    required this.unsaidLitres,
  });

  /// Litres the farm sold, whoever's buffalo they came out of.
  final num soldLitres;
  final num soldPk;

  /// Litres bought off another farm, and what was owed for them.
  final num boughtLitres;
  final num boughtPk;

  /// The day split, across sales. [unsaidLitres] is what was entered before
  /// the app asked which milking — shown rather than shared out, because
  /// putting it in either half would be inventing it.
  final num morningLitres;
  final num eveningLitres;
  final num unsaidLitres;

  /// What the herd itself gave, as far as the books can tell: everything
  /// sold that was not bought in first.
  ///
  /// Negative would mean more milk was bought in than went out — which is
  /// either milk still in the tank or an entry somebody got wrong, and
  /// either way it is shown as it falls rather than clamped to zero.
  num get ownLitres => soldLitres - boughtLitres;

  /// What the trading made. Only meaningful when milk was actually bought
  /// in; on a farm selling nothing but its own it is simply the milk income.
  num get marginPk => soldPk - boughtPk;

  /// What the farm paid on average for a bought-in litre, and what it got
  /// for a litre sold. Null when there were none, rather than zero — no
  /// trade is not the same as a rate of nothing.
  num? get boughtRate => boughtLitres == 0 ? null : boughtPk / boughtLitres;
  num? get soldRate => soldLitres == 0 ? null : soldPk / soldLitres;

  /// Whether any milk was bought in at all. The card only earns its place on
  /// the report when it did.
  bool get trades => boughtLitres > 0 || boughtPk > 0;

  bool get isEmpty => soldLitres == 0 && soldPk == 0 && !trades;

  /// Reads the milk out of a stretch of the ledger.
  ///
  /// Litres come off the entry's own quantity, and only when it was measured
  /// in litres — a bulk deal written as one total with no quantity has no
  /// litres to count, and guessing them from the rate would be making up a
  /// figure the farm never wrote down.
  factory MilkBook.from(List<Txn> rows) {
    num soldL = 0, soldPk = 0, boughtL = 0, boughtPk = 0;
    num morning = 0, evening = 0, unsaid = 0;

    for (final t in rows) {
      if (t.isDeleted) continue;
      final litres = t.unit == 'L' ? (t.qty ?? 0) : 0;

      if (t.isMilkSale) {
        soldL += litres;
        soldPk += t.amount;
        switch (t.shift) {
          case MilkShift.morning:
            morning += litres;
          case MilkShift.evening:
            evening += litres;
          case null:
            unsaid += litres;
        }
      } else if (t.isMilkBoughtIn) {
        boughtL += litres;
        boughtPk += t.amount;
      }
    }

    return MilkBook(
      soldLitres: soldL,
      soldPk: soldPk,
      boughtLitres: boughtL,
      boughtPk: boughtPk,
      morningLitres: morning,
      eveningLitres: evening,
      unsaidLitres: unsaid,
    );
  }
}

/// What the farm is holding for one person, and has not handed back.
///
/// Somebody else's money sitting in the farm's cash. It matters that this
/// can never go below nothing: a negative figure here reads as the farm
/// being owed by a man the farm owes, and it takes the balance check down
/// with it — so the entry form checks a return against this before saving,
/// and refuses anything larger.
///
/// Lives here rather than on the store so the rule the form enforces is the
/// same code a test can run, instead of a second copy of it that agrees
/// until the day it does not.
num securityHeldFromIn(List<Txn> rows, String party) => rows
    .where((t) => partyKey(t.party) == partyKey(party))
    .fold<num>(0, (a, t) => a + _heldBy(t));

/// The same across every customer.
num securitiesHeldIn(List<Txn> rows) =>
    rows.fold<num>(0, (a, t) => a + _heldBy(t));

/// What one person is holding of the farm own money as a security.
///
/// The mirror of [securityHeldFromIn]: that is somebody else money in the
/// farm box, this is the farm money in somebody else pocket — a deposit on
/// a rented yard. Never a cost, because the farm has not spent it, and
/// never below nothing, which is what the entry form checks a refund
/// against.
num securityOutWithIn(List<Txn> rows, String party) => rows
    .where((t) => partyKey(t.party) == partyKey(party))
    .fold<num>(0, (a, t) => a + _outWith(t));

/// The same across everybody.
num securitiesOutIn(List<Txn> rows) =>
    rows.fold<num>(0, (a, t) => a + _outWith(t));

/// What one row does to a security figure: adds to it, takes from it, or —
/// and this is the case that bit — leaves it entirely alone.
///
/// These were written as "is it the one that adds? then add, otherwise
/// subtract", which is right only while the list handed in holds nothing
/// but securities. The store passes exactly that, so it read correctly for
/// months. Hand one the whole ledger and every sale and every bag of feed
/// comes off the deposit: a shop with fifty thousand on deposit and a
/// seven-thousand-six-hundred milk bill showed forty-two thousand four
/// hundred of deposit, which is a figure from nowhere.
/// A row taken off the books holds nothing and is owed nothing, the same
/// as everywhere else. The store hands these a list it has already sifted,
/// so no deposit has ever read wrong — but the comment above records what
/// happens when one of these is handed a list nobody expected, and a rule
/// that holds only for today's caller is the one that breaks tomorrow.
num _heldBy(Txn t) => t.isDeleted
    ? 0
    : t.isSecurityIn
    ? t.amount
    : t.isSecurityBack
    ? -t.amount
    : 0;

num _outWith(Txn t) => t.isDeleted
    ? 0
    : t.isSecurityOut
    ? t.amount
    : t.isSecurityRefund
    ? -t.amount
    : 0;

/// What a stretch of the ledger made, as the report page adds it up.
///
/// The page used to add this up inside itself, and it drifted. Two things
/// leave the cash without being a cost of running the farm: cattle and
/// equipment, which the farm still owns, and an advance against a wage,
/// which the man still owes. The page knew the first and not the second, so
/// the same stretch read 16,000 worse on the period tab than it did on the
/// summary beside it — on a page four partners share out on, which is the
/// one place a figure must never have two answers.
///
/// Here instead, beside [Books], which is where the other answer is worked
/// out. Two figures from one rule cannot disagree.
class ReportTotals {
  ReportTotals.of(List<Txn> rows)
    : moneyIn = rows
          .where((t) => !t.isDeleted && countedInReport(t) && t.type.isIncoming)
          .fold<num>(0, (a, t) => a + t.amount),
      gross = rows
          .where(
            (t) => !t.isDeleted && countedInReport(t) && !t.type.isIncoming,
          )
          .fold<num>(0, (a, t) => a + t.amount),
      assets = rows
          .where((t) => !t.isDeleted && t.isCapitalAsset)
          .fold<num>(0, (a, t) => a + t.amount),
      // Only the advances this page actually added up. One typed today is
      // a payment, which drops out with the other settlements; the ones
      // typed before the change are expenses and are still in [gross].
      // Taking off both would take the money off twice.
      advances = rows
          .where((t) => !t.isDeleted && t.isWageAdvance && countedInReport(t))
          .fold<num>(0, (a, t) => a + t.amount);

  /// Everything that came in, before anything is taken off.
  final num moneyIn;

  /// Everything that went out, cattle and advances still in it.
  final num gross;

  /// Cattle and equipment: the money bought something the farm still has.
  final num assets;

  /// Advance against a wage: the money is lent and comes back off the wage.
  final num advances;

  /// What the stretch cost to run.
  num get moneyOut => gross - assets - advances;

  /// What it made.
  num get net => moneyIn - moneyOut;
}

/// Whether the report counts this row at all.
///
/// A receipt against a sale, or a payment against a bill, is the same money
/// as the entry it settles — counting both would say the farm sold twice
/// what it did. A receipt or a payment tied to nothing is the only record
/// of that money, so it stays.
bool countedInReport(Txn t) =>
    !(t.type.isSettlement && !t.isLooseReceipt && !t.isLoosePayment);

/// What has already been handed over against one month's wage.
///
/// The farm pays a wage in pieces: five thousand one week, a thousand the
/// next, the rest at the end of the month. Every piece is its own entry and
/// the books had no way to put them together, so the form asked for the
/// whole wage every time and whoever was typing had to remember what had
/// already gone out.
///
/// Entries written from now on carry the month they are for — see
/// [Txn.wageFor] — and are added up by it. Everything written before this
/// has no such mark, so those fall back to the old way of looking: wage
/// entries dated inside [from]..[to]. A month holding some of each adds up
/// correctly, because the fallback only picks up rows that carry no mark of
/// their own.
num wagePaidSoFar(
  List<Txn> ledger, {
  required String who,
  required String wageFor,
  required DateTime from,
  required DateTime to,
}) {
  final key = partyKey(who);
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day, 23, 59, 59);

  return ledger
      .where(
        (t) =>
            !t.isDeleted &&
            t.category == salariesCategory &&
            partyKey(t.party) == key &&
            (t.wageFor == null
                ? !t.date.isBefore(start) && !t.date.isAfter(end)
                : t.wageFor == wageFor),
      )
      .fold<num>(0, (a, t) => a + t.amount);
}

/// What is still to go out on this month's wage.
///
/// The whole month's pay — his wage and whatever is allowed on top of it —
/// less what has already been handed over. Never below nothing: a month
/// overpaid is a thing to look at on the entries, not a negative figure on
/// a form.
num wageLeftToPay({required num monthly, required num paidSoFar}) {
  final left = monthly - paidSoFar;
  return left > 0 ? left : 0;
}

/// One man's line on a month's wage sheet.
class WageLine {
  const WageLine({
    required this.who,
    required this.monthly,
    required this.allowance,
    required this.allowanceFor,
    required this.paid,
    required this.advanceOff,
  });

  final String who;

  /// What the month comes to: his wage and whatever is allowed on top.
  final num monthly;
  final num allowance;
  final String allowanceFor;

  /// What has gone out against this month, in however many pieces.
  final num paid;

  /// How much of an earlier advance those wages took back.
  ///
  /// Shown rather than subtracted: the wage is the cost either way, and
  /// what the recovery changes is the cash a man walked away with, not
  /// what the farm owes him for the month.
  final num advanceOff;

  /// What the farm has still to hand over on this month.
  num get left => wageLeftToPay(monthly: monthly, paidSoFar: paid);

  /// What he actually took home: the wage paid, less the advance it
  /// recovered.
  num get inHand {
    final got = paid - advanceOff;
    return got > 0 ? got : 0;
  }

  bool get settled => left <= 0;
}

/// A month's wages, one line a man.
///
/// The farm asked for this as a record to keep: who was on the list that
/// month, what each was due, what actually went out and what is still
/// owed. Built from the ledger rather than stored, so a wage corrected
/// afterwards corrects the sheet with it.
///
/// Men who joined after the month ended, or left before it began, are not
/// on it — a sheet listing somebody who was not there that month is a sheet
/// somebody has to explain.
List<WageLine> wageSheet(
  List<Txn> ledger,
  List<Employee> staff, {
  required String wageFor,
  required DateTime from,
  required DateTime to,
}) {
  final rows = <WageLine>[];
  for (final man in staff) {
    final joined = DateTime(man.joinedOn.year, man.joinedOn.month, 1);
    if (joined.isAfter(to)) continue;
    final left = man.leftOn;
    if (left != null && left.isBefore(from)) continue;

    rows.add(
      WageLine(
        who: man.name,
        monthly: man.monthly,
        allowance: man.allowance,
        allowanceFor: man.allowanceFor,
        paid: wagePaidSoFar(
          ledger,
          who: man.name,
          wageFor: wageFor,
          from: from,
          to: to,
        ),
        advanceOff: _advanceOffWages(
          ledger,
          who: man.name,
          wageFor: wageFor,
          from: from,
          to: to,
        ),
      ),
    );
  }
  rows.sort((a, b) => b.monthly.compareTo(a.monthly));
  return rows;
}

/// What this month's wages took back off his advance.
num _advanceOffWages(
  List<Txn> ledger, {
  required String who,
  required String wageFor,
  required DateTime from,
  required DateTime to,
}) {
  final key = partyKey(who);
  // The take-back rows point at the wage they came off, so the wages for
  // this month are found first and their recoveries read off those.
  final wages = ledger
      .where(
        (t) =>
            !t.isDeleted &&
            t.category == salariesCategory &&
            partyKey(t.party) == key &&
            (t.wageFor == null
                ? !t.date.isBefore(DateTime(from.year, from.month, from.day)) &&
                      !t.date.isAfter(
                        DateTime(to.year, to.month, to.day, 23, 59, 59),
                      )
                : t.wageFor == wageFor),
      )
      .map((t) => t.id)
      .toSet();
  if (wages.isEmpty) return 0;

  return ledger
      .where(
        (t) =>
            !t.isDeleted &&
            t.isWageAdvanceBack &&
            wages.contains(t.settlesTxnId),
      )
      .fold<num>(0, (a, t) => a + t.amount);
}

/// Where a man stands if he walks off the farm today.
class Settlement {
  const Settlement({
    required this.upTo,
    required this.daysWorked,
    required this.earned,
    required this.paid,
    required this.advanceOwed,
    required this.loanOwed,
    required this.aDay,
  });

  /// The day the sum is worked out to, both ends counted.
  final DateTime upTo;
  final int daysWorked;

  /// What he has earned since the day he started — each month against its
  /// own length, so a February he worked right through pays the same as an
  /// October.
  final num earned;

  /// Every rupee of wages that has gone out to him, all of it.
  final num paid;

  /// What is still standing against earlier advances.
  final num advanceOwed;

  /// And against loans, which are the same money in a different coat: out
  /// of the farm's cash and in his pocket until a wage takes it back.
  final num loanOwed;

  /// What a day of his is worth, at the rate of the month he is in.
  final num aDay;

  /// Earned, less what he has had: wages paid and the advance he still
  /// owes. Positive means the farm owes him; negative means he has drawn
  /// more than he has worked for.
  num get net => earned - paid - advanceOwed - loanOwed;

  bool get farmOwes => net > 0;
  bool get heOwes => net < 0;
  bool get square => net == 0;

  /// What the farm would hand over to close his account today.
  num get toPay => net > 0 ? net : 0;

  /// What he has drawn beyond what he has earned.
  num get over => net < 0 ? -net : 0;

  /// How many more days he would have to work before his account comes to
  /// nothing.
  ///
  /// Rounded up, because a part day does not square an account — and a man
  /// told "four and a bit days" will work four and still owe.
  int get daysToSquare {
    if (net >= 0 || aDay <= 0) return 0;
    return (over / aDay).ceil();
  }

  /// The day that lands on.
  DateTime get squareOn => upTo.add(Duration(days: daysToSquare));
}

/// Where a man stands if he leaves — the farm's own question, asked plainly.
///
/// Nobody joins on the first. A gawala taken on on the 20th of October is
/// owed to the 19th of November, and the farm pays him along the way as the
/// days build up. When he says he is going, two figures decide everything
/// and neither of them was anywhere in the app: what is left to hand him,
/// or — if he has drawn ahead of his work — how many more days he has to
/// stay before the two sides meet.
///
/// Worked out over his whole time here rather than over one month, because
/// that is what settling up means: everything he has earned against
/// everything he has had.
Settlement settleUp(List<Txn> ledger, Employee man, {DateTime? upTo}) {
  final day = upTo ?? DateTime.now();
  final to = DateTime(day.year, day.month, day.day);
  // A man who has already left is settled to his last day, not to today.
  final end = man.leftOn != null && man.leftOn!.isBefore(to)
      ? DateTime(man.leftOn!.year, man.leftOn!.month, man.leftOn!.day)
      : to;

  final key = partyKey(man.name);
  final paid = ledger
      .where(
        (t) =>
            !t.isDeleted &&
            t.category == salariesCategory &&
            partyKey(t.party) == key,
      )
      .fold<num>(0, (a, t) => a + t.amount);

  return Settlement(
    upTo: end,
    daysWorked: man.daysTo(end),
    // His own months, not the calendar's. A run of 31 days from the 20th
    // to the 19th is one whole month and pays one whole wage.
    earned: man.earnedTo(end),
    paid: paid,
    advanceOwed: advanceOwed(ledger, who: man.name),
    loanOwed: staffLoanOwed(ledger, who: man.name),
    aDay: man.aDay,
  );
}

/// What one man on the wage list still owes against loans.
///
/// The advance's twin, and simpler than it. An advance has history behind
/// it: wages written before the taking-back had a row of its own say on
/// themselves what they recovered, so [advanceOwed] has to read that too.
/// A loan has no such past — it begins with its own row and every rupee
/// recovered has one — so the sum is what went out less what came back.
///
/// Never below nothing. A man recovered from twice is a thing to look at
/// on the entries, not a negative balance quietly paying down nothing.
num staffLoanOwed(List<Txn> ledger, {required String who, String? ignoring}) {
  final key = partyKey(who);
  var lent = 0 as num;
  var back = 0 as num;

  for (final t in ledger) {
    if (t.isDeleted || t.id == ignoring) continue;
    if (partyKey(t.party) != key) continue;
    if (t.isStaffLoan) {
      lent += t.amount;
    } else if (t.isStaffLoanBack) {
      back += t.amount;
    }
  }

  final left = lent - back;
  return left <= 0 ? 0 : left;
}

/// What the whole wage list owes the farm against loans.
///
/// The farm's money, in somebody else's pocket — so it belongs in what the
/// farm is worth, exactly as an advance does. Counted man by man and never
/// below nothing for any of them, so one man recovered from twice cannot
/// quietly pay down another man's loan.
num staffLoansOwed(List<Txn> ledger) {
  final names = <String>{};
  for (final t in ledger) {
    if (t.isDeleted) continue;
    if (!t.isStaffLoan && !t.isStaffLoanBack) continue;
    final key = t.party.trim();
    if (key.isNotEmpty) names.add(key);
  }
  return names.fold<num>(0, (a, name) => a + staffLoanOwed(ledger, who: name));
}

// ---------------------------------------------------------------------------
// Ten days at a time.

/// One stretch of a month, and the entries dated inside it.
class Stretch {
  const Stretch({required this.from, required this.to, required this.rows});

  /// The first day of the stretch and the last, both counted.
  final DateTime from;
  final DateTime to;

  /// The entries that fall in it, in the order they were handed in — so a
  /// list read newest first stays newest first inside each stretch.
  final List<Txn> rows;

  /// Which of the three it is: 0 for the 1st to the 10th, 1 for the 11th to
  /// the 20th, 2 for the 21st to the month's end.
  int get part => from.day <= 10 ? 0 : (from.day <= 20 ? 1 : 2);
}

/// Which of the three stretches a day falls in: 0, 1 or 2.
int _partOf(int day) => day <= 10 ? 0 : (day <= 20 ? 1 : 2);

/// The three stretches a running account is read in: the 1st to the 10th,
/// the 11th to the 20th, and the 21st to whatever day the month ends on.
///
/// This is how milk is actually billed. The farm sells to Amir Dairy every
/// morning, so one name holds thirty entries a month, and the question put
/// to the page is never "what is the month" — the name's own line already
/// says that. It is "what does the first ten days come to", because that is
/// the figure the two of them settle on, and counting thirty rows on a phone
/// to find it is how a figure gets argued over.
///
/// Three stretches and not four: the last one carries the 29th, 30th and
/// 31st, so a month is read the same way whether it holds 28 days or 31 —
/// the same rule the wages already follow.
///
/// A stretch with nothing in it is not returned. A name traded with twice in
/// the month shows the two stretches those days fell in and no empty third.
///
/// One handful of money that settled many days stays whole: every row of a
/// take goes where the take's first row went, so adding the stretches up
/// comes to exactly what the name comes to and the page cannot disagree
/// with itself.
List<Stretch> tenDayStretches(List<Txn> rows) {
  final held = <String, List<Txn>>{};
  final where = <String, ({int year, int month, int part})>{};
  final takeAt = <String, String>{};

  String keyOf(({int year, int month, int part}) at) =>
      '${at.year}-${at.month}-${at.part}';

  for (final txn in rows) {
    var at = (
      year: txn.date.year,
      month: txn.date.month,
      part: _partOf(txn.date.day),
    );

    // A take's slices are one payment. Wherever its first row landed, the
    // rest land with it.
    if (txn.isPartOfATake) {
      final seen = takeAt[txn.takeId!];
      if (seen != null) {
        at = where[seen]!;
      } else {
        takeAt[txn.takeId!] = keyOf(at);
      }
    }

    final key = keyOf(at);
    where[key] = at;
    held.putIfAbsent(key, () => []).add(txn);
  }

  final out = <Stretch>[];
  for (final key in held.keys) {
    final at = where[key]!;
    final firstDay = at.part == 0 ? 1 : (at.part == 1 ? 11 : 21);
    final lastDay = at.part == 0
        ? 10
        : at.part == 1
        ? 20
        // The 0th of next month is the last of this one, whatever it holds.
        : DateTime(at.year, at.month + 1, 0).day;
    out.add(
      Stretch(
        from: DateTime(at.year, at.month, firstDay),
        to: DateTime(at.year, at.month, lastDay),
        rows: held[key]!,
      ),
    );
  }

  // Newest first, matching the list they came from.
  out.sort((a, b) => b.from.compareTo(a.from));
  return out;
}

/// What the farm has given up on, all time — money it will never see.
///
/// Three shapes and they are one thing: a sale the customer is never going
/// to pay for, an animal taken off the books, an advance a man walked away
/// owing. No cash moves on the day any of them is written — the money went,
/// or never came, long before — so they sit outside every cash figure and
/// nowhere in the ones that say what the farm is owed.
///
/// Which is exactly why the farm asked for it on its own line: "jo gaya
/// kabhi wapas ni ahega". A cost that is spread through the running total
/// is a cost nobody ever looks at twice, and this is the one worth looking
/// at — it is the price of who the farm trusts.
num givenUpOn(List<Txn> ledger) => ledger
    .where((t) => !t.isDeleted && t.movedNoCash)
    .fold<num>(0, (a, t) => a + t.amount);

// ---- one man's wage, month by month ----

/// One piece of one month's wage.
///
/// The farm pays a wage in parts — five thousand on the 5th, ten on the
/// 28th, the rest in the first week of the next month — and the slip has
/// to show the parts, not just what they came to. A man who is told
/// "November: 24,000 paid" cannot check that against anything. Told "5
/// Nov 5,000, 28 Nov 10,000, 3 Dec 9,000" he can check every one of them
/// against the day he was handed the money.
class WagePart {
  const WagePart({
    required this.date,
    required this.amount,
    required this.note,
    required this.handOverLine,
    required this.enteredBy,
    required this.carriesItsMonth,
    this.taggedTo,
  });

  final DateTime date;
  final num amount;
  final String note;

  /// "Cash · Riaz", when the money has moved.
  final String handOverLine;
  final String enteredBy;

  /// True when the entry says which month it is for.
  ///
  /// Entries written before the books recorded that have to be found by
  /// their date instead, which puts November's wage paid on the 3rd of
  /// December into December. The slip marks those rather than hiding the
  /// guess — see [Txn.wageFor].
  final bool carriesItsMonth;

  /// The month this entry was tagged to, when no run of his is named
  /// after it.
  ///
  /// Set only on a stray — a wage marked for a month that stopped
  /// existing when the page moved onto his own runs. It is shown with
  /// the month it was tagged to beside it, because the alternative is
  /// money that silently leaves the page.
  final String? taggedTo;
}

/// One month of one man's wage: what he earned, and what went out against it.
class WageMonth {
  WageMonth({
    required this.key,
    required this.from,
    required this.to,
    required this.due,
    required this.fullMonth,
    required this.advanceOff,
    required this.parts,
    this.running = false,
  });

  /// '2026-11' — the same mark the entries themselves carry.
  final String key;

  /// The calendar month, which is the window the salary form itself asks
  /// on. The two have to agree: a slip that works the month out one way
  /// and the form another is how this app would come to show one figure
  /// and pay a different one.
  final DateTime from;
  final DateTime to;

  /// What the month earned him.
  ///
  /// A whole month pays the whole wage; a man who joined or left partway
  /// through is owed for the days he was here. [Employee.payForWindow]
  /// settles both.
  final num due;

  /// What a whole month of his is worth, so a part month can say it is one.
  ///
  /// Carried rather than compared against his record outside, because the
  /// record may have been raised since: a month paid at the old wage is not
  /// a part month, and calling it one would have the page invent a
  /// shortfall nobody owes.
  final num fullMonth;

  /// True when the month is still running — today falls inside it.
  ///
  /// Counted to today and not to the last of the month, because a page
  /// that charges a whole December on the tenth says the farm owes money
  /// nobody has worked for yet, and the figure it is short by is the one
  /// figure on this page that has to be right.
  final bool running;

  /// True when he was only here for part of this month.
  ///
  /// A month still running is short for a reason of its own and is not
  /// this: nobody joined or left, the days simply have not happened.
  bool get partMonth => due > 0 && due < fullMonth && !running;

  /// What this month's wages took back off an advance already drawn.
  final num advanceOff;

  /// Every piece paid against this month, oldest first.
  final List<WagePart> parts;

  /// Wages tagged to a month none of his runs is named after.
  ///
  /// Not counted in [paid] — they are shown so somebody can retag them,
  /// not quietly folded into a run they may not belong to. Counting them
  /// would be the app deciding where another man's money goes.
  final List<WagePart> strays = [];

  num get paid => parts.fold<num>(0, (a, p) => a + p.amount);

  /// What the farm still has to hand over on this month.
  num get left {
    final l = due - paid;
    return l > 0 ? l : 0;
  }

  /// What went out over and above the month's wage.
  ///
  /// Shown rather than swallowed. It is usually a wage typed against the
  /// wrong month, and the only way anybody finds that is by seeing it.
  num get over {
    final o = paid - due;
    return o > 0 ? o : 0;
  }

  /// What he actually took home, once the advance had its share.
  num get inHand {
    final g = paid - advanceOff;
    return g > 0 ? g : 0;
  }

  bool get settled => left <= 0 && paid > 0;
  bool get untouched => parts.isEmpty && strays.isEmpty;
  int get pieces => parts.length;

  /// Whether there is anything to open the card for.
  ///
  /// A run with nothing paid against it but a stray marked at it still has
  /// something to show, and a card that will not open is a card that hides
  /// money.
  bool get opens => parts.isNotEmpty || strays.isNotEmpty;
}

/// What the farm owes one man and what it has paid him, a month at a time.
///
/// The farm asked for this and the reason is worth keeping: a wage goes out
/// in pieces, so the one figure a salary slip used to show — everything
/// ever paid him — answers no question anybody has. Whoever is paying wants
/// to know which month is short, and the man being paid wants to know the
/// same thing about a different month. Both are reading for a month that
/// does not add up, and neither can find it in a total.
///
/// Every month from the one he joined in to [upTo] is on the list, the
/// latest first, including the months nothing went out in — a month with
/// nothing against it is the most important line on the page, and leaving
/// it off is how it stays unnoticed.
///
/// A man who has left stops at the month he left in. Settling him up to
/// today when he went three weeks ago would show the farm owing him for
/// weeks he was not here.
List<WageMonth> wageMonthsFor(
  List<Txn> ledger,
  Employee who, {
  required DateTime upTo,
}) {
  final key = partyKey(who.name);

  // His wage entries, gathered once. Walking the whole ledger a month at a
  // time is the same work done twelve times over.
  final wages =
      ledger
          .where(
            (t) =>
                !t.isDeleted &&
                t.category == salariesCategory &&
                partyKey(t.party) == key,
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  // What each wage took back off an advance, read off the take-back rows
  // that point at it.
  final tookBack = <String, num>{};
  for (final t in ledger) {
    if (t.isDeleted || !t.isWageAdvanceBack) continue;
    final on = t.settlesTxnId;
    if (on == null) continue;
    tookBack[on] = (tookBack[on] ?? 0) + t.amount;
  }

  final today = DateTime(upTo.year, upTo.month, upTo.day);

  // The last day this page reaches. A man who has gone stops on the day
  // he went: settling him up to today when he left three weeks ago would
  // show the farm owing him for weeks he was not here.
  final leftOn = who.leftOn;
  final last = leftOn == null
      ? today
      : (DateTime(leftOn.year, leftOn.month, leftOn.day).isBefore(today)
            ? DateTime(leftOn.year, leftOn.month, leftOn.day)
            : today);

  /// Whether the page stops because today is as far as it goes, rather
  /// than because he has left.
  final stoppedToday = leftOn == null || !last.isBefore(today);

  final out = <WageMonth>[];
  final seen = <String>{};

  // His own months, not the calendar's.
  //
  // The farm pays in runs that start on the day he started — a man taken
  // on the 20th works 20 October to 19 November and is paid November's
  // wage for it, which is what the farm calls that run and what it hands
  // over for it. Split across the calendar instead, his first wage came
  // out as twelve days of October and a whole November: two lines that
  // match nothing anybody said, and that no payment lands against
  // cleanly. The farm put it plainly — "19 Nov tk us ki salary Nov me
  // count hogi".
  //
  // A man taken on the first works the calendar month, and nothing about
  // him changes.
  var from = DateTime(who.joinedOn.year, who.joinedOn.month, who.joinedOn.day);
  // A man is not paid five years in one go, and a loop over his wages
  // should not be the thing that hangs the phone if a date goes wrong.
  for (var guard = 0; guard < 600 && !from.isAfter(last); guard++) {
    final next = Employee.nextCycle(from);
    final to = next.subtract(const Duration(days: 1));

    // Named by the month it ends in, because that is the wage the farm
    // means when it says "November".
    final k = '${to.year}-${to.month.toString().padLeft(2, '0')}';
    seen.add(k);

    // The run that has not finished is counted to today.
    //
    // Charged to its last day it would say, on the tenth of December,
    // that the farm is short on a run three weeks of which has not
    // happened. The page exists to say what is owed, and a figure that
    // cannot be owed yet is worse than no figure at all.
    // Cut short by today, not by his leaving.
    //
    // A man who has gone has a last run that is short for a reason of its
    // own, and the page says that about it instead. Calling it "not
    // finished yet" would be the app telling the farm to wait for days
    // nobody is going to work.
    final running = stoppedToday && !to.isBefore(last) && !from.isAfter(last);
    final earnedEnd = running ? last : to;

    final mine = wages.where(
      (t) => t.wageFor == null
          ? !t.date.isBefore(from) &&
                !t.date.isAfter(DateTime(to.year, to.month, to.day, 23, 59, 59))
          : t.wageFor == k,
    );

    final parts = [
      for (final t in mine)
        WagePart(
          date: t.date,
          amount: t.amount,
          note: t.note,
          handOverLine: t.handOverLine,
          enteredBy: t.createdByName,
          carriesItsMonth: t.wageFor != null,
        ),
    ];

    // What this run earned him, read off the same reckoning the
    // settlement uses — his total to the end of it, less his total to
    // the day before it began. Taken as a difference on purpose: the
    // months on this page then add up to exactly what the "if he leaves"
    // card says, and the two can never drift apart.
    final due =
        who.earnedTo(earnedEnd) -
        who.earnedTo(from.subtract(const Duration(days: 1)));

    if (due > 0 || parts.isNotEmpty) {
      out.add(
        WageMonth(
          key: k,
          from: from,
          to: to,
          due: due,
          fullMonth: who.monthlyOn(from),
          advanceOff: mine.fold<num>(0, (a, t) => a + (tookBack[t.id] ?? 0)),
          parts: parts,
          running: running,
        ),
      );
    }
    from = next;
  }

  // Money tagged to a month none of his runs is named after.
  //
  // His runs are named by the month they end in, so a man taken on the
  // 20th of October has no October at all — and a wage somebody tagged
  // 'October' before this would have dropped off the page entirely.
  // Money that quietly stops being shown is the one failure these books
  // cannot survive, so it is shown on the run its own date falls in,
  // saying which month it was tagged to.
  final orphans = wages.where(
    (t) => t.wageFor != null && !seen.contains(t.wageFor),
  );
  for (final t in orphans) {
    final on = DateTime(t.date.year, t.date.month, t.date.day);
    WageMonth? home;
    for (final m in out) {
      if (!on.isBefore(m.from) && !on.isAfter(m.to)) {
        home = m;
        break;
      }
    }
    if (home == null && out.isNotEmpty) home = out.last;
    if (home == null) continue;
    home.strays.add(
      WagePart(
        date: t.date,
        amount: t.amount,
        note: t.note,
        handOverLine: t.handOverLine,
        enteredBy: t.createdByName,
        carriesItsMonth: true,
        taggedTo: t.wageFor,
      ),
    );
  }
  // Latest first: the month somebody opens this page about is almost
  // always the one that has just gone.
  return out.reversed.toList();
}

/// What a run of months comes to — the total the farm also asked to see.
///
/// Added up off the same months the page lists, so the foot of the slip
/// cannot disagree with the lines above it.
({num due, num paid, num left, num advanceOff, num inHand}) wageTotals(
  List<WageMonth> months,
) {
  var due = 0 as num;
  var paid = 0 as num;
  var left = 0 as num;
  var off = 0 as num;
  for (final m in months) {
    due += m.due;
    paid += m.paid;
    left += m.left;
    off += m.advanceOff;
  }
  final hand = paid - off;
  return (
    due: due,
    paid: paid,
    left: left,
    advanceOff: off,
    inHand: hand > 0 ? hand : 0,
  );
}

/// The ten-day runs whose buyer has paid the farm, as
/// `partyKey(buyer)|runId`.
///
/// Both farms' milk leaves on one round and comes back as one sale, and
/// the buyer settles a run in one go — the 1st to the 10th, then the 11th
/// to the 20th. So a run is either paid for or it is not, and the other
/// farm's share of it is money the farm is holding or money still with the
/// buyer accordingly.
///
/// Worked out from the farm's own books rather than kept as a flag on each
/// line of his account, because the answer already lives in the books and
/// a flag would be a second copy of it to fall out of step with.
Set<String> settledRunsIn(List<Txn> ledger) {
  final owing = <String>{};
  final seen = <String>{};
  for (final t in ledger) {
    if (t.isDeleted) continue;
    if (t.type != TxnType.sale || t.category != milkCategory) continue;
    final k = '${partyKey(t.party)}|${runIdOf(t.date)}';
    seen.add(k);
    if (t.outstanding > 0) owing.add(k);
  }
  return seen.difference(owing);
}
