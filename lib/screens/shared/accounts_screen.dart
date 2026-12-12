import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../i18n/samjhao.dart';
import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/contribution_repo.dart';
import '../../services/allocation.dart';
import '../../services/db.dart';
import '../../services/partner_farm_repo.dart';
import '../../services/statement.dart';
import '../../services/txn_repo.dart';
import '../../state/farm_store.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/category_field.dart';
import '../../widgets/entry_actions.dart';
import '../../widgets/party_field.dart';
import '../../widgets/photo.dart';
import '../../widgets/khaata_pending.dart';
import '../../widgets/pick_sheet.dart';
import '../../widgets/ui.dart';
import 'new_entry_screen.dart';
import 'split_sheet.dart';

/// The five ways of looking at the ledger, each with its own colour.
///
/// The colour is the point. Five identically blue chips meant that once the
/// page had scrolled you could no longer tell which one you had pressed, so
/// the chosen filter now paints the figure at the top of the page as well as
/// its own chip. The colours are the money colours, not new ones: what has
/// come in is green, what has gone out is red, what is still owed either way
/// is pale.
enum AccountsFilter {
  all('All'),

  /// The two cash views: rows where the money actually moved.
  ///
  /// These are the answer to the farm's own complaint about this page. A milk
  /// sale on credit and the receipt that settles it three weeks later are two
  /// rows, and on the "All" list they sit there looking like two sales. They
  /// have to both be there — one is the trade, the other is the day the money
  /// came — but a person counting what has come in should not have to know
  /// which of them to skip. So these two lists carry one row per rupee: an
  /// entry settled on the spot, or the settlement of one that was not.
  received('Received'),
  paidOut('Paid'),

  receivable('To receive'),
  payable('To pay'),
  sales('Sales'),
  expenses('Expenses'),

  /// What the money bought, split two ways.
  ///
  /// The farm's question: eighteen lakh went out, and how much of it is gone
  /// and how much is standing in the shed? Running costs eat the profit;
  /// buffaloes and equipment do not, because the farm still has them. The
  /// one figure for "spent" could not answer it, and it is the difference
  /// between a bad month and a month that bought a herd.
  running('Running cost'),
  assets('Farm assets');

  const AccountsFilter(this.label);

  final String label;

  /// Read fresh every time, because the money colours differ between the
  /// three skins — a red that reads on paper is a bruise on a black page.
  Color get tone => switch (this) {
    AccountsFilter.all => T.accent600,
    AccountsFilter.sales || AccountsFilter.received => T.moneyIn,
    AccountsFilter.expenses ||
    AccountsFilter.paidOut ||
    AccountsFilter.running => T.moneyOut,
    AccountsFilter.assets => T.accent700,
    AccountsFilter.receivable => T.moneyGet,
    AccountsFilter.payable => T.moneyDue,
  };

  /// The one figure this view is about.
  num totalFrom(Books books) => switch (this) {
    AccountsFilter.all => books.cash,
    AccountsFilter.sales => books.sales,
    AccountsFilter.expenses => books.costs,
    AccountsFilter.received => books.paidSales + books.receipts,
    AccountsFilter.paidOut => books.paidOut,
    AccountsFilter.receivable => books.receivable,
    AccountsFilter.payable => books.payable,
    AccountsFilter.running => books.costs,
    AccountsFilter.assets => books.assetsBought,
  };

  String get heading => switch (this) {
    AccountsFilter.all => 'Cash in hand',
    AccountsFilter.sales => 'Sales this period',
    AccountsFilter.expenses => 'Running costs',
    AccountsFilter.received => 'Money received',
    AccountsFilter.paidOut => 'Money paid out',
    AccountsFilter.receivable => 'Still to collect',
    AccountsFilter.payable => 'Still to pay',
    AccountsFilter.running => 'Running cost',
    AccountsFilter.assets => 'What the farm keeps',
  };

  /// True on the two lists that carry one row per rupee, where a figure at
  /// the top of the page is a total of money and not of entries.
  bool get isCashView =>
      this == AccountsFilter.received || this == AccountsFilter.paidOut;
}

/// The farm ledger: everything bought and sold, and what is still outstanding.
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({
    super.key,
    this.initialFilter = AccountsFilter.all,
    this.initialParty,
    this.inShell = false,
  });

  /// True only where the shell has already put a page around this.
  ///
  /// The two tab bodies pass it; nothing else does, and that is the point of
  /// which way round the default sits. Opened as a page of its own this
  /// screen was a bare body with no Scaffold over it, and Flutter draws text
  /// with no Material above it the way it draws a mistake: black ground,
  /// yellow underline under every line. It is the debug paint for "this
  /// widget is not inside a page", and the farm met it by tapping a figure
  /// on its own Co-founders page.
  ///
  /// Every other screen reached this way — the report, a statement — carries
  /// its own [FarmScaffold] and always did. This one did not, because it had
  /// only ever been a tab. Defaulting to a page means the next person to
  /// push it, having forgotten this field exists, gets a page; the opposite
  /// default means they get the yellow underlines, and they will not know
  /// why.
  final bool inShell;

  /// Opened already narrowed to one name.
  ///
  /// A figure on somebody's account panel is a question — when did this
  /// become that, and out of what — and the answer is the list of entries
  /// behind it. Tapping it should land on them rather than on the whole
  /// farm's ledger with the name still to be picked.
  final String? initialParty;

  final AccountsFilter initialFilter;

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

/// Whose money a figure on this page is counting.
///
/// Both farms' milk goes out on one round and comes back as one sale, so
/// every figure built on those sales can be read three ways. Naming the
/// three and making the reader pick one is the only way the page can be
/// sure which reading he left with.
enum _Whose {
  both('Both farms'),
  ours('Char Yar only'),
  his('The other farm only');

  const _Whose(this.label);

  final String label;
}

class _AccountsScreenState extends State<AccountsScreen> {
  late AccountsFilter _filter = widget.initialFilter;

  /// Narrowed to one name, or one kind of entry, or both. Null is everybody
  /// and everything.
  ///
  /// Kept apart from the tab and applied on top of it, because together they
  /// answer the question the farm actually asks: pick Kashif on the "To
  /// receive" tab and you have what Kashif still owes. Picking a name does not
  /// move you off the tab you were reading.
  late String? _party = widget.initialParty;
  String? _category;

  /// Whose money the page is counting: both farms' together, the farm's
  /// own, or the other farm's.
  ///
  /// A sale on the round is one trade and two farms' milk. The buyer owes
  /// the whole of it, so the whole of it is what the farm chases at the
  /// gate — but only part of it stays the farm's once it is in hand. A
  /// page that showed one of those two figures without saying which made
  /// a liar of whoever came to it with the other reading in his head.
  _Whose _whose = _Whose.both;

  /// Narrowed to one ten-day run, or null for all of them.
  ///
  /// The farm settles in tens — the 1st to the 10th, the 11th to the 20th,
  /// the 21st to whatever the month ends on. Asked what a buyer took in the
  /// first ten days of December, a page that only breaks by month cannot
  /// answer, and the farm was adding a column of rows by eye to find out.
  String? _run;

  String? _busyId;

  bool _settling = false;

  /// How much is being handed over. Empty means all of it.
  ///
  /// This one figure is the whole of the interaction. The round sells on
  /// credit twice a day, so a customer paying on Friday is paying off a dozen
  /// entries — and ticking twelve boxes to say so is twelve taps to tell the
  /// app something it can work out from one number. Type what is in your hand
  /// and the entries it reaches tick themselves, oldest first, with the one it
  /// stops part way through showing how far it got.
  final _taking = TextEditingController();

  @override
  void dispose() {
    _taking.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AccountsScreen old) {
    super.didUpdateWidget(old);
    // A tile on Home can jump straight to a preset filter.
    if (old.initialFilter != widget.initialFilter) {
      setState(() => _filter = widget.initialFilter);
    }
  }

  /// The whole ledger as one running account, newest first.
  ///
  /// It used to be shown a period at a time, behind a row of month chips.
  /// That was wrong in the way that matters: the moment a period was settled
  /// its entire ledger left the screen — and a period that was sealed but not
  /// yet closed had no chip at all, so it could not be reached from anywhere.
  /// The farm's books are read as one account. Where a period ended is drawn
  /// as a line through the list.
  @override
  Widget build(BuildContext context) {
    final store = context.watch<FarmStore>();
    final session = context.watch<Session>();
    final isMaster = session.role == Role.master;
    final l = L.of(context);
    final books = store.books;

    // One ledger, held by the store and read by everything that wants it.
    // Opening a second listener on the same query here only meant the same
    // rows arriving twice.
    final ledger = StreamBuilder<List<FarmMonth>>(
      stream: Db.watchPeriods(),
      builder: (context, periodSnap) {
        final periods = periodSnap.data ?? const <FarmMonth>[];
        final everything = store.ledger;
        final loading = !store.ready;
        final rows = ledgerOrder(_narrow(_rows(everything, store)));
        // Split where the work is. Anything still owing goes above the
        // settle bar; anything finished with goes below it.
        final open = rows.where((t) => t.outstanding > 0).toList();
        final done = rows.where((t) => t.outstanding <= 0).toList();
        // The names and kinds actually in the books, rather than a fixed
        // list: a customer who has never traded is not worth offering.
        // One row per person, under the spelling the farm uses most — not
        // one row per way anybody has ever typed it.
        // Who you can narrow the page to — which is not the same list as
        // the names you may write on an entry.
        //
        // This filter already looks at both halves of a name on an entry:
        // who the trade was with, and whose hands the money went through
        // (see [_narrow]). The list offered, though, was only ever the
        // first half — so a man who has only ever handled money could not
        // be picked at all, and the farm went hunting thirteen entries
        // one tab at a time under a name the page would have found in one
        // press if it had been on the list.
        final parties = _withHandlers(store.partyBook, everything);
        final categories = _distinct(everything, (t) => t.category);

        return PageBody(
          children: [
            // Milk that has gone out on khaata and is on nobody's bill.
            //
            // Above the ledger and not in it: milk with no price agreed is
            // litres, not money, and a row of it in the ledger would move
            // every total on the page the day somebody typed a rate. The
            // four of them can still see what is out there — which is what
            // the farm asked for — and the money appears beside the litres
            // the moment a rate is settled.
            if (_party == null && _filter == AccountsFilter.all) ...[
              KhaataPending(days: store.unbilledDeliveries),
              const SizedBox(height: T.gap),
            ],

            // Narrowed to one person, the figure on the left is only half the
            // answer: it says what this tab is about, not where the account
            // stands. So the balance goes beside it, worked out the same way
            // the statement works it out — and the advance under both,
            // subtracted from neither, because it is their money and not a
            // payment against any of this.
            if (_party != null)
              _PartyHead(
                party: _party!,
                heading: l.t(_filter.heading),
                shown: rs(_total(books, rows)),
                count: rows.length,
                balance: buildStatement(
                  rows: everything,
                  party: _party,
                ).closing,
                securityHeld: store.securityHeldFrom(_party!),
                tone: _filter.tone,
              )
            else
              HeroCard(
                label: l.t(_filter.heading),
                value: rs(_total(books, rows)),
                gradient: T.washOf(_filter.tone),
                // The figure above is a balance the farm keeps; this is what
                // is actually on the page under it. They are not the same
                // number, and the second one used to sit at the very bottom
                // past thirty entries — so the farm scrolled the whole list
                // to find a total it had already asked for at the top.
                note: loading
                    ? l.t('Loading…')
                    : l.t3(
                        '%s entries · %s on this page',
                        '${_comesTo(rows).entries}',
                        rs(_comesTo(rows).total),
                      ),
                trailing: Tag(periodLabel(store.month, short: true)),
              ),

            // Why the figure above is short of the rows below it.
            //
            // The rows carry what really moved — the whole bill, the whole
            // sale. The figure above is the farm's own part of them. Both
            // are right, and a page that showed the two without saying why
            // they differ is a page that makes somebody doubt the books.
            if (_otherFarmShows(books)) ...[
              const SizedBox(height: 10),
              RegCard(
                stripe: T.accent600,
                wash: T.accent600.withValues(alpha: 0.06),
                child: switch (_filter) {
                  AccountsFilter.sales => Text(
                    l.t2(
                      'The entries below are the whole sale. %s of it is '
                      'the other farm\'s milk and is not in the figure '
                      'above — the farm collected it and owes it on.',
                      rs(books.otherFarmMilk),
                    ),
                    style: T.body,
                  ),

                  // Both farms' money, said as three figures rather
                  // than one. The farm chases the whole of it from the
                  // buyer, so the whole of it is the figure that
                  // matters at the gate — but only part of it will
                  // still be the farm's once it is in hand, and a page
                  // that shows one of those two numbers makes a liar
                  // of whichever reading somebody came with.
                  AccountsFilter.receivable => _Split(
                    whole: books.receivable,
                    ours: books.receivableOurs,
                    his: books.receivableOther,
                    wholeLabel: l.t('To collect, both farms'),
                    oursLabel: l.t('The farm\'s own'),
                    note: l.t(
                      'The farm collects all of it from the buyer. His '
                      'part goes onto his account the moment it lands.',
                    ),
                  ),

                  AccountsFilter.payable => _Split(
                    whole: books.payable,
                    ours: books.payableOurs,
                    his: books.payableOther,
                    wholeLabel: l.t('To pay, both farms'),
                    oursLabel: l.t('The farm\'s own'),
                    note: l.t(
                      'The farm settles all of it with the supplier. His '
                      'part he owes back, and is already on his account.',
                    ),
                  ),

                  _ => Text(
                    l.t2(
                      'The entries below are the whole bill. %s of it is '
                      'the other farm\'s and is not in the figure above — '
                      'the farm paid it and he owes it back.',
                      rs(books.otherFarmSpent),
                    ),
                    style: T.body,
                  ),
                },
              ),
            ],

            const SizedBox(height: T.pad),

            _FilterBar(
              filter: _filter,
              onPick: (f) => setState(() => _filter = f),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Flexible(
                  child: PickPill(
                    icon: Icons.person_outline,
                    label: _party ?? l.t('Anyone'),
                    chosen: _party != null,
                    onClear: () => setState(_clearParty),
                    onTap: () => _pick(
                      title: l.t('Whose entries?'),
                      options: parties,
                      allLabel: l.t('Everybody'),
                      current: _party,
                      onPicked: (v) => setState(() {
                        _clearParty();
                        _party = v;
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: PickPill(
                    icon: Icons.sell_outlined,
                    label: _category ?? l.t('Anything'),
                    chosen: _category != null,
                    onClear: () => setState(() => _category = null),
                    onTap: () => _pick(
                      title: l.t('Which kind of entry?'),
                      options: categories,
                      allLabel: l.t('Everything'),
                      current: _category,
                      onPicked: (v) => setState(() => _category = v),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Flexible(
                  child: PickPill(
                    icon: _byDate ? Icons.schedule : Icons.format_list_bulleted,
                    label: _byDate
                        ? l.t('Newest first')
                        : l.t('Gathered by name'),
                    chosen: _byDate,
                    // Not a filter to be cleared: it is two ways of reading
                    // the same entries, and one of them is always on.
                    onClear: () => setState(() => _byDate = false),
                    onTap: () => setState(() => _byDate = !_byDate),
                  ),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),

            // One customer's whole account, the moment a name is picked.
            if (_party != null) ...[
              _PartyCard(
                party: _party!,
                ledger: everything,
                securityHeld: store.securityHeldFrom(_party!),
              ),
              const SizedBox(height: 12),
            ],

            // The ten-day runs the farm settles in, and whose milk a
            // figure is counting.
            //
            // Both of these only exist where the other farm does. On a
            // farm that shares nothing with anybody every figure on this
            // page is already the only reading there is, and a row of
            // chips offering to narrow it to the farm's own would be two
            // taps to arrive back where the reader started.
            if (session.features.partnerFarm && _party != null) ...[
              // Which ten days. Offered from the runs the rows actually
              // have, newest first — a run nothing happened in is not a
              // run worth a chip, and a fixed list of them would offer
              // months the books have never reached.
              Builder(
                builder: (context) {
                  final runs = _runsIn(_rows(everything, store));
                  if (runs.length < 2) return const SizedBox.shrink();
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 7),
                          child: PillChip(
                            label: l.t('All of it'),
                            tone: T.n600,
                            selected: _run == null,
                            onTap: () => setState(() => _run = null),
                          ),
                        ),
                        for (final id in runs)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 7),
                            child: PillChip(
                              label: runLabel(id, short: true),
                              tone: T.n700,
                              selected: _run == id,
                              onTap: () => setState(() => _run = id),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              // Whose milk. Three readings of one round, named, so the
              // one somebody leaves with is the one he picked.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final w in _Whose.values)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 7),
                        child: PillChip(
                          label: w == _Whose.his
                              ? l.t2(
                                  '%s only',
                                  session.settings.partnerFarmName,
                                )
                              : l.t(w.label),
                          tone: switch (w) {
                            _Whose.both => T.n700,
                            _Whose.ours => T.moneyIn,
                            _Whose.his => T.accent600,
                          },
                          selected: w == _whose,
                          onTap: () => setState(() => _whose = w),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // All three figures at once, whichever chip is pressed.
              //
              // The chips answer "show me his"; this answers "and how
              // does that sit against ours" without a second press. Four
              // partners read this page, and a figure that can only be
              // compared by tapping is a figure two of them will compare
              // from memory.
              _ThreeWays(
                rows: ledgerOrder(_narrowButWhose(_rows(everything, store))),
                chosen: _whose,
                otherName: session.settings.partnerFarmName,
                onPick: (w) => setState(() => _whose = w),
              ),
              const SizedBox(height: 12),
            ],

            // The same two doors as on Home, in the same two colours —
            // and not there at all for somebody who only looks.
            IfCanWrite(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _EntryButton(
                          flow: MoneyFlow.incoming,
                          label: l.t('Money in'),
                          store: store,
                        ),
                      ),
                      const SizedBox(width: T.gap),
                      Expanded(
                        child: _EntryButton(
                          flow: MoneyFlow.outgoing,
                          label: l.t('Money out'),
                          store: store,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),

            if (loading && everything.isEmpty)
              EmptyNote(l.t('Loading…'))
            else if (rows.isEmpty)
              EmptyNote(l.t('Nothing booked here yet. Tap Add to start.'))
            else ...[
              // What is still outstanding, and the button that settles it,
              // before any of the history.
              //
              // The other way round is how it was, and it does not survive
              // contact with a farm: six months in, the thing you came here
              // to do is a thousand rows below the thing you already know.
              // What is settled is a record — it is read occasionally and
              // acted on never — so it goes underneath, however long it gets.
              // Newest first, in one run, with the period lines still
              // drawn where the months change. Nothing is hidden and
              // nothing is grouped — which is the whole point of it.
              if (_byDate) ...[
                SectionTitle(l.t('Newest first')),
                const SizedBox(height: 6),
                ..._withDividers(
                  [...rows]..sort((a, b) => b.date.compareTo(a.date)),
                  periods,
                  l,
                  isMaster,
                  _reach(rows),
                ),
                const SizedBox(height: 4),
                _TotalStrip(said: _comesTo(rows), tone: _filter.tone),
              ] else ...[
                if (open.isNotEmpty) ...[
                  Samjhao(
                    term: 'Still open',
                    child: SectionTitle(
                      _owedTab ? l.t(_filter.heading) : l.t('Still open'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._byName(
                    open,
                    periods,
                    l,
                    isMaster,
                    _reach(rows),
                    owing: true,
                  ),
                  const SizedBox(height: 4),
                  _TotalStrip(
                    said: _comesTo(open, owing: true),
                    tone: _filter.tone,
                  ),
                  if (_canTick) ...[
                    const SizedBox(height: 12),
                    _SettleBar(
                      owing: _owing(rows),
                      reach: _reach(rows),
                      taking: _taken(rows),
                      incoming: open.first.type.isIncoming,
                      field: _taking,
                      busy: _settling,
                      onSettle: () => _settleMany(rows),
                      onAmountChanged: () => setState(() {}),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],

                if (done.isNotEmpty) ...[
                  Samjhao(
                    term: 'Done with',
                    child: SectionTitle(
                      open.isEmpty ? l.t('Everything here') : l.t('Done with'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._byName(
                    done,
                    periods,
                    l,
                    isMaster,
                    const {},
                    owing: false,
                  ),
                  const SizedBox(height: 4),
                  _TotalStrip(said: _comesTo(done), tone: T.n600),
                ],
              ],
            ],

            const SizedBox(height: 16),
            Text(
              l.t(
                'All farm money in one place: milk & product sales, '
                'cattle, feed, bills, rent, food, salaries. Anything sold '
                'or bought on credit stays unpaid until you mark it paid.',
              ),
              style: T.meta,
            ),
          ],
        );
      },
    );

    return widget.inShell
        ? ledger
        : FarmScaffold(title: l.t('Accounts'), showBack: true, body: ledger);
  }

  /// The tab's rows, narrowed to one name, one kind, or both.
  /// Narrowed to one name, and a name is two things on an entry.
  ///
  /// Who the trade was with, and who of the farm's own people handled the
  /// money. Picking Ghulam Ali used to match only the first, so his name
  /// found almost nothing — every milk sale he took at the gate has Urooj
  /// Dairy Shop against it and him only as the handler. Twenty entries
  /// through his hands and the page said none.
  /// The ten-day runs the rows actually fall in, newest first.
  ///
  /// Taken from the rows rather than from a calendar: a run nothing
  /// happened in is not worth a chip, and a fixed list would offer months
  /// the books have never reached.
  /// Letting go of a name lets go of what was narrowed under it.
  void _clearParty() {
    _party = null;
    _run = null;
    _whose = _Whose.both;
  }

  List<String> _runsIn(List<Txn> rows) {
    final ids = <String>{};
    for (final t in _narrowButRun(rows)) {
      ids.add(runIdOf(t.date));
    }
    final out = ids.toList()..sort((a, b) => b.compareTo(a));
    return out.length > 14 ? out.sublist(0, 14) : out;
  }

  /// Narrowed by everything except which ten days — which is what the run
  /// chips have to be built from, or picking one run would leave only that
  /// run on offer and there would be no way back to the others.
  List<Txn> _narrowButRun(List<Txn> rows) => rows
      .where(
        (t) =>
            _party == null ||
            partyKey(t.party) == partyKey(_party!) ||
            partyKey(t.handledBy) == partyKey(_party!),
      )
      .where((t) => _category == null || t.category == _category)
      .toList();

  /// Narrowed by everything except whose milk — which is what the three
  /// figures are worked out from, so that all three are on the same rows
  /// and the two small ones really do add up to the big one.
  List<Txn> _narrowButWhose(List<Txn> rows) => _narrowButRun(rows)
      .where((t) => _party == null || _run == null || runIdOf(t.date) == _run)
      .toList();

  List<Txn> _narrow(List<Txn> rows) => rows
      .where(
        (t) =>
            _party == null ||
            partyKey(t.party) == partyKey(_party!) ||
            partyKey(t.handledBy) == partyKey(_party!),
      )
      .where((t) => _category == null || t.category == _category)
      .where((t) => _party == null || _run == null || runIdOf(t.date) == _run)
      // A row with nothing on the chosen side is not a small row on it;
      // it is not on it at all, and leaving it in the list under a total
      // it adds nothing to is how a list stops matching its own figure.
      .where(
        (t) => switch (_party == null ? _Whose.both : _whose) {
          _Whose.both => true,
          _Whose.ours => t.ourAmount > 0,
          _Whose.his => t.otherAmount > 0,
        },
      )
      .toList();

  /// The names on the books, and after them anybody who has only ever
  /// handled the farm's money.
  ///
  /// The traded-with names keep their order — commonest first, which is
  /// what the farm reaches for — and the handlers follow alphabetically.
  /// Folded the way every name here is folded, so "Munawar Ali" and
  /// "Munawar ali" are one line and not two.
  static List<String> _withHandlers(List<PartySummary> book, List<Txn> rows) {
    final out = [for (final p in book) p.name];
    final seen = {for (final p in book) partyKey(p.name)};
    final extra = <String, String>{};
    for (final t in rows) {
      final said = t.handledBy.trim();
      if (said.isEmpty) continue;
      final k = partyKey(said);
      if (seen.contains(k)) continue;
      extra.putIfAbsent(k, () => said);
    }
    return out..addAll(extra.values.toList()..sort());
  }

  /// Every distinct value in the ledger, alphabetically, blanks left out — an
  /// entry with no name against it offers nothing to pick.
  static List<String> _distinct(List<Txn> rows, String Function(Txn) of) {
    final seen = <String>{};
    for (final t in rows) {
      final v = of(t).trim();
      if (v.isNotEmpty) seen.add(v);
    }
    return seen.toList()..sort();
  }

  Future<void> _pick({
    required String title,
    required List<String> options,
    required String allLabel,
    required String? current,
    required ValueChanged<String?> onPicked,
  }) async {
    final picked = await pickOne(
      context,
      title: title,
      options: options,
      allLabel: allLabel,
      current: current,
    );
    // A null is a cancel. A Picked carrying null is "all of them".
    if (picked != null) onPicked(picked.value);
  }

  /// The rows, with a line drawn wherever the period changes.
  ///
  /// Grouped by the period each entry was booked into rather than by its date,
  /// because those two part company on purpose: an entry made the evening a
  /// period was sealed carries that evening's date and belongs to the period
  /// that opened, and the line has to fall where the books say it does.
  ///
  /// With [inChunks] the rows of each period are read ten days at a time —
  /// see [_inStretches]. With [bare] no period line is drawn at all, which
  /// is how [_inStretches] asks for a stretch's rows and nothing else.
  List<Widget> _withDividers(
    List<Txn> rows,
    List<FarmMonth> periods,
    L l,
    bool isMaster,
    Map<String, num> reach, {
    bool inChunks = false,
    bool owing = false,
    bool bare = false,
    String shelf = '',
  }) {
    if (inChunks) {
      return _inStretches(
        rows,
        periods,
        l,
        isMaster,
        reach,
        owing: owing,
        shelf: shelf,
      );
    }

    final out = <Widget>[];
    String? current;

    // Each period gets its line once, where its entries first appear going
    // down the page. Drawn on every change instead, a single back-dated
    // entry sitting among an earlier month's days would draw October's
    // line a second time, halfway down September — which says the farm
    // closed October twice.
    final drawn = <String>{};

    final behind = daysBehindTakes(context.read<FarmStore>().ledger);

    for (final txn in rows) {
      if (!bare && txn.monthId != current && drawn.add(txn.monthId)) {
        final period = periods.where((p) => p.id == txn.monthId).firstOrNull;
        out.add(_divider(period, txn.monthId, l));
      }
      current = txn.monthId;

      // A handful of money opens the days it paid for, here under it,
      // rather than in a sheet over the top of the page. The farm asked
      // for it that way and it is right: these are ledger rows and they
      // belong in the ledger, where the eye is already reading down.
      final days = txn.isPartOfATake ? behind[txn.takeId!] : null;
      final open = txn.isPartOfATake && _openTakes.contains(txn.takeId);

      out.add(
        _LedgerRow(
          txn: txn,
          days: days,
          open: open,
          onOpen: days == null || days.isEmpty
              ? null
              : () => setState(() {
                  if (!_openTakes.remove(txn.takeId)) {
                    _openTakes.add(txn.takeId!);
                  }
                }),
          isMaster: isMaster,
          busy: _busyId == txn.id,
          onMarkPaid: () => _markPaid(txn),
          onUnsettle: () => _around(txn, () => unsettleEntry(context, txn)),
          onDelete: () => _delete(txn),
          onEdit: () => _edit(txn),
          onGiveUp: () => _giveUp(txn),
          onSplit: () => showSplitSheet(context, txn),
          paidBy: context.read<FarmStore>().paidForEntry(txn.id),
          handedOn: context.read<FarmStore>().handoverFor(txn.id),
          // A settled period's figures are what four people were paid out
          // of, so nothing in one can be corrected.
          canEdit:
              periods.where((p) => p.id == txn.monthId).firstOrNull?.isOpen ??
              true,
          // Marked by the money, not by a finger.
          showMark: _canTick && txn.outstanding > 0,
          reached: reach[txn.id] ?? 0,
        ),
      );

      if (open && days != null) {
        // The payment as one thing, correctable as one thing. Changing it
        // lays it across the days again from scratch — see
        // [TxnRepo.editTake] — because twenty-four figures that have to
        // come to a new total between them is not a correction anybody
        // can make by hand.
        if (isMaster) {
          out.add(
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 22, bottom: 9),
              child: GhostButton(
                label: l.t('Change this payment'),
                icon: Icons.edit_outlined,
                compact: true,
                onPressed: () => editTake(context, txn),
              ),
            ),
          );
        }
        for (final day in days) {
          out.add(
            _LedgerRow(
              txn: day,
              inset: true,
              isMaster: isMaster,
              busy: _busyId == day.id,
              onMarkPaid: () => _markPaid(day),
              onUnsettle: () => _around(day, () => unsettleEntry(context, day)),
              onDelete: () => _delete(day),
              onEdit: () => _edit(day),
              onGiveUp: () => _giveUp(day),
              onSplit: () => showSplitSheet(context, day),
              paidBy: context.read<FarmStore>().paidForEntry(day.id),
              handedOn: context.read<FarmStore>().handoverFor(day.id),
              canEdit:
                  periods
                      .where((p) => p.id == day.monthId)
                      .firstOrNull
                      ?.isOpen ??
                  true,
              showMark: false,
              reached: 0,
            ),
          );
        }
      }
    }
    return out;
  }

  /// The rows of one section, a line per name.
  ///
  /// The farm read its ledger as one long column in date order and could
  /// not answer the question it opens the page to ask: how much does Babar
  /// owe. Twenty-one of his entries, in three places down the page, and
  /// nothing anywhere adding them up — "account wise like babar, urooj aur
  /// wande wala", said twice.
  ///
  /// So each name is one line carrying its own total, and the days are
  /// under it. Newest first, both ways: the names by the last thing that
  /// happened with them, and the days inside by their own date.
  ///
  /// A line per name and not per kind, which is the choice the farm made
  /// looking at both: the electricity and a month's salary each keep their
  /// own line rather than going into a bag marked other, because a name is
  /// a name.
  ///
  /// The period dividers are not drawn here. They mark where one period's
  /// entries end going down a list in date order, and a name is not in
  /// date order — it spans whatever periods it traded in. Each entry still
  /// carries its own date, and the page says which period is open.
  List<Widget> _byName(
    List<Txn> rows,
    List<FarmMonth> periods,
    L l,
    bool isMaster,
    Map<String, num> reach, {
    required bool owing,
  }) {
    final held = <String, List<Txn>>{};
    final names = <String, String>{};
    for (final txn in rows) {
      final said = txn.party.trim().isEmpty ? txn.category : txn.party.trim();
      final key = partyKey(said);
      held.putIfAbsent(key, () => []).add(txn);
      names[key] = said;
    }

    for (final list in held.values) {
      list.sort((a, b) => b.date.compareTo(a.date));
    }

    final keys = held.keys.toList()
      ..sort((a, b) => held[b]!.first.date.compareTo(held[a]!.first.date));

    final out = <Widget>[];
    for (final key in keys) {
      final mine = held[key]!;

      // A name stands in both sections at once — Babar is owed 67,600 and
      // settled 43,000 — and the two lines are not the same line. Keyed on
      // the name alone, opening one opened the other, and the days under a
      // paid total came out mixed with the days still owing.
      final shelf = '${owing ? 'open' : 'done'}|$key';
      final open = _openNames.contains(shelf);

      // What this name comes to, by the same count as the heading and the
      // strip at the foot. Still owed is what is left on it; done with is
      // what moved, which way counting for something — and a handful of
      // money moves all of itself, not the slice standing for it here.
      final said = _comesTo(mine, owing: owing, signed: true);

      out.add(
        _NameRow(
          name: names[key]!,
          note: _counted(l, said),
          total: said.total,
          owing: owing,
          open: open,
          onTap: () => setState(() {
            if (!_openNames.remove(shelf)) _openNames.add(shelf);
          }),
        ),
      );

      if (open) {
        // Ten days at a time, once this name's entries fall in more than
        // one stretch — which is to say once there is more than one figure
        // to show. One day's trade is still just that day, and a head over
        // a single row says nothing the row does not.
        out.addAll(
          _withDividers(
            mine,
            periods,
            l,
            isMaster,
            reach,
            inChunks: tenDayStretches(mine).length > 1,
            owing: owing,
            shelf: shelf,
          ),
        );
      }
    }
    return out;
  }

  /// The same rows, read ten days at a time.
  ///
  /// The farm sells milk to Amir Dairy every morning, so opening that name
  /// gives thirty days in a column and no figure anybody settles on. What
  /// the two of them actually settle is the ten days: the 1st to the 10th,
  /// the 11th to the 20th, and the 21st to the end of the month. So each of
  /// those gets a head carrying its own total, worked out by the page's one
  /// counting function — which is why the three heads add up to the name's
  /// own line and can never say anything else.
  ///
  /// The period lines stay where they were, above the stretches they hold.
  /// A name that traded in two months shows each month's stretches under
  /// that month's line.
  ///
  /// The stretches come up shut. Opening Amir Dairy and getting thirty days
  /// in a column is the thing this was built to stop — so what you get is
  /// three lines with three figures, and the ten days are under whichever
  /// one you press.
  List<Widget> _inStretches(
    List<Txn> rows,
    List<FarmMonth> periods,
    L l,
    bool isMaster,
    Map<String, num> reach, {
    required bool owing,
    required String shelf,
  }) {
    final out = <Widget>[];
    final drawn = <String>{};

    // Walked in runs of one period rather than row by row, because a head
    // is drawn over a run of days and not under a single entry.
    var i = 0;
    while (i < rows.length) {
      final id = rows[i].monthId;
      var j = i;
      while (j < rows.length && rows[j].monthId == id) {
        j++;
      }
      final run = rows.sublist(i, j);
      i = j;

      if (drawn.add(id)) {
        out.add(_divider(periods.where((p) => p.id == id).firstOrNull, id, l));
      }

      for (final stretch in tenDayStretches(run)) {
        final said = _comesTo(stretch.rows, owing: owing, signed: true);
        // Keyed on the name's own shelf as well as the days, so opening
        // Amir Dairy's first ten days does not open everybody's.
        final key = '$shelf|$id|${stretch.from.millisecondsSinceEpoch}';
        final open = _openStretches.contains(key);

        out.add(
          _StretchHead(
            label: daySpan(stretch.from, stretch.to),
            note: _counted(l, said),
            total: said.total,
            owing: owing,
            open: open,
            onTap: () => setState(() {
              if (!_openStretches.remove(key)) _openStretches.add(key);
            }),
          ),
        );

        if (open) {
          out.addAll(
            _withDividers(
              stretch.rows,
              periods,
              l,
              isMaster,
              reach,
              bare: true,
            ),
          );
        }
      }
    }
    return out;
  }

  Widget _divider(FarmMonth? period, String id, L l) {
    if (period == null) {
      // A period document the farm never wrote, from before periods were
      // recorded. Name it from the id and say nothing else about it.
      return PeriodDivider(
        label: monthName(id),
        state: l.t('earlier'),
        tone: T.n600,
      );
    }

    // The days it covered, written out. "September 2026" does not say whether
    // that was to the 30th or to the 14th.
    final dates = periodDates(period);

    if (period.isOpen) {
      return PeriodDivider(
        label: periodLabel(period),
        state: l.t('open now'),
        tone: T.moneyIn,
        note: dates.isEmpty ? null : l.t2('Started %s', dates),
      );
    }

    final shared = period.profitShared ?? 0;
    final money = shared > 0
        ? l.t2('%s shared between the co-founders', rs(shared))
        : l.t('Nothing was shared out of this one.');

    return PeriodDivider(
      label: periodLabel(period),
      state: period.isSealed
          ? l.t('sealed — waiting on the co-founders')
          : l.t('closed here'),
      tone: period.isSealed ? T.moneyDue : T.accent700,
      note: dates.isEmpty ? money : '$dates\n$money',
    );
  }

  /// What a list of rows comes to, and how many things are under it,
  /// counting one handful of money as the whole of itself.
  ///
  /// A payment that landed across a month reaches the page as one row —
  /// [rowsBehindATake] hides the other slices — and that row carries its
  /// own slice, not the payment. Adding the rows up gave Babar's 43,000 as
  /// 1,600: the heading read "Money received Rs 10,200" over two lines
  /// that came to 51,600, which is also what the Co-founders page said the
  /// farm account had taken in. A page cannot disagree with itself about
  /// money; that is the one thing it is for.
  ///
  /// Every figure on the page is worked out here — the heading, the strip
  /// at the foot, and each name's line — so the three can only ever say
  /// the same thing.
  ({num total, int entries, int payments}) _comesTo(
    List<Txn> rows, {
    bool owing = false,
    bool signed = false,
  }) {
    final ledger = context.read<FarmStore>().ledger;
    final whole = <String, num>{};
    for (final t in ledger) {
      if (t.isDeleted || !t.isPartOfATake) continue;
      whole[t.takeId!] = (whole[t.takeId!] ?? 0) + t.amount;
    }
    final reached = {
      for (final e in daysBehindTakes(ledger).entries) e.key: e.value.length,
    };

    var total = 0 as num;
    var entries = 0;
    var payments = 0;
    final counted = <String>{};

    for (final t in rows) {
      final take = t.isPartOfATake ? t.takeId! : null;
      if (take != null) {
        // One handful, once, however many of its slices are in the list.
        if (!counted.add(take)) continue;
        payments++;
        entries += reached[take] ?? 1;
      } else {
        entries++;
      }
      if (owing) {
        total += t.outstanding;
        continue;
      }
      final amount = take == null ? t.amount : whole[take] ?? t.amount;
      // A handful of money is not shared: it is rupees that arrived, and
      // whose milk they were owed for is a fact about the entries behind
      // it, not about the handful. So only a trade is cut in two here.
      final shown = switch (_party == null ? _Whose.both : _whose) {
        _Whose.both => amount,
        _Whose.ours => take == null ? t.ourAmount : amount,
        _Whose.his => take == null ? t.otherAmount : 0,
      };
      total += signed && !t.type.isIncoming ? -shown : shown;
    }
    return (total: total, entries: entries, payments: payments);
  }

  /// The one figure above the list, matching whatever the filter is showing.
  /// Whether this view's figure has had the other farm taken out of it,
  /// and so owes the reader a word about why it is short of the rows.
  ///
  /// Only the two views where it happens. The money views — received, paid
  /// out, cash in hand — count every rupee that moved and are short of
  /// nothing. Narrowed to one name or one kind the heading becomes the sum
  /// of what is on screen, so there is nothing to explain there either.
  bool _otherFarmShows(Books books) {
    if (_party != null || _category != null) return false;
    if (_filter == AccountsFilter.sales) return books.otherFarmMilk > 0;
    // What is still to collect and still to pay is shared the same way
    // the sale and the bill behind it were. The farm will collect the
    // whole of one and pay the whole of the other, and part of each
    // belongs to the other farm all the way through.
    if (_filter == AccountsFilter.receivable) {
      return books.receivableOther > 0;
    }
    if (_filter == AccountsFilter.payable) return books.payableOther > 0;
    final costs =
        _filter == AccountsFilter.expenses || _filter == AccountsFilter.running;
    return costs && books.otherFarmSpent > 0;
  }

  num _total(Books books, List<Txn> rows) {
    // Narrowed to one name or one kind, the farm's own balances answer
    // nothing — what is on screen does. Only the unnarrowed view shows the
    // balance the rest of the app shows.
    if (_party != null || _category != null) {
      return _comesTo(rows).total;
    }
    return switch (_filter) {
      // Balances, which belong to the farm rather than to a period.
      AccountsFilter.all => books.cash,
      AccountsFilter.receivable => books.receivable,
      AccountsFilter.payable => books.payable,
      // Totals of what is actually on screen.
      _ => _comesTo(rows).total,
    };
  }

  List<Txn> _rows(List<Txn> monthTxns, FarmStore store) => switch (_filter) {
    // Money moving between two of them reaches the books as two rows,
    // because one pair of hands goes down by it and another goes up and no
    // single row can say both. The farm reads a ledger though, and two rows
    // for one act read as two trades — "double entry, meri samajh se bahar",
    // 8,600 handed to the farm account once and shown twice, as money in and
    // money out of a farm whose total had not moved by a rupee. Both rows
    // stay on the books and every balance is still worked out from both;
    // this page draws the pair once.
    AccountsFilter.all => () {
      final twins = twinnedHandovers(monthTxns);
      // And one handful of money is drawn once, not once per day it
      // reached. See [rowsBehindATake].
      final behind = rowsBehindATake(monthTxns);
      // And the days that handful paid for, which are the same money
      // again. They open under it — see [daysBehindTakes].
      final days = {
        for (final list in daysBehindTakes(monthTxns).values)
          for (final d in list) d.id,
      };
      return monthTxns
          .where(
            (t) =>
                !twins.contains(t.id) &&
                !behind.contains(t.id) &&
                !days.contains(t.id),
          )
          .toList();
    }(),
    // Loose receipts are in here for the same reason loose payments are in
    // the list below: money came in and nothing else on the books says so.
    AccountsFilter.sales =>
      monthTxns
          .where((t) => t.type == TxnType.sale || t.isLooseReceipt)
          .toList(),
    // Loose payments are in here too: money that went out with no cost
    // booked against it anywhere else is a cost, and hiding it from this
    // list is how the farm lost track of a rent payment.
    AccountsFilter.expenses =>
      monthTxns
          .where(
            (t) =>
                t.type == TxnType.purchase ||
                t.type == TxnType.expense ||
                t.isLoosePayment,
          )
          .toList(),
    // One row per rupee. See [AccountsFilter.received].
    //
    // Minus what only changed hands. The farm did not receive the 8,600
    // Ghulam Ali paid into its own account — it already had it, in his
    // pocket. Both halves go, so the two lists still differ by exactly the
    // cash the farm holds.
    AccountsFilter.received => () {
      final behind = rowsBehindATake(monthTxns);
      return monthTxns
          .where(
            (t) => movedCashIn(t) && !t.isHandover && !behind.contains(t.id),
          )
          .toList();
    }(),
    AccountsFilter.paidOut => () {
      final behind = rowsBehindATake(monthTxns);
      return monthTxns
          .where(
            (t) => movedCashOut(t) && !t.isHandover && !behind.contains(t.id),
          )
          .toList();
    }(),
    AccountsFilter.receivable => store.receivablesDue,
    AccountsFilter.payable => store.payablesDue,

    // What running the place ate: everything that went out except the
    // things the farm still has.
    AccountsFilter.running =>
      monthTxns
          .where(
            (t) =>
                !t.type.isIncoming &&
                !t.isCapitalAsset &&
                !t.isHandover &&
                !t.movedNoCash,
          )
          .toList(),

    // And the things it still has: cattle, equipment, whatever was bought
    // and kept.
    AccountsFilter.assets => monthTxns.where((t) => t.isCapitalAsset).toList(),
  };

  // ---- settling a stack of credit entries together ----

  /// Ticking is only offered once a name is picked.
  ///
  /// One customer's money cannot be spread across another customer's entries,
  /// and a list of everybody at once would invite exactly that. Pick Kashif
  /// and the tick boxes appear on what Kashif still owes.
  /// Ticking a stack of entries settles money, which a silent investor
  /// never does. He reads the same page with the bar taken off it.
  bool get _canTick => _party != null && context.read<Session>().canWrite;

  /// The two tabs that are about what is still owed rather than what was
  /// booked.
  /// Which names are open, showing their entries.
  ///
  /// Shut to begin with. The page is a list of who the farm is square with
  /// and who it is not; the days under a name are the working, and the
  /// working is what you go and look at.
  final _openNames = <String>{};

  /// Which ten-day stretches are open, showing their days.
  ///
  /// Shut to begin with, like the names above them. A name opens into three
  /// figures; a stretch opens into the days behind one of them.
  final _openStretches = <String>{};

  /// Newest first, in one list, instead of gathered under names.
  ///
  /// Two ways of reading the same entries, and each is useless for the
  /// other's question. By name settles up with a man; by date says what
  /// happened on Tuesday. The page only ever did the first.
  bool _byDate = false;

  /// Which handfuls are open, showing the days they paid for.
  ///
  /// Shut to begin with: the point of drawing the handful once is that the
  /// list is not twenty-five lines about one payment.
  final _openTakes = <String>{};

  bool get _owedTab =>
      _filter == AccountsFilter.receivable || _filter == AccountsFilter.payable;

  /// Everything still owing in the current view, oldest first — which is the
  /// order the money will land in, so it is the order to show them in.
  List<Txn> _owing(List<Txn> rows) =>
      rows.where((t) => t.outstanding > 0).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  /// What is being handed over. An empty box means all of it, which is what
  /// usually happens; a figure larger than what is owed is a slip of the
  /// thumb, not an overpayment for the farm to hold.
  num _taken(List<Txn> rows) {
    final owed = _owing(rows).fold<num>(0, (a, t) => a + t.outstanding);
    final typed = num.tryParse(_taking.text.trim());
    return typed == null ? owed : typed.clamp(0, owed);
  }

  /// How far that money gets into each entry, by entry id.
  ///
  /// The app's own allocation, so what is ticked on screen is exactly what
  /// will be written when the button is pressed — not a second guess at it.
  Map<String, num> _reach(List<Txn> rows) => {
    for (final landing in allocate(_owing(rows), _taken(rows)))
      landing.entry.id: landing.take,
  };

  /// Take the money in, against everything it reaches.
  Future<void> _settleMany(List<Txn> rows) async {
    final owing = _owing(rows);
    final taking = _taken(rows);
    if (owing.isEmpty || taking <= 0) return;
    final l = L.read(context);

    // One direction at a time, so "who took the money" is asked of the right
    // people. In practice a name's outstanding is all one way; this only
    // bites where somebody both buys from the farm and sells to it.
    final incoming = owing.where((t) => t.type.isIncoming).toList();
    final outgoing = owing.where((t) => !t.type.isIncoming).toList();
    if (incoming.isNotEmpty && outgoing.isNotEmpty) {
      toast(
        context,
        l.t('Money coming in and money going out have to be settled apart.'),
      );
      return;
    }

    final owed = owing.fold<num>(0, (a, t) => a + t.outstanding);
    final settled = await askSettlement(
      context,
      incoming: owing.first.type.isIncoming,
      party: owing.first.party,
      amount: taking,
    );
    if (settled == null || !mounted) return;

    setState(() => _settling = true);
    try {
      final finished = await TxnRepo.settle(
        context.read<Session>().actor,
        owing,
        amount: taking,
        payVia: settled.payVia ?? PayVia.cash,
        handledBy: settled.handledBy,
      );
      if (!mounted) return;
      final over = owed - taking;
      toast(
        context,
        over > 0
            ? l.t3('%s settled, %s still owed', finished, rs(over))
            : l.t3('%s settled · %s', finished, rs(taking)),
      );
    } catch (e) {
      if (mounted) toast(context, l.t2('Could not take it in. %s', e));
    } finally {
      if (mounted) {
        setState(() {
          _settling = false;
          _taking.clear();
        });
      }
    }
  }

  // The four things a person can do to an entry are written once, in
  // widgets/entry_actions.dart, so an entry opened from a total on another
  // screen behaves exactly as it does when opened from its own row here.
  // All this screen adds is the row greying out while the write is away.

  Future<void> _around(Txn txn, Future<void> Function() act) async {
    setState(() => _busyId = txn.id);
    try {
      await act();
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _markPaid(Txn txn) =>
      _around(txn, () => markEntryPaid(context, txn));

  Future<void> _edit(Txn txn) => editEntry(context, txn);

  Future<void> _giveUp(Txn txn) =>
      _around(txn, () => giveUpOnEntry(context, txn));

  Future<void> _delete(Txn txn) =>
      _around(txn, () => deleteEntry(context, txn));
}

/// The row of filters. Each chip wears its own colour when chosen, and the
/// figure above the list wears it too.
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.filter, required this.onPick});

  final AccountsFilter filter;
  final ValueChanged<AccountsFilter> onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final f in AccountsFilter.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: PillChip(
                label: l.t(f.label),
                tone: f.tone,
                selected: f == filter,
                onTap: () => onPick(f),
              ),
            ),
        ],
      ),
    );
  }
}

/// One figure in, and everything else follows.
///
/// The old version of this asked for the entries first and the amount second,
/// which is the wrong way round: the farm knows what is in its hand before it
/// knows which days that covers. So the amount is the only thing to fill in,
/// and the rows above tick themselves as it is typed — the same allocation
/// that will be written when the button is pressed, shown before it is.
///
/// Leave it empty for all of it, which is what usually happens.
class _SettleBar extends StatelessWidget {
  const _SettleBar({
    required this.owing,
    required this.reach,
    required this.taking,
    required this.incoming,
    required this.field,
    required this.busy,
    required this.onSettle,
    required this.onAmountChanged,
  });

  final List<Txn> owing;

  /// How far the money gets into each entry, by id.
  final Map<String, num> reach;

  /// What is actually being handed over.
  final num taking;

  /// Money coming in, or money going out. The same splitting either way — a
  /// supplier paid half his bill is the mirror of a customer who paid half of
  /// his — but the words have to follow the direction or half of them are a
  /// lie.
  final bool incoming;

  final TextEditingController field;
  final bool busy;
  final VoidCallback onSettle;
  final VoidCallback onAmountChanged;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final owed = owing.fold<num>(0, (a, t) => a + t.outstanding);
    final left = owed - taking;

    // Only where litres mean something. Rent and vet bills have no litres,
    // and a "0 L" under them would be a figure pretending to be information.
    final litres = owing
        .where((t) => t.unit == 'L' && t.qty != null && (reach[t.id] ?? 0) > 0)
        .fold<num>(0, (a, t) => a + t.qty!);

    final covered = reach.values.where((v) => v > 0).length;
    final whole = owing
        .where((t) => (reach[t.id] ?? 0) >= t.outstanding)
        .length;

    return RegCard(
      stripe: incoming ? T.moneyIn : T.moneyOut,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 13, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Field(
            label: incoming
                ? l.t('How much is being handed over')
                : l.t('How much is being paid'),
            controller: field,
            hint: l.t2('Leave it empty for all of it — %s', rs(owed)),
            keyboardType: TextInputType.number,
            onChanged: (_) => onAmountChanged(),
          ),
          const SizedBox(height: 9),

          // The figure said out loud, which is how it is checked against the
          // notes in somebody's hand.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: T.n100,
              borderRadius: BorderRadius.circular(T.radiusXs),
            ),
            child: Text(
              rsInWords(taking),
              style: T.bodyMid.copyWith(fontSize: 12.5, color: T.n700),
            ),
          ),
          const SizedBox(height: 11),

          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _Figure(
                value: whole == covered ? '$whole' : '$whole + ½',
                label: l.t('entries'),
                tone: T.accent700,
              ),
              if (litres > 0)
                _Figure(
                  value: '${qty(litres)} L',
                  label: l.t('milk'),
                  tone: T.accent700,
                ),
              // "owed" on its own was read as a word about ownership rather
              // than about a balance. It is the same figure the card at the
              // top of the page calls a balance, so it says balance too.
              _Figure(
                value: rs(owed),
                label: incoming ? l.t('balance owed') : l.t('balance to pay'),
                tone: incoming ? T.moneyIn : T.moneyOut,
              ),
            ],
          ),

          if (left > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: T.moneyDueWash,
                borderRadius: BorderRadius.circular(T.radiusXs),
                border: Border.all(color: T.moneyDue.withValues(alpha: 0.5)),
              ),
              child: Text(
                l.t2(
                  incoming
                      ? '%s will still be owed. The oldest entries are '
                            'settled first; whatever is left over stops part '
                            'way through one, and that is the one the next '
                            'payment fills.'
                      : '%s will still be owing to them. The oldest bills are '
                            'paid first; whatever is left over stops part way '
                            'through one, and that is the one the next payment '
                            'finishes.',
                  rs(left),
                ),
                style: T.meta.copyWith(color: T.moneyDue),
              ),
            ),
          ],
          const SizedBox(height: 12),
          PrimaryButton(
            label: busy
                ? (incoming ? l.t('Taking it in…') : l.t('Paying…'))
                : (incoming
                      ? l.t2('Take in %s', rs(taking))
                      : l.t2('Pay %s', rs(taking))),
            onPressed: busy || taking <= 0 ? null : onSettle,
          ),
        ],
      ),
    );
  }
}

/// A tick, a half-filled circle, or an empty box.
///
/// Three states and three shapes, because the one in the middle is the one
/// that matters and it has no word short enough to fit on a row. Half filled
/// reads as half done from across a yard.
class _Mark extends StatelessWidget {
  const _Mark({required this.done, required this.part, required this.tone});

  final bool done;
  final bool part;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    width: 21,
    height: 21,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: done ? tone : T.surface,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: done || part ? tone : T.n300, width: 2),
    ),
    child: done
        ? Icon(Icons.check, size: 13, color: T.inkOn(tone))
        : part
        ? Icon(Icons.contrast, size: 13, color: tone)
        : null,
  );
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label, required this.tone});

  final String value;
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(value, style: T.num22.copyWith(color: tone)),
      Text(label, style: T.meta),
    ],
  );
}

/// The figure this tab is about, and where the account actually stands.
///
/// Two numbers, because they answer two questions and neither answers the
/// other. "To receive · Rs 3,26,000" is what this tab is showing; the balance
/// is where the person stands once both sides are counted — and on a supplier
/// it runs the other way and reads as what the farm owes them.
///
/// The advance sits under both and is taken off neither. It is a security
/// against a standing order, not a payment against any of this, and it goes
/// back whole when the contract ends. It appears only when there is one.
class _PartyHead extends StatelessWidget {
  const _PartyHead({
    required this.party,
    required this.heading,
    required this.shown,
    required this.count,
    required this.balance,
    required this.securityHeld,
    required this.tone,
  });

  final String party;
  final String heading;
  final String shown;
  final int count;
  final num balance;
  final num securityHeld;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final owesUs = balance >= 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: T.washOf(tone),
        borderRadius: T.round,
        boxShadow: T.shadowLift,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$party — $heading'.toUpperCase(),
                        style: T.kicker.copyWith(color: T.onHeroQuiet),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          shown,
                          style: T.num30.copyWith(color: T.onHero),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l.t2('%s entries', count),
                        style: T.meta.copyWith(color: T.onHeroQuiet),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l.t(owesUs ? 'Balance' : 'The farm owes').toUpperCase(),
                      style: T.kicker.copyWith(color: T.onHeroQuiet),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rs(balance.abs()),
                      style: T.num22.copyWith(color: T.onHero),
                    ),
                  ],
                ),
              ],
            ),
            if (securityHeld > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: T.onHero.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(T.radiusXs),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, size: 15, color: T.onHeroQuiet),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l.t('Security we are holding'),
                        style: T.meta.copyWith(color: T.onHeroQuiet),
                      ),
                    ),
                    Text(
                      rs(securityHeld),
                      style: T.bodyMid.copyWith(color: T.onHero),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One person's whole account with the farm, on one card.
///
/// The question a dairy gets asked at the door is never "what were the sales
/// this month" — it is "what does Kashif owe me". So picking a name answers
/// exactly that, out of the whole ledger rather than the open period: what the
/// farm sold him since the day he started, what he has handed over, and what
/// is left between them. An advance he left is shown apart from all of it,
/// because it settles nothing — it is his money, being kept.
class _PartyCard extends StatelessWidget {
  const _PartyCard({
    required this.party,
    required this.ledger,
    required this.securityHeld,
  });

  final String party;
  final List<Txn> ledger;

  /// What this person has left with the farm and not had back.
  final num securityHeld;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Every spelling of the name, because Ali and ali are one man and his
    // account has to add up to what he actually owes.
    final mine = ledger
        .where((t) => partyKey(t.party) == partyKey(party))
        .toList();

    num sum(bool Function(Txn) test) =>
        mine.where(test).fold<num>(0, (a, t) => a + t.amount);

    final sold = sum((t) => t.type == TxnType.sale);
    // What was bought off them, not what was handed over. The payment that
    // settles a bill is the same money as the bill, and counting both would
    // say the farm bought twice as much off them as it did.
    final bought = sum(
      (t) => t.type == TxnType.purchase || t.type == TxnType.expense,
    );
    // What is still owed, not what was booked — the one figure on this screen
    // somebody is going to be asked for by name, so it comes from the same
    // place the statement's balance does rather than being worked out again
    // here and drifting.
    final (owesUs: owesUs, weOwe: weOwe) = partyOwing(ledger, party);

    return RegCard(
      stripe: owesUs > 0 ? T.moneyGet : T.accent600,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  party,
                  style: T.cardTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Tag(l.t2('%s entries', mine.length)),
            ],
          ),
          const SizedBox(height: 10),
          if (sold > 0)
            _PartyLine(
              label: l.t('Sold to them, all time'),
              value: sold,
              tone: T.moneyIn,
            ),
          if (bought > 0)
            _PartyLine(
              label: l.t('Bought from them, all time'),
              value: bought,
              tone: T.moneyOut,
            ),
          if (owesUs > 0)
            _PartyLine(
              label: l.t('They still owe'),
              value: owesUs,
              tone: T.moneyGet,
              strong: true,
            ),
          if (weOwe > 0)
            _PartyLine(
              label: l.t('The farm still owes them'),
              value: weOwe,
              tone: T.moneyDue,
              strong: true,
            ),
          if (owesUs == 0 && weOwe == 0)
            Text(l.t('Nothing outstanding either way.'), style: T.meta),
          if (securityHeld > 0) ...[
            const Divider(height: 18),
            _PartyLine(
              label: l.t('Security the farm is holding'),
              value: securityHeld,
              tone: T.moneyDue,
              strong: true,
            ),
            Text(
              l.t(
                'It belongs to them, not the farm. It goes back when they '
                'stop.',
              ),
              style: T.meta,
            ),
          ],
        ],
      ),
    );
  }
}

class _PartyLine extends StatelessWidget {
  const _PartyLine({
    required this.label,
    required this.value,
    required this.tone,
    this.strong = false,
  });

  final String label;
  final num value;
  final Color tone;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(label, style: strong ? T.bodyMid : T.body)),
        Text(
          rs(value),
          style: (strong ? T.num22 : T.bodyMid).copyWith(color: tone),
        ),
      ],
    ),
  );
}

/// How many entries are on screen and what they come to.
///
/// At the foot of the list rather than only at the head of it, because that is
/// where you are when you have finished reading it — and because a total you
/// have to scroll back up for is a total you will add up yourself instead.
class _TotalStrip extends StatelessWidget {
  const _TotalStrip({required this.said, required this.tone});

  /// Worked out by the page's one counting function, so the foot of the
  /// list can never disagree with the lines above it or with the heading.
  final ({num total, int entries, int payments}) said;

  final Color tone;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(T.radiusSm),
        border: Border.all(color: tone.withValues(alpha: 0.28), width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _counted(l, said),
              style: T.bodyMid.copyWith(color: tone),
            ),
          ),
          Text(rs(said.total), style: T.num22.copyWith(color: tone)),
        ],
      ),
    );
  }
}

/// The head of one ten-day stretch, inside an opened name.
///
/// Inset and slimmer than a name's own card, so it reads as a part of what
/// is under that name rather than as another name. The figure on it is the
/// one the farm and its customer settle on — worked out by the same
/// counting function as the name's line above it, so the heads add up to
/// it.
class _StretchHead extends StatelessWidget {
  const _StretchHead({
    required this.label,
    required this.note,
    required this.total,
    required this.owing,
    required this.open,
    required this.onTap,
  });

  /// `1–10 Nov`, the days it covers.
  final String label;

  /// What is in it, counted.
  final String note;

  final num total;

  /// Still owed, as against done with — the same meaning it carries on the
  /// name's line, and the same colour.
  final bool owing;

  /// Open, showing the days behind the figure.
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = owing
        ? T.moneyDue
        : total < 0
        ? T.moneyOut
        : T.moneyIn;

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 10, top: 8, bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(T.radiusSm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: tone.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(T.radiusSm),
            border: Border.all(color: tone.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              // Turned down when the stretch is open — the one thing on the
              // line that says whether a press will show the days or hide
              // them.
              Icon(
                open ? Icons.keyboard_arrow_down : Icons.chevron_right,
                size: 16,
                color: tone,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: T.bodyMid.copyWith(
                        color: tone,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(note, style: T.meta),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                owing ? rs(total) : signedRs(total.abs(), incoming: total >= 0),
                style: T.num22.copyWith(fontSize: 18, color: tone),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.txn,
    required this.isMaster,
    required this.busy,
    this.days,
    this.open = false,
    this.onOpen,
    this.inset = false,
    required this.onMarkPaid,
    required this.onUnsettle,
    required this.onDelete,
    required this.onEdit,
    required this.onGiveUp,
    required this.onSplit,
    required this.paidBy,
    required this.handedOn,
    required this.canEdit,
    this.showMark = false,
    this.reached = 0,
  });

  final Txn txn;
  final bool isMaster;
  final bool busy;

  /// The days one handful of money paid for, where this row is that
  /// handful. Null on every other row.
  final List<Txn>? days;

  /// Whether those days are showing underneath.
  final bool open;

  /// Opens them, or shuts them again. Null where there are none.
  final VoidCallback? onOpen;

  /// One of the days, drawn stepped in under the handful it belongs to.
  final bool inset;

  final VoidCallback onMarkPaid;
  final VoidCallback onUnsettle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  /// Giving up on what is still owed — the master's, and only while
  /// something is still owed.
  final VoidCallback onGiveUp;

  /// Writing down which co-founders found the money for it.
  final VoidCallback onSplit;

  /// Whose money paid for it, read off the store by the screen above.
  final List<Contribution> paidBy;

  /// The handover this entry's money went out on, if it has gone.
  final CashTransfer? handedOn;

  /// False once this entry's period has been settled.
  final bool canEdit;

  /// Whether this row shows a mark at all — only while a name is picked and
  /// there is something left to settle on it.
  final bool showMark;

  /// How much of the money being handed over lands on this entry. Nothing,
  /// part of what it is worth, or the whole of it — three states, three marks.
  final num reached;

  bool get _done => reached >= txn.outstanding && reached > 0;
  bool get _part => reached > 0 && !_done;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final qtyLine = txn.qtyLine;
    // The day the money came, on an entry that was booked on credit. Null
    // when it was paid as it was written — there is nothing extra to say
    // then, the one date on the left is both.
    final settledLater = txn.paid && !txn.paidOnCreate ? txn.paidAt : null;
    // Every entry wears the colour of what it is and whether the money has
    // actually moved, down its own edge — so a page of them can be read down
    // the left margin without reading a word of it.
    // Part settled gets its own colour, because it is a third state and
    // reading it as either of the other two would be wrong: some of that
    // money has come and some of it has not.
    final tone = txn.partlyPaid
        ? T.moneyDue
        : T.money(incoming: txn.type.isIncoming, settled: txn.paid);

    // Money paid against an entry written earlier — the second of the two
    // rows the farm was reading as two sales. It is set in from the margin
    // and wears the farm's own blue rather than a money colour, so a page of
    // the ledger can be read down the left edge: the rows flush with the
    // margin are the trades, the ones stepped in are the money arriving
    // afterwards. The figure on it keeps its money colour, because that part
    // is real.
    final settling = txn.settlesAnotherEntry;

    // This row stands for one handful of money, spread over the entries it
    // reached. Only the first of them is drawn — see [rowsBehindATake] —
    // so it carries the whole figure and says how many days it covered.
    final take = txn.isPartOfATake
        ? theTake(context.watch<FarmStore>().ledger, txn.takeId!)
        : null;
    final handful = take != null && take.rows > 1;

    // Money that only changed hands. It wears the farm's own blue and
    // carries no sign, because nothing was earned and nothing was spent —
    // the farm had exactly as much before it as after.
    final moved = handoverSides(txn);

    final card = RegCard(
      stripe: moved != null
          ? T.accent600
          : settling
          ? T.accent600
          : tone,
      wash: settling ? T.accent100 : null,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 11, 10, 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Three states, three marks. A tick for an entry the money covers
          // in full; a half-filled circle for the one it stops part way
          // through, which is the single shape that says "some of this"
          // without a word; and an empty box for the rest, because nothing is
          // happening to them.
          if (showMark)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 10, top: 1),
              child: _Mark(
                done: _done,
                part: _part,
                tone: _done ? T.moneyIn : T.moneyDue,
              ),
            ),
          SizedBox(width: 46, child: Text(fmtDate(txn.date), style: T.meta)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (settling)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Icon(
                          Icons.subdirectory_arrow_right,
                          size: 14,
                          color: T.accent600,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            handful
                                ? l.t2(
                                    open
                                        ? 'One payment, across %s entries — tap to close'
                                        : 'One payment, across %s entries — tap to open',
                                    take.rows,
                                  )
                                : l.t('Money against an entry written earlier'),
                            style: T.meta.copyWith(color: T.accent600),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (moved != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      children: [
                        Icon(Icons.swap_horiz, size: 14, color: T.accent600),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            l.t('Money changing hands'),
                            style: T.meta.copyWith(color: T.accent600),
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  moved != null
                      ? '${moved.from}  →  ${moved.to}'
                      : txn.party.isEmpty
                      ? txn.category
                      : txn.party,
                  style: T.bodyMid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // Both sides of it on the one line, which is what the farm
                // asked for: out of this man, into that account. One act,
                // said once, with the two names it concerns.
                if (moved != null)
                  Text(
                    l.t3('Out of %s · into %s', moved.from, moved.to),
                    style: T.meta.copyWith(color: T.accent700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                Text(
                  moved != null
                      ? l.t(
                          'Nothing earned and nothing spent — the farm has '
                          'as much as it had',
                        )
                      : [
                          txn.type.label,
                          txn.category,
                          ?qtyLine,
                          ?txn.shift?.label,
                          if (txn.handOverLine.isNotEmpty) txn.handOverLine,
                        ].join(' · '),
                  style: T.meta,
                  maxLines: 2,
                ),
                // A row both farms are in, saying so on its own face.
                //
                // The figure on the right is the whole trade, because the
                // whole trade is what the buyer owes and what the farm
                // chases at the gate. Part of it was never the farm's, and
                // a row that carried one figure and no word about the
                // other was a row two partners could read two ways and
                // both be sure they were right.
                // Switched off, the second farm leaves the page whole:
                // its own screen, the boxes on both forms, the chips, and
                // this line too. A row still naming Samad on a page the
                // farm had turned him off on was the figure nobody could
                // account for.
                if (txn.otherAmount > 0 &&
                    context.watch<Session>().features.partnerFarm)
                  Text(
                    l.t4(
                      'ours %s · %s %s',
                      rs(txn.ourAmount),
                      context.watch<Session>().settings.partnerFarmName,
                      rs(txn.otherAmount),
                    ),
                    style: T.meta.copyWith(
                      color: T.accent700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                // An entry for a day gone by, written later. Said on the row
                // itself rather than only inside it, because the farm reads
                // this list down a day at a time and an entry that was not
                // there yesterday has to explain itself.
                if (txn.wasDatedBack)
                  Text(
                    l.t2('For this day · written %s', fmtDate(txn.createdAt)),
                    style: T.meta.copyWith(
                      color: T.moneyDue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                // When the money actually moved, on an entry that was
                // booked on credit and settled later. One entry, two dates:
                // the row is not written twice, it is the same row with the
                // day it was paid added to it.
                if (settledLater != null)
                  Text(
                    txn.type.isIncoming
                        ? l.t2('Received %s', fmtDate(settledLater))
                        : l.t2('Paid %s', fmtDate(settledLater)),
                    style: T.meta.copyWith(
                      color: T.money(
                        incoming: txn.type.isIncoming,
                        settled: true,
                      ),
                    ),
                  ),
                // Who typed it in, which is not always who handled the
                // money.
                if (txn.createdByName.isNotEmpty)
                  Text(
                    l.t2('Entered by %s', txn.createdByName),
                    style: T.meta.copyWith(color: T.n500),
                  ),
                if (txn.note.isNotEmpty)
                  Text(
                    txn.note,
                    style: T.meta.copyWith(color: T.n500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (txn.isCapitalAsset) ...[
                  const SizedBox(height: 6),
                  Tag(l.t('farm asset · not a cost'), tone: TagTone.accent),
                ],
                // Part of it has come and the rest has not. Both figures on
                // the row, so nobody has to work out the difference.
                if (txn.partlyPaid)
                  Text(
                    l.t3(
                      '%s in, %s still to come',
                      rs(txn.paidSoFar),
                      rs(txn.outstanding),
                    ),
                    style: T.meta.copyWith(
                      color: T.moneyDue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (!txn.paid) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Tag(
                        l.t(
                          txn.partlyPaid
                              ? 'part paid'
                              : txn.type.isIncoming
                              ? 'not received'
                              : 'not paid',
                        ),
                        tone: txn.partlyPaid || !txn.type.isIncoming
                            ? TagTone.warn
                            : TagTone.neutral,
                      ),
                      // While the money is doing the marking, this would be
                      // a second way of doing the same thing, half a second
                      // before the other one.
                      if (!showMark) ...[
                        const SizedBox(width: 8),
                        GhostButton(
                          label: l.t('Mark paid'),
                          compact: true,
                          onPressed: busy ? null : onMarkPaid,
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Deep when the money has moved, pale when it is still
              // owed — and unsigned when it only changed hands, because the
              // farm neither gained nor lost it.
              Text(
                // The whole handful, where this row stands for one. Every
                // rupee of it is on the books; this is the figure the farm
                // actually handed over, which no row carried before.
                moved != null
                    ? rs(txn.amount)
                    : signedRs(
                        handful ? take.amount : txn.amount,
                        incoming: txn.type.isIncoming,
                      ),
                style: T.bodyMid.copyWith(
                  color: moved != null
                      ? T.accent700
                      : T.money(
                          incoming: txn.type.isIncoming,
                          settled: txn.paid,
                        ),
                  fontWeight: T.moneyWeight(txn.paid),
                ),
              ),
              if (isMaster && !showMark)
                SizedBox(
                  height: 30,
                  child: IconButton(
                    onPressed: busy ? null : onDelete,
                    icon: Icon(Icons.close, size: 15, color: T.n400),
                    padding: EdgeInsets.zero,
                    tooltip: l.t('Delete entry'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    return Padding(
      // Stepped in from the margin when it is money against an earlier
      // entry, so the two are not read as two trades.
      padding: EdgeInsetsDirectional.only(
        start: settling || inset ? 22 : 0,
        bottom: 9,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          // A handful opens the days it paid for, here under it in the
          // list, rather than in a sheet over the top of the page. These
          // are ledger rows and they belong in the ledger, where the eye
          // is already reading down — which is how the farm asked for it.
          onTap: () => onOpen != null
              ? onOpen!()
              : showEntryDetail(
                  context,
                  txn: txn,
                  isMaster: isMaster,
                  onMarkPaid: onMarkPaid,
                  onUnsettle: onUnsettle,
                  onDelete: onDelete,
                  onEdit: onEdit,
                  onGiveUp: onGiveUp,
                  onSplit: onSplit,
                  paidBy: paidBy,
                  handedOn: handedOn,
                  canEdit: canEdit,
                ),
          borderRadius: T.round,
          child: card,
        ),
      ),
    );
  }
}

/// One of the two doors into the entry form, in its direction's colour.
///
/// Money coming in is green and money going out is red, the same as every
/// figure in the app — so the button a person is about to press already
/// tells them which way the books are going to move.
class _EntryButton extends StatelessWidget {
  const _EntryButton({
    required this.flow,
    required this.label,
    required this.store,
  });

  final MoneyFlow flow;
  final String label;
  final FarmStore store;

  @override
  Widget build(BuildContext context) {
    final coming = flow == MoneyFlow.incoming;
    final tone = coming ? T.moneyIn : T.moneyOut;
    return Pressable(
      height: T.tap + 4,
      face: tone,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider.value(
            value: store,
            child: NewEntryScreen(flow: flow),
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            coming ? Icons.south_west_rounded : Icons.north_east_rounded,
            size: 17,
            color: T.inkOn(tone),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: T.bodyMid.copyWith(
              color: T.inkOn(tone),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything about one entry, opened by tapping it.
///
/// The list can only carry a line and a half — a name, what it was for, the
/// figure — and the farm went looking for the rest of it and found that
/// tapping did nothing at all. The rest is: what the books did with it,
/// how much of the money has actually come, who handled it, who wrote it
/// down and when, and whatever was typed in the note. All of it was already
/// stored; none of it was ever shown.
Future<void> showEntryDetail(
  BuildContext context, {
  required Txn txn,
  required bool isMaster,
  required VoidCallback onMarkPaid,

  /// Saying the money never came, on an entry that says it did. The
  /// master's: it rewrites what the farm has been paid.
  required VoidCallback onUnsettle,
  required VoidCallback onDelete,
  required VoidCallback onEdit,

  /// Giving up on what is still owed on it. The master's.
  required VoidCallback onGiveUp,

  /// Writing down which co-founders paid for it.
  required VoidCallback onSplit,

  /// Whose money paid for it, worked out by the screen that opened this.
  ///
  /// Handed in rather than looked up. This sheet is built from the
  /// navigator's own context, which sits above the provider the ledger was
  /// pushed with — asking it for the farm's data threw, and a release build
  /// draws a thrown widget as a plain grey box half a screen tall.
  required List<Contribution> paidBy,

  /// The handover this entry's money went out on, read off the store by the
  /// screen above for the same reason as [paidBy].
  required CashTransfer? handedOn,

  /// False once the entry's period has been settled. The figures of a
  /// closed month were what four people were paid out of, so nothing in
  /// it is correctable — the correction goes in the open period instead.
  required bool canEdit,
}) {
  final l = L.read(context);

  // A silent investor opens the same entry and reads every word of it.
  // Correcting it, settling it, splitting it, giving up on it: none of
  // those are his, so the sheet simply ends where the facts end.
  final canAct = context.read<Session>().canWrite;
  final kind = entryKindOf(
    type: txn.type,
    category: txn.category,
    isAsset: txn.isCapitalAsset,
  );
  final (markIcon, markTone) = switch (kind) {
    EntryKind.earnings => (Icons.trending_up, T.moneyIn),
    EntryKind.cost => (Icons.trending_down, T.moneyOut),
    EntryKind.owned => (Icons.inventory_2_outlined, T.accent700),
    EntryKind.neither => (Icons.swap_horiz, T.moneyDue),
  };

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: T.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(T.radius)),
    ),
    builder: (sheet) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(T.pad, 14, T.pad, T.pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: T.n400,
                  borderRadius: BorderRadius.circular(T.pill),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // The figure, and what the books did with it. Together, because
            // one without the other is the thing that was missing.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        txn.party.isEmpty ? l.t(txn.category) : txn.party,
                        style: T.screenTitle,
                      ),
                      Text(l.t(txn.category), style: T.meta),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  signedRs(txn.amount, incoming: txn.type.isIncoming),
                  style: T.num26.copyWith(
                    color: T.money(
                      incoming: txn.type.isIncoming,
                      settled: txn.paid,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 11, 10),
              decoration: BoxDecoration(
                color: markTone.withValues(alpha: T.isDark ? 0.16 : 0.09),
                borderRadius: T.roundSm,
                border: Border.all(color: markTone.withValues(alpha: 0.32)),
              ),
              child: Row(
                children: [
                  Icon(markIcon, size: 17, color: markTone),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.t(kind.label),
                          style: T.bodyMid.copyWith(color: markTone),
                        ),
                        Text(
                          l.t(
                            entryEffect(
                              type: txn.type,
                              category: txn.category,
                              isAsset: txn.isCapitalAsset,
                            ),
                          ),
                          style: T.meta,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: T.gap),

            _DetailFact(label: l.t('Date'), value: fmtDateFull(txn.date)),
            // The two dates, where they differ, and which of them the books
            // use. Both are kept on every entry; only here are both shown.
            if (txn.wasDatedBack)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  l.t2(
                    'Written in later, on %s. Every figure reads the day '
                    'above — this is only the day somebody typed it.',
                    fmtDateFull(txn.createdAt),
                  ),
                  style: T.meta.copyWith(color: T.moneyDue),
                ),
              ),
            _DetailFact(label: l.t('Period'), value: monthName(txn.monthId)),
            if (txn.qtyLine != null)
              _DetailFact(label: l.t('Quantity'), value: txn.qtyLine!),
            if (txn.shift != null)
              _DetailFact(
                label: l.t('Which milking?'),
                value: l.t(txn.shift!.label),
              ),

            const Divider(height: 20),

            // What has actually come, which is not the same as what was
            // booked — the whole reason a ledger exists.
            _DetailFact(
              label: l.t('Settled'),
              value: txn.paid
                  ? l.t('Yes, in full')
                  : txn.partlyPaid
                  ? l.t2('%s so far', rs(txn.paidSoFar))
                  : l.t('Not yet'),
              tone: txn.paid
                  ? T.moneyIn
                  : txn.partlyPaid
                  ? T.moneyDue
                  : T.moneyGet,
            ),
            if (!txn.paid && txn.outstanding > 0)
              _DetailFact(
                label: txn.type.isIncoming
                    ? l.t('Still to receive')
                    : l.t('Still to pay'),
                value: rs(txn.outstanding),
                tone: txn.type.isIncoming ? T.moneyGet : T.moneyDue,
              ),
            if (txn.paid) ...[
              _DetailFact(label: l.t('How'), value: txn.payVia.label),
              if (txn.handledBy.trim().isNotEmpty)
                _DetailFact(
                  label: txn.type.isIncoming
                      ? l.t('Received by')
                      : l.t('Paid by'),
                  value: txn.handledBy,
                ),
              if (txn.paidAt != null && !txn.paidOnCreate)
                _DetailFact(
                  label: l.t('Money moved on'),
                  value: fmtDateFull(txn.paidAt!),
                ),
            ],

            const Divider(height: 20),

            _DetailFact(
              label: l.t('Entered by'),
              value: txn.createdByName.isEmpty
                  ? l.t('Someone')
                  : txn.createdByName,
            ),
            _DetailFact(
              label: l.t('Written on'),
              value: fmtStamp(txn.createdAt),
            ),
            if (txn.note.trim().isNotEmpty)
              _DetailFact(label: l.t('Note'), value: txn.note),

            // The receipt that came with the money. Small here, full size
            // on a tap — a bank slip at sixty points is a smudge, and the
            // whole reason it was photographed is that somebody would want
            // to read it later.
            if (txn.hasReceipt) ...[
              const Divider(height: 20),
              Kicker(l.t('Receipt')),
              const SizedBox(height: 8),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => _openReceipt(context, txn),
                  child: Row(
                    children: [
                      FarmPhotoView(data: txn.receipt, size: 64),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.t('Tap to open it full size.'),
                          style: T.meta,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Whose money paid for it, where the four of them clubbed
            // together. In rupees, as they paid it.
            Builder(
              builder: (context) {
                final split = paidBy;
                if (split.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(height: 20),
                    Kicker(l.t('Paid for by')),
                    const SizedBox(height: 8),
                    for (final c in split)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Expanded(child: Text(c.partnerName, style: T.body)),
                            Text(
                              rs(c.amount),
                              style: T.bodyMid.copyWith(
                                color: c.isInvestment
                                    ? T.accent700
                                    : T.moneyDue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (split.any((c) => c.isLoan))
                      Text(
                        l.t('The farm owes back whatever is marked so.'),
                        style: T.meta.copyWith(color: T.moneyDue),
                      ),
                  ],
                );
              },
            ),

            // Where this money went afterwards. The farm asked for it: an
            // entry should say on its own face that this is the money that
            // went to the farm account, rather than leaving somebody to
            // work it out from two lists that never mention each other.
            if (handedOn != null) ...[
              const Divider(height: 20),
              Kicker(l.t('Handed on')),
              const SizedBox(height: 6),
              Text(
                l.t3(
                  'This money went to %s on %s.',
                  handedOn.to,
                  fmtDate(handedOn.sentAt),
                ),
                style: T.body,
              ),
              if (handedOn.isWaiting) ...[
                const SizedBox(height: 3),
                Text(
                  l.t2(
                    'Still on its way — it is in nobody\'s hands until %s '
                    'says he has it.',
                    handedOn.to,
                  ),
                  style: T.meta.copyWith(color: T.moneyDue),
                ),
              ],
            ],

            // Every correction ever made to it, oldest first, in the words
            // it was shown as at the time. The farm asked for this before
            // the edit button was built: a figure that can be changed
            // without a trace is worth less than one that cannot be
            // changed at all.
            if (txn.edits.isNotEmpty) ...[
              const Divider(height: 20),
              Kicker(l.t('Corrections')),
              const SizedBox(height: 8),
              for (final e in txn.edits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${fmtStamp(e.at)} · ${e.byName}',
                        style: T.meta.copyWith(color: T.accent700),
                      ),
                      for (final c in e.changes)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text.rich(
                            TextSpan(
                              style: T.body.copyWith(fontSize: 13),
                              children: [
                                TextSpan(text: '${l.t(c.field)}: '),
                                TextSpan(
                                  text: c.from,
                                  style: TextStyle(
                                    color: T.n600,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                                const TextSpan(text: '  →  '),
                                TextSpan(
                                  text: c.to,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],

            if (!canAct) const SizedBox(height: 4),
            if (canAct) ...[
              const SizedBox(height: T.pad),

              // Correcting it, and the reason when it cannot be.
              if (!canEdit)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    l.t2(
                      'This entry belongs to %s, which is already settled. '
                      'Nothing in a settled period can be corrected — the '
                      'profit was worked out from it and shared. Put the '
                      'correction in the open period as a new entry.',
                      monthName(txn.monthId),
                    ),
                    style: T.meta.copyWith(color: T.moneyDue),
                  ),
                ),
              Row(
                children: [
                  if (canEdit)
                    Expanded(
                      child: GhostButton(
                        label: l.t('Edit'),
                        icon: Icons.edit_outlined,
                        onPressed: () {
                          Navigator.pop(sheet);
                          onEdit();
                        },
                      ),
                    ),
                  if (canEdit && !txn.paid && !txn.type.isSettlement)
                    const SizedBox(width: 8),
                  if (!txn.paid && !txn.type.isSettlement)
                    Expanded(
                      child: GhostButton(
                        label: l.t('Mark paid'),
                        icon: Icons.check,
                        onPressed: () {
                          Navigator.pop(sheet);
                          onMarkPaid();
                        },
                      ),
                    ),
                  // The way back out of settled, which there was none of.
                  // An entry wrongly marked paid could only be deleted,
                  // and deleting is what cost the farm six real sales.
                  if (canEdit &&
                      isMaster &&
                      txn.paid &&
                      !txn.type.isSettlement) ...[
                    Expanded(
                      child: GhostButton(
                        label: l.t('Not paid after all'),
                        icon: Icons.undo,
                        onPressed: () {
                          Navigator.pop(sheet);
                          onUnsettle();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (!txn.paid && !txn.type.isSettlement && isMaster)
                    const SizedBox(width: 8),
                  // Not in a settled period, and the line above this row
                  // has said so all along — while this button worked. Four
                  // people have been paid out of those figures.
                  if (isMaster && canEdit)
                    Expanded(
                      child: GhostButton(
                        label: l.t('Delete'),
                        icon: Icons.delete_outline,
                        danger: true,
                        onPressed: () {
                          Navigator.pop(sheet);
                          onDelete();
                        },
                      ),
                    ),
                ],
              ),

              // Whose money paid for it. Offered on anything the farm bought,
              // because the big purchases are the ones two or three of them
              // club together for — and those are exactly the entries nobody
              // could account for afterwards.
              if (!txn.type.isIncoming && !txn.type.isSettlement) ...[
                const SizedBox(height: 8),
                GhostButton(
                  label: l.t('Who paid for this?'),
                  icon: Icons.groups_outlined,
                  onPressed: () {
                    Navigator.pop(sheet);
                    onSplit();
                  },
                ),
                const SizedBox(height: 5),
                Text(
                  l.t(
                    'Split it between the co-founders in rupees. The entry is '
                    'not touched — what each of them paid goes onto what he '
                    'has put into the farm.',
                  ),
                  style: T.meta,
                ),
              ],

              // Money that is owed and is not coming. Left on the books it
              // says it is owed for ever, and the next co-founder to read the
              // account goes and asks for it.
              if (isMaster &&
                  txn.outstanding > 0 &&
                  !txn.type.isSettlement) ...[
                const SizedBox(height: 8),
                GhostButton(
                  label: l.t2('Give up on %s', rs(txn.outstanding)),
                  icon: Icons.money_off_csred_outlined,
                  danger: true,
                  onPressed: () {
                    Navigator.pop(sheet);
                    onGiveUp();
                  },
                ),
                const SizedBox(height: 5),
                Text(
                  l.t(
                    'For money nobody is going to pay. The entry is settled '
                    'and what is left of it becomes a cost — the profit drops '
                    'by it, and no cash moves.',
                  ),
                  style: T.meta,
                ),
              ],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Opens the receipt at full size.
///
/// The small copy on the entry appears at once and the big one is fetched
/// behind it, the same way an animal's photograph is — nobody watches a
/// grey box while a bank slip loads.
Future<void> _openReceipt(BuildContext context, Txn txn) async {
  final title =
      '${txn.party.isEmpty ? txn.category : txn.party} · '
      '${fmtDate(txn.date)}';

  // Fetched before it opens rather than swapped in afterwards: a slip that
  // appears blurred and sharpens a second later reads as a fault, and the
  // wait is a blink.
  final full = await Db.txnPhoto(txn.id);
  if (!context.mounted) return;
  await showFarmPhoto(
    context,
    data: full.isEmpty ? txn.receipt : full,
    title: title,
  );
}

/// One label and its figure, down the sheet.
class _DetailFact extends StatelessWidget {
  const _DetailFact({required this.label, required this.value, this.tone});

  final String label;
  final String value;
  final Color? tone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 118, child: Text(label, style: T.meta)),
        Expanded(
          child: Text(value, style: T.bodyMid.copyWith(color: tone ?? T.text)),
        ),
      ],
    ),
  );
}

/// Correcting an entry that was written wrong.
///
/// Opened from the entry's own page. Anybody who keeps the books may fix
/// what was typed — a name, a heading, a quantity, a rate, the figure, the
/// note — and may move the date anywhere inside the period that is open,
/// back or forward, as far as today. Taking it out of that period is the
/// master's alone, because an earlier period has already been read, agreed
/// and printed on somebody's statement.
///
/// The whole thing is shut once the entry's period has been settled. Those
/// months were closed on figures the four of them were paid out of, and a
/// correction afterwards would leave the ledger saying one thing and the
/// period another with nothing to notice it. That correction goes in as a
/// fresh entry in the period that is open.
/// Whose own pocket paid for an entry, shown beside who handled it.
///
/// The farm's way of working: a co-founder buys the feed out of his own
/// money, and afterwards that amount is put onto what he has invested. So
/// an entry can carry two names and they mean different things — one
/// handled the farm's cash, the other spent his own — and the app had
/// them on two different screens looking identical.
///
/// Here they sit together, each saying what it moves. The farm asked for
/// exactly this after an evening spent moving 550 between two men.
class _WhosePocket extends StatelessWidget {
  const _WhosePocket({required this.txn, this.payer, this.onOwnMoney});

  final Txn txn;

  /// The co-founder named in "Paid by", if the name is one of theirs.
  final Partner? payer;

  /// Turned on or off, so the whole of it goes onto his investment or
  /// comes off again.
  final void Function(bool on)? onOwnMoney;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final store = context.watch<FarmStore>();
    final mine = store.contributions
        .where((c) => c.txnId == txn.id && !c.isDeleted)
        .toList();
    final put = mine.fold<num>(0, (a, c) => a + c.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(l.t('Whose own money paid for it')),
        const SizedBox(height: 5),
        if (mine.isEmpty)
          Text(
            l.t(
              'Nobody\'s — the farm\'s own cash paid for this. Nothing is '
              'on anybody\'s investment for it.',
            ),
            style: T.meta,
          )
        else
          for (final c in mine)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      store.nameOf[c.partnerId] ?? c.partnerName,
                      style: T.bodyMid,
                    ),
                  ),
                  Text(rs(c.amount), style: T.bodyMid),
                ],
              ),
            ),

        // The whole of it, on the man whose name is on the entry, in one
        // tap. The split sheet is still there underneath for the entries
        // two or three of them clubbed together on.
        if (payer != null && mine.isEmpty) ...[
          const SizedBox(height: 8),
          SwitchRow(
            title: l.t('Was this his own money?'),
            note: l.t2(
              'Put it onto what %s has invested, against this entry.',
              payer!.name,
            ),
            value: false,
            onChanged: onOwnMoney == null ? null : (v) => onOwnMoney!(v),
          ),
        ],
        if (payer != null && mine.length == 1 && put == txn.amount) ...[
          const SizedBox(height: 8),
          SwitchRow(
            title: l.t('Was this his own money?'),
            note: l.t2(
              '%s has it on his investment for this entry.',
              store.nameOf[mine.first.partnerId] ?? mine.first.partnerName,
            ),
            value: true,
            onChanged: onOwnMoney == null ? null : (v) => onOwnMoney!(v),
          ),
        ],

        const SizedBox(height: 7),
        GhostButton(
          label: mine.isEmpty
              ? l.t('Split it between them')
              : l.t('Change whose money'),
          icon: Icons.groups_outlined,
          compact: true,
          onPressed: () {
            Navigator.pop(context);
            showSplitSheet(context, txn);
          },
        ),
        const SizedBox(height: 5),
        Text(
          mine.isEmpty
              ? l.t(
                  'This is the one that moves what a man has put into the '
                  'farm. Changing the name above does not.',
                )
              : l.t2(
                  '%s is on their investment for this entry. Changing the '
                  'name above does not move it — this does.',
                  rs(put),
                ),
          style: T.meta.copyWith(color: mine.isEmpty ? null : T.moneyDue),
        ),
      ],
    );
  }
}

class EditEntrySheet extends StatefulWidget {
  const EditEntrySheet({super.key, required this.txn, required this.isMaster});

  final Txn txn;
  final bool isMaster;

  @override
  State<EditEntrySheet> createState() => _EditEntrySheetState();
}

class _EditEntrySheetState extends State<EditEntrySheet> {
  late final _party = TextEditingController(text: widget.txn.party);
  late final _qty = TextEditingController(
    text: widget.txn.qty == null ? '' : qty(widget.txn.qty!),
  );
  late final _rate = TextEditingController(
    text: widget.txn.rate == null ? '' : qty(widget.txn.rate!),
  );
  late final _total = TextEditingController(
    text: '${widget.txn.amount.round()}',
  );
  late final _note = TextEditingController(text: widget.txn.note);
  late final _handledBy = TextEditingController(text: widget.txn.handledBy);

  /// The two farms' own rupees on this entry, as typed.
  ///
  /// Prefilled from the entry, so a share already on it can be read and put
  /// right rather than typed again from nothing.
  late final _ourCut = TextEditingController(
    text: widget.txn.otherAmount <= 0 ? '' : '${widget.txn.ourAmount.round()}',
  );
  late final _hisCut = TextEditingController(
    text: widget.txn.otherAmount <= 0
        ? ''
        : '${widget.txn.otherAmount.round()}',
  );

  num get _ourCutAmt {
    final t = num.tryParse(_ourCut.text.trim()) ?? 0;
    return t > 0 ? t : 0;
  }

  num get _hisCutAmt {
    final t = num.tryParse(_hisCut.text.trim()) ?? 0;
    return t > 0 ? t : 0;
  }

  num get _bothCuts => _ourCutAmt + _hisCutAmt;
  num get _typedTotal => num.tryParse(_total.text.trim()) ?? 0;

  /// Whether either box has anything in it.
  ///
  /// Both empty means the entry is not shared at all, and the share comes
  /// off it — which is how a share put on by mistake is taken back off.
  bool get _sharesTyped =>
      _ourCut.text.trim().isNotEmpty || _hisCut.text.trim().isNotEmpty;

  /// The two boxes fill the total, the way they do on the entry form.
  ///
  /// The total is never typed over while they are in use: a total somebody
  /// can type past is a total that can disagree with the halves printed
  /// right above it.
  void _fromShares() {
    final both = _bothCuts;
    if (_sharesTyped && both > 0) {
      _total.text = both % 1 == 0 ? both.toInt().toString() : both.toString();
      final q = num.tryParse(_qty.text.trim());
      if (q != null && q > 0) {
        final rate = both / q;
        _rate.text = rate % 1 == 0
            ? rate.toInt().toString()
            : rate.toStringAsFixed(2);
      }
    }
    setState(() {});
  }

  late String _category = widget.txn.category;
  bool? _capital;
  late MilkShift? _shift = widget.txn.shift;
  late DateTime _date = widget.txn.date;
  late bool _settled = widget.txn.paid;

  /// How the money moved, and what the quantity was counted in.
  ///
  /// Both are asked on the entry form and neither could be put right
  /// afterwards. A load of feed typed as 288 litres when it was 288 kilos,
  /// or a payment marked cash that went by bank, had no door back — and
  /// the farm's rule is that everything it is asked at the gate it can
  /// correct at the desk. The repo has taken both all along; nothing here
  /// was sending them.
  File? _newReceipt;
  late DateTime _wageMonth = _monthOf(widget.txn);

  /// Which month's wage an entry is for.
  ///
  /// Written on everything from now on. On an older one it is worked out
  /// the way the entry form works it out — a wage handed over in the first
  /// days of a month is almost always the month just gone — so the picker
  /// opens on the likely answer rather than on nothing.
  static DateTime _monthOf(Txn t) {
    final said = t.wageFor;
    if (said != null && said.length >= 7) {
      final y = int.tryParse(said.substring(0, 4));
      final m = int.tryParse(said.substring(5, 7));
      if (y != null && m != null) return DateTime(y, m, 1);
    }
    return t.date.day <= 10
        ? DateTime(t.date.year, t.date.month - 1, 1)
        : DateTime(t.date.year, t.date.month, 1);
  }

  String get _wageKey =>
      '${_wageMonth.year}-${_wageMonth.month.toString().padLeft(2, '0')}';

  bool get _isWage =>
      _category == salariesCategory || _category == salaryAdvanceCategory;
  late PayVia _payVia = widget.txn.payVia;
  late String _unit = (widget.txn.unit?.isEmpty ?? true)
      ? txnUnits.first
      : widget.txn.unit!;
  bool _busy = false;

  /// Whether the paid flag may be put right from here.
  ///
  /// A flag is something somebody typed and can be corrected. A receipt is
  /// money that moved and is vouched for, and the moment one exists the
  /// truthful fix is to correct or remove the receipt — the ledger has its
  /// own doors for both. A settlement row is itself the money, so it has no
  /// flag of its own to argue with.
  ///
  /// Read off the receipts and not off `paidSoFar`, because an entry paid
  /// in cash as it was written carries the whole amount in `paidSoFar` with
  /// no receipt behind it at all — and that is exactly the one the farm
  /// needs to be able to put back. The repo makes the same test against the
  /// server before it writes anything.
  bool _canSaySettled(FarmStore store) =>
      !widget.txn.type.isSettlement &&
      !store.ledger.any((t) => t.settlesTxnId == widget.txn.id && !t.isDeleted);

  /// Which way the money went, so the heading list offers the right side.
  /// It is not changeable here: a sale that should have been a purchase is
  /// not a typing slip, it is the wrong entry, and the honest fix is to
  /// delete it and write the right one.
  MoneyFlow get _flow =>
      widget.txn.type.isIncoming ? MoneyFlow.incoming : MoneyFlow.outgoing;

  bool get _measured => !widget.txn.type.isSettlement;

  @override
  void dispose() {
    _party.dispose();
    _qty.dispose();
    _rate.dispose();
    _total.dispose();
    _note.dispose();
    _handledBy.dispose();
    _ourCut.dispose();
    _hisCut.dispose();
    super.dispose();
  }

  /// The period this entry sits in, which is the one still open — nothing in
  /// a settled period reaches this sheet at all.
  FarmMonth _period(FarmStore store) {
    for (final p in store.periods) {
      if (p.id == widget.txn.monthId) return p;
    }
    return store.month;
  }

  /// The earliest day this person may move the entry to.
  ///
  /// A founder may move it anywhere inside the period that is open — back a
  /// few days or forward, as far as today. That covers what actually goes
  /// wrong: a day typed as the 8th that was the 6th, or the other way about.
  /// What it does not cover is the day before the period began, because that
  /// day belongs to figures four people have already agreed. The master can
  /// reach further back, because somebody has to be able to.
  DateTime _floor(FarmStore store) {
    final floor = widget.isMaster
        ? DateTime(widget.txn.date.year - 2, widget.txn.date.month)
        : periodFirstDay(_period(store));
    // An entry already dated before that floor — one the master moved back,
    // or one from before any of this — keeps its own date reachable, so
    // opening the picker on it cannot throw.
    return floor.isAfter(widget.txn.date)
        ? DateTime(
            widget.txn.date.year,
            widget.txn.date.month,
            widget.txn.date.day,
          )
        : floor;
  }

  /// A fresh photograph of the paper, replacing whatever is on the entry.
  Future<void> _pickReceipt(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 88,
    );
    if (picked == null || !mounted) return;
    setState(() => _newReceipt = File(picked.path));
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    // An entry already dated later than today — there should be none, but a
    // ledger outlives the rules it was written under — cannot be made worse
    // by this picker, and it must not crash on it either.
    final last = _date.isAfter(now) ? _date : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _floor(context.read<FarmStore>()),
      lastDate: last,
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final l = L.read(context);
    final store = context.read<FarmStore>();
    final sharing = context.read<Session>().features.partnerFarm;
    // Read before anything is awaited: after an await this sheet may be
    // gone, and the context with it.
    final actor = context.read<Session>().actor;
    final amount = num.tryParse(_total.text.trim()) ?? 0;
    if (_party.text.trim().isEmpty) {
      toast(context, l.t('Who is this entry for? Add a party name.'));
      return;
    }
    if (amount <= 0) {
      toast(context, l.t('Add the total amount.'));
      return;
    }

    setState(() => _busy = true);
    try {
      await TxnRepo.edit(
        actor: context.read<Session>().actor,
        txn: widget.txn,
        isMaster: widget.isMaster,
        periodIsOpen: store.periodIsOpen(widget.txn.monthId),
        party: _party.text,
        category: _category,
        capital: _capital,
        shift: _shift,
        qty: num.tryParse(_qty.text.trim()),
        rate: num.tryParse(_rate.text.trim()),
        unit: _measured ? _unit : null,
        payVia: _payVia,
        receipt: _newReceipt,
        wageFor: _isWage ? _wageKey : null,
        amount: amount,
        // What the farm wrote down. Both boxes left empty takes the share
        // off the entry altogether — a share put on by mistake has to have
        // a way back too.
        otherAmount: sharing ? (_sharesTyped ? _hisCutAmt : 0) : null,
        note: _note.text,
        handledBy: _handledBy.text,
        // Only when this sheet was allowed to ask. Sent on an entry with
        // receipts behind it, the repo would refuse the whole correction.
        settled: _canSaySettled(store) ? _settled : null,
        // Sent whoever is editing. How far it may move is the repo's rule
        // and the server's, not this sheet's — see [TxnRepo.edit].
        date: _date,
        earliest: periodFirstDay(_period(store)),
      );
      // And his own account, brought into step with it.
      //
      // One act, two rows. Written after the entry and in its own try: the
      // entry is the farm's own record and has to stand whatever happens
      // next, and a row that fails to go on his page can be put on by hand
      // from there — see [PartnerFarmRepo.matchTo].
      if (sharing) {
        try {
          await PartnerFarmRepo.matchTo(
            actor,
            txnId: widget.txn.id,
            share: _sharesTyped ? _hisCutAmt : 0,
            date: _date,
            // Money the farm paid out is money he owes it back; money it
            // took in for his milk is money it owes him.
            side: widget.txn.type.isIncoming
                ? FarmSide.weOweHim
                : FarmSide.heOwesUs,
            reason: widget.txn.type.isIncoming
                ? FarmReason.milkMoney
                : FarmReason.feed,
            note: _category,
            buyerName: widget.txn.type.isIncoming ? _party.text.trim() : '',
          );
        } catch (e) {
          if (mounted) {
            toast(
              context,
              l.t2('Entry corrected, but his account did not follow. %s', e),
            );
          }
        }
      }

      if (!mounted) return;
      await _offerToMoveTheMoney(store);
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, l.t('Entry corrected'));
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The co-founder named in "Paid by", if the name is one of theirs.
  Partner? _payer(FarmStore store) {
    final said = _handledBy.text.trim();
    if (said.isEmpty) return null;
    return store.partners
        .where((p) => partyKey(p.name) == partyKey(said))
        .firstOrNull;
  }

  /// Put the whole of this entry onto his investment, or take it off.
  ///
  /// The one tap that used to be a second screen and a line tied to
  /// nothing. Tied here, so correcting the entry afterwards asks about
  /// the money with it.
  Future<void> _setOwnMoney(FarmStore store, bool on) async {
    final l = L.read(context);
    final who = _payer(store);
    if (who == null) return;

    setState(() => _busy = true);
    try {
      final mine = store.contributions
          .where((c) => c.txnId == widget.txn.id && !c.isDeleted)
          .toList();
      await ContributionRepo.setSplit(
        context.read<Session>().actor,
        entry: widget.txn,
        partners: store.partners,
        existing: mine,
        amounts: {
          for (final p in store.partners)
            p.id: on && p.id == who.id ? widget.txn.amount : 0,
        },
      );
      if (mounted) {
        toast(
          context,
          on
              ? l.t2('On %s\'s investment', who.name)
              : l.t2('Off %s\'s investment', who.name),
        );
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The name on the entry has moved; the money behind it may have to.
  ///
  /// The farm's way of working: a co-founder buys the feed out of his own
  /// pocket, and afterwards that amount goes onto what he has put into the
  /// farm. So an entry corrected from one man to another is usually a
  /// correction about whose money it was — and the app used to move the
  /// name and leave the money, so the first man went on being credited
  /// with it and the second went on not being.
  ///
  /// Asked, never assumed. The two are genuinely different questions —
  /// handing over the farm's cash is not the same as spending your own —
  /// and the farm is the only one who knows which this was.
  Future<void> _offerToMoveTheMoney(FarmStore store) async {
    final l = L.read(context);
    final was = widget.txn.handledBy.trim();
    final now = _handledBy.text.trim();
    if (was.isEmpty || now.isEmpty) return;
    if (partyKey(was) == partyKey(now)) return;

    // Whose own money is on this entry today.
    final mine = store.contributions
        .where((c) => c.txnId == widget.txn.id && !c.isDeleted)
        .toList();
    if (mine.isEmpty) return;

    // Only the man whose name has just come off it. If the money is
    // already on somebody else, the farm meant something this cannot
    // guess at.
    final his = mine.where((c) {
      final name = store.nameOf[c.partnerId] ?? c.partnerName;
      return partyKey(name) == partyKey(was);
    }).toList();
    if (his.isEmpty || his.length != mine.length) return;

    final to = store.partners
        .where((p) => partyKey(p.name) == partyKey(now))
        .firstOrNull;
    if (to == null) return;

    final put = his.fold<num>(0, (a, c) => a + c.amount);
    if (put <= 0) return;

    // Some of it may already have been handed back to him. Moving it then
    // would leave the farm having refunded money it no longer says he put
    // in — a debt of his, written nowhere. Say so and leave it alone.
    final given = his.fold<num>(0, (a, c) => a + c.repaidSoFar);
    if (given > 0) {
      await confirm(
        context,
        title: l.t('His money cannot move'),
        body: l.t4(
          '%s of the %s on this entry has already been paid back to %s. '
          'Moving it now would leave him owing the farm that much, with '
          'nothing on the books saying so.\n\nSettle the refund first, '
          'then change whose money it was.',
          rs(given),
          rs(put),
          was,
        ),
        confirmLabel: l.t('I see'),
      );
      return;
    }

    final ok = await confirm(
      context,
      title: l.t('Move his money too?'),
      body: l.t4(
        '%s of this entry is on %s\'s investment. The name has moved to '
        '%s — should the money move with it?\n\nIt comes off his '
        'investment and goes onto theirs. Nothing else changes.',
        rs(put),
        was,
        now,
      ),
      confirmLabel: l.t('Move it'),
    );
    if (!ok || !mounted) return;

    try {
      await ContributionRepo.setSplit(
        context.read<Session>().actor,
        entry: widget.txn,
        partners: store.partners,
        existing: mine,
        amounts: {
          for (final p in store.partners) p.id: p.id == to.id ? put : 0,
        },
      );
      if (mounted) toast(context, l.t2('Moved %s', rs(put)));
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = widget.txn;
    final canSaySettled = _canSaySettled(context.watch<FarmStore>());
    final session = context.watch<Session>();
    final otherName = session.settings.partnerFarmName;
    // Asked only where the farm keeps a second farm's account at all.
    final sharing = session.features.partnerFarm;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            T.pad,
            14,
            T.pad,
            T.pad,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: T.n400,
                    borderRadius: BorderRadius.circular(T.pill),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(l.t('Correct this entry'), style: T.screenTitle),
              const SizedBox(height: 4),
              Text(
                l.t(
                  'What was written down, not what happened. Everything you '
                  'change is kept on the entry with your name against it.',
                ),
                style: T.meta,
              ),
              const SizedBox(height: T.pad),

              PartyField(
                label: l.t(
                  t.type.isIncoming ? 'Who it came from' : 'Who it went to',
                ),
                controller: _party,
                hint: l.t(
                  t.type.isIncoming
                      ? 'Who paid, or who bought it'
                      : 'Who you paid',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: T.gap),

              CategoryField(
                label: l.t('What for'),
                flow: _flow,
                value: _category,
                onChanged: (c, capital) => setState(() {
                  _category = c;
                  _capital = capital;
                }),
              ),
              const SizedBox(height: 7),
              Text(
                l.t(
                  entryEffect(
                    type: _flow.typeOf(_category),
                    category: _category,
                    isAsset: _capital ?? assetCategories.contains(_category),
                  ),
                ),
                style: T.meta,
              ),

              if (_shift != null || _needsShift) ...[
                const SizedBox(height: T.pad),
                Kicker(l.t('Which milking?')),
                const SizedBox(height: 6),
                Segmented<MilkShift?>(
                  value: _shift,
                  options: [
                    for (final s in MilkShift.values) (s, l.t(s.label)),
                  ],
                  onChanged: (v) => setState(() => _shift = v),
                ),
              ],

              if (_measured) ...[
                const SizedBox(height: T.gap),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Field(
                        label: l.t('Qty'),
                        controller: _qty,
                        keyboardType: TextInputType.number,
                        hint: '0',
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Asked at the gate, so correctable at the desk. 288
                    // litres of fodder that was 288 kilos had no way back.
                    Expanded(
                      flex: 4,
                      child: Picker<String>(
                        label: l.t('Unit'),
                        value: _unit,
                        items: [for (final u in txnUnits) (u, u)],
                        onChanged: (v) => setState(() => _unit = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 5,
                      child: Field(
                        label: l.t('Rate / unit'),
                        controller: _rate,
                        keyboardType: TextInputType.number,
                        hint: '0',
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: T.gap),
              Field(
                label: l.t('Total amount (Rs)'),
                controller: _total,
                keyboardType: TextInputType.number,
                hint: '0',
              ),
              // The two farms' shares of this one entry.
              //
              // The entry form has asked for these since the two farms
              // started sending milk out on one round. This sheet never
              // did — so a share typed wrong, or left off on the day, had
              // no door back, and the farm was writing "Samad 50" into the
              // note box instead, where no figure can be added up. On the
              // day this was found, not one entry in the whole ledger
              // carried a share, and eighty-seven notes mentioned him.
              //
              // In rupees, both of them, where the entry form asks for
              // litres. A correction is made against a figure that already
              // exists and rupees is the unit his account is kept in; the
              // gate counts litres, the desk settles rupees.
              //
              // Filling one leaves the other alone. Neither is a share of
              // the other — they are two farms' own figures, and the total
              // below is what they come to.
              if (sharing) ...[
                const SizedBox(height: T.gap),
                Row(
                  children: [
                    Expanded(
                      child: Field(
                        label: l.t('Char Yar (Rs)'),
                        controller: _ourCut,
                        keyboardType: TextInputType.number,
                        hint: '0',
                        onChanged: (_) => _fromShares(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Field(
                        label: l.t2('%s (Rs)', otherName),
                        controller: _hisCut,
                        keyboardType: TextInputType.number,
                        hint: '0',
                        tone: T.accent600,
                        onChanged: (_) => _fromShares(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _sharesTyped
                      ? l.t2(
                          'Both farms together: %s — that is the total above.',
                          rs(_bothCuts),
                        )
                      : l.t2(
                          'Leave both empty if none of this entry is %s\'s.',
                          otherName,
                        ),
                  style: T.meta.copyWith(
                    color: _sharesTyped && _bothCuts != _typedTotal
                        ? T.moneyOut
                        : T.n600,
                  ),
                ),
                if (_sharesTyped && _bothCuts != _typedTotal)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l.t3(
                        'The two come to %s and the total says %s. The '
                        'total is what the farm earned; put the halves '
                        'right, or the total.',
                        rs(_bothCuts),
                        rs(_typedTotal),
                      ),
                      style: T.meta.copyWith(color: T.moneyOut),
                    ),
                  ),
              ],

              // Whether the money moved as this was written.
              //
              // The farm found a feed bill typed onto the account that had
              // been paid in cash at the gate, opened this sheet to put it
              // right, and found nothing here that said so — only "Paid by",
              // which is whose hands it passed through and not whether it
              // was paid at all. The two words look alike and mean quite
              // different things, which is why the one that was missing
              // went unnoticed.
              //
              // It is a correction, not a payment: nothing is received and
              // no receipt is written. The entry simply reads the way it
              // should have read from the start, on its own day.
              if (canSaySettled) ...[
                const SizedBox(height: T.pad),
                Kicker(l.t('Was the money paid?')),
                const SizedBox(height: 6),
                Segmented<bool>(
                  value: _settled,
                  options: [
                    (true, l.t('Paid')),
                    (false, l.t('On the account')),
                  ],
                  onChanged: (v) => setState(() => _settled = v),
                ),
                const SizedBox(height: 6),
                Text(
                  l.t(
                    _settled
                        ? 'The money moved on the day above. Nothing is '
                              'owed on this entry.'
                        : 'Nothing has been paid on this entry yet. It '
                              'stands in what is still owed.',
                  ),
                  style: T.meta,
                ),
              ] else ...[
                const SizedBox(height: T.pad),
                Kicker(l.t('Was the money paid?')),
                const SizedBox(height: 6),
                Text(
                  l.t(
                    'Money has already been taken against this entry, so '
                    'this cannot be changed here. Correct that payment in '
                    'the ledger instead, or say the money never came.',
                  ),
                  style: T.meta,
                ),
              ],

              // Which month's wage this is. A salary entry said what it
              // was and what it cost and never which month it was for, so
              // one typed against the wrong month could not be moved to
              // the right one — and the balance on the entry form counted
              // it under a month nobody was paying.
              if (_isWage) ...[
                const SizedBox(height: T.pad),
                Kicker(l.t('Whose month')),
                const SizedBox(height: 6),
                Row(
                  children: [
                    GhostButton(
                      label: '',
                      icon: Icons.chevron_left,
                      compact: true,
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _wageMonth = DateTime(
                                _wageMonth.year,
                                _wageMonth.month - 1,
                                1,
                              ),
                            ),
                    ),
                    Expanded(
                      child: Text(
                        monthName(_wageKey),
                        textAlign: TextAlign.center,
                        style: T.cardTitle,
                      ),
                    ),
                    GhostButton(
                      label: '',
                      icon: Icons.chevron_right,
                      compact: true,
                      onPressed: _busy
                          ? null
                          : () => setState(
                              () => _wageMonth = DateTime(
                                _wageMonth.year,
                                _wageMonth.month + 1,
                                1,
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  l.t(
                    'The month he worked, not the day he was handed it. '
                    'Move it and this wage counts against that month '
                    'instead — the balance on the entry form follows.',
                  ),
                  style: T.meta,
                ),
              ],

              // The photograph of the paper. The one thing on an entry that
              // could only ever be attached once — a slip taken out of
              // focus, or forgotten on the day, had no way back.
              const SizedBox(height: T.pad),
              Kicker(l.t('Receipt')),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (_newReceipt != null)
                    ClipRRect(
                      borderRadius: T.roundSm,
                      child: Image.file(
                        _newReceipt!,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      ),
                    )
                  else if (t.hasReceipt)
                    FarmPhotoView(data: t.receipt, size: 56),
                  if (_newReceipt != null || t.hasReceipt)
                    const SizedBox(width: 10),
                  GhostButton(
                    label: l.t(
                      _newReceipt != null || t.hasReceipt
                          ? 'Change'
                          : 'Add photo',
                    ),
                    icon: Icons.photo_camera_outlined,
                    compact: true,
                    onPressed: _busy
                        ? null
                        : () => _pickReceipt(ImageSource.camera),
                  ),
                  const SizedBox(width: 8),
                  GhostButton(
                    label: l.t('Photo'),
                    icon: Icons.photo_library_outlined,
                    compact: true,
                    onPressed: _busy
                        ? null
                        : () => _pickReceipt(ImageSource.gallery),
                  ),
                ],
              ),

              // How the money moved. Only worth asking once it has.
              if (_settled || t.type.isSettlement) ...[
                const SizedBox(height: T.pad),
                Kicker(l.t('How')),
                const SizedBox(height: 6),
                Segmented<PayVia>(
                  value: _payVia,
                  compact: true,
                  options: [for (final v in PayVia.values) (v, l.t(v.label))],
                  onChanged: (v) => setState(() => _payVia = v),
                ),
              ],

              const SizedBox(height: T.gap),
              // The same picker the entry form offers, not a box to type a
              // name into. Typed, a name lands a hair off — "Munawar ali"
              // against "Munawar Ali" is forgiven, but "Munawar" is not —
              // and the money goes onto somebody who does not exist. The
              // farm asked for this twice.
              WhoField(
                label: t.type.isIncoming ? l.t('Received by') : l.t('Paid by'),
                controller: _handledBy,
                hint: t.type.isIncoming
                    ? 'Who took the money'
                    : 'Who handed it over',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 5),
              Text(
                l.t(
                  'Whose hands the farm\'s money passed through. This alone '
                  'does not say it was his own money — that is the question '
                  'below.',
                ),
                style: T.meta,
              ),

              // And the other question, where it can be seen beside the
              // first. They were a screen apart and look the same, and the
              // farm spent an evening moving money between two men because
              // of it: one of them says who handled the cash, the other
              // says whose pocket it came out of, and only the second one
              // moves what a man has put into the farm.
              if (!t.type.isIncoming && !t.type.isSettlement) ...[
                const SizedBox(height: T.gap),
                Builder(
                  builder: (context) {
                    final store = context.watch<FarmStore>();
                    return _WhosePocket(
                      txn: t,
                      payer: _payer(store),
                      onOwnMoney: (on) => _setOwnMoney(store, on),
                    );
                  },
                ),
              ],

              const SizedBox(height: T.gap),
              Field(label: l.t('Note'), controller: _note, maxLines: 2),

              // The date. It is the one field that moves the entry rather
              // than correcting it, so what each person may do with it is
              // said on the page before they try.
              const SizedBox(height: T.pad),
              Kicker(l.t('Date')),
              const SizedBox(height: 6),
              GhostButton(
                label: fmtDateFull(_date),
                icon: Icons.event_outlined,
                onPressed: _busy ? null : _pickDate,
              ),
              const SizedBox(height: 5),
              Text(
                widget.isMaster
                    ? l.t(
                        'Any day up to today, back or forward. Where it ends '
                        'up is kept on the entry with the day it came from.',
                      )
                    : l.t2(
                        'Anywhere inside this period — %s to today, back or '
                        'forward. Both days are kept on the entry.',
                        fmtDateFull(_floor(context.watch<FarmStore>())),
                      ),
                style: T.meta,
              ),

              const SizedBox(height: T.pad),
              PrimaryButton(
                label: l.t('Save the correction'),
                icon: Icons.check,
                busy: _busy,
                onPressed: _busy ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Milk wants its milking said, the same as a new entry does.
  bool get _needsShift =>
      _category == milkCategory || _category == milkBoughtInCategory;
}

/// One name on the accounts page, with what it comes to.
///
/// The line the farm opens the page to read: who it is square with and who
/// it is not. The days behind it open underneath when this is pressed.
/// "1 entry", "24 entries" — said the way a man says it.
String _count(L l, int n) => l.t2(n == 1 ? '%s entry' : '%s entries', '$n');

/// What is under a line, in words: the entries, and the payments holding
/// them where a handful of money is one of them.
String _counted(L l, ({num total, int entries, int payments}) said) {
  final entries = _count(l, said.entries);
  if (said.payments == 0) return entries;
  final paid = l.t2(
    said.payments == 1 ? '%s payment' : '%s payments',
    '${said.payments}',
  );
  return '$paid · $entries';
}

class _NameRow extends StatelessWidget {
  const _NameRow({
    required this.name,
    required this.note,
    required this.total,
    required this.owing,
    required this.open,
    required this.onTap,
  });

  final String name;

  /// What is under this name, counted: the entries, and the payments that
  /// hold them if any.
  final String note;

  final num total;

  /// Still owed, as against done with. It decides the colour and what the
  /// figure means: what is left on it, or what moved.
  final bool owing;

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = owing
        ? T.moneyDue
        : total < 0
        ? T.moneyOut
        : T.moneyIn;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RegCard(
        stripe: tone,
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: Row(
          children: [
            // Turned down when the name is open, which is the one thing
            // on the row that says whether a press will show or hide.
            Icon(
              open ? Icons.keyboard_arrow_down : Icons.chevron_right,
              size: 17,
              color: T.n500,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: T.bodyMid,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(note, style: T.meta),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              owing ? rs(total) : signedRs(total.abs(), incoming: total >= 0),
              style: T.num22.copyWith(color: tone),
            ),
          ],
        ),
      ),
    );
  }
}

/// One figure the farm acts on, and the two it is really made of.
///
/// Both farms sell through one gate and buy on one bill, so what is still
/// to collect and still to pay are each two farms' money in one number.
/// The whole is what the farm chases or settles; the farm's own is what
/// is left when the other farm has been squared. Neither of those two is
/// the answer on its own, and a page that shows only one makes a liar of
/// whichever reading somebody came with.
class _Split extends StatelessWidget {
  const _Split({
    required this.whole,
    required this.ours,
    required this.his,
    required this.wholeLabel,
    required this.oursLabel,
    required this.note,
  });

  final num whole;
  final num ours;
  final num his;
  final String wholeLabel;
  final String oursLabel;
  final String note;

  @override
  Widget build(BuildContext context) {
    final name = context.watch<Session>().settings.partnerFarmName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SplitRow(label: wholeLabel, value: whole, strong: true),
        const SizedBox(height: 5),
        _SplitRow(label: oursLabel, value: ours),
        const SizedBox(height: 5),
        _SplitRow(label: name, value: his, tone: T.accent600),
        const SizedBox(height: 8),
        Text(note, style: T.meta),
      ],
    );
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({
    required this.label,
    required this.value,
    this.strong = false,
    this.tone,
  });

  final String label;
  final num value;
  final bool strong;
  final Color? tone;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: strong ? T.body : T.meta.copyWith(color: tone ?? T.n600),
        ),
      ),
      Text(
        rs(value),
        style: strong ? T.num22 : T.body.copyWith(color: tone ?? T.text),
      ),
    ],
  );
}

/// All three readings of the rows on screen, side by side.
///
/// The chips above narrow the page to one of them. This says what the
/// other two come to without a second press, and prints the two small
/// figures beside the one they add up to — so a reader who came for the
/// farm's own share can see at a glance what of it is not the farm's,
/// and nobody has to hold one figure in his head while he taps for the
/// next.
///
/// Tapping a column picks it, so this is a second way to work the chips
/// rather than a thing to read and then reach past.
class _ThreeWays extends StatelessWidget {
  const _ThreeWays({
    required this.rows,
    required this.chosen,
    required this.otherName,
    required this.onPick,
  });

  final List<Txn> rows;
  final _Whose chosen;
  final String otherName;
  final ValueChanged<_Whose> onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);

    num both = 0;
    num ours = 0;
    num his = 0;
    for (final t in rows) {
      if (t.isDeleted) continue;
      both += t.amount;
      ours += t.ourAmount;
      his += t.otherAmount;
    }

    // Nothing shared in what is on screen means there is nothing here to
    // tell apart, and three columns saying the same figure twice and zero
    // once is three columns of noise.
    if (his <= 0) return const SizedBox.shrink();

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t('What is on this page, three ways')),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _Way(
                  label: l.t('Char Yar'),
                  value: rs(ours),
                  tone: T.moneyIn,
                  on: chosen == _Whose.ours,
                  onTap: () => onPick(_Whose.ours),
                ),
              ),
              Expanded(
                child: _Way(
                  label: otherName,
                  value: rs(his),
                  tone: T.accent600,
                  on: chosen == _Whose.his,
                  onTap: () => onPick(_Whose.his),
                ),
              ),
              Expanded(
                child: _Way(
                  label: l.t('Both'),
                  value: rs(both),
                  tone: T.n900,
                  on: chosen == _Whose.both,
                  onTap: () => onPick(_Whose.both),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One of the three columns above.
class _Way extends StatelessWidget {
  const _Way({
    required this.label,
    required this.value,
    required this.tone,
    required this.on,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color tone;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(T.radiusSm),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.meta.copyWith(
              color: on ? tone : T.n600,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T.num22.copyWith(color: on ? tone : T.n700),
          ),
        ],
      ),
    ),
  );
}
