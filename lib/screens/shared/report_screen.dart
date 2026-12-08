import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/db.dart';
import '../../services/employee_repo.dart';
import '../../services/verdict.dart';
import '../../services/zones.dart';
import '../../state/farm_store.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/balance_check.dart';
import '../../widgets/day_chart.dart';
import '../../widgets/entry_actions.dart';
import '../../widgets/investment_card.dart';
import '../../widgets/report_charts.dart';
import '../../widgets/ui.dart';
import 'accounts_screen.dart';

/// Where the farm's money came from and where it went, over a stretch of time.
///
/// Two ways of reading it, because they answer different questions. The ring
/// answers "are we ahead?" in one glance. The list answers "on what?" — every
/// category, sorted biggest first, so the thing worth arguing about is at the
/// top.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

enum _Span {
  summary('Summary'),

  /// The 1st to the last day of the month, which is how a month is read
  /// everywhere else in the world.
  ///
  /// Its own thing and not the same as [thisPeriod]. A farm period runs
  /// from the day the last one was sealed to the day this one is — the
  /// farm's open period ran the 25th of September to the 25th of November,
  /// which is two months of trading under one heading, and every share on
  /// the page was a share of those two months. Both readings are wanted:
  /// the period is what the four of them share out, the month is what
  /// anybody means by "this month".
  thisMonth('This month'),

  thisPeriod('This period'),
  lastThree('Last 3 months'),
  thisYear('This year'),
  everything('Everything');

  const _Span(this.label);

  final String label;

  /// The earliest date this span takes in. Null means no limit.
  DateTime? get from => switch (this) {
    _Span.summary => null,
    _Span.thisMonth => DateTime(DateTime.now().year, DateTime.now().month),
    _Span.thisPeriod => null,
    _Span.lastThree => DateTime.now().subtract(const Duration(days: 92)),
    _Span.thisYear => DateTime(DateTime.now().year),
    _Span.everything => null,
  };

  /// What to call it over the figures. A month is called by its name, not
  /// by the words on its button — "November 2026" says which month it was
  /// when the page is read again in March.
  String saidAs(L l) {
    if (this != _Span.thisMonth) return l.t(label);
    final now = DateTime.now();
    return monthName('${now.year}-${now.month.toString().padLeft(2, '0')}');
  }
}

enum _View { ring, list }

class _ReportScreenState extends State<ReportScreen> {
  _Span _span = _Span.summary;
  _View _view = _View.ring;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final store = context.watch<FarmStore>();

    return FarmScaffold(
      title: l.t('Report'),
      showBack: true,
      body: _span == _Span.summary
          ? PageBody(
              children: [
                _SinceDayOne(store: store),
                const SizedBox(height: 20),
                _SpanPicker(
                  span: _span,
                  onPick: (sp) => setState(() => _span = sp),
                ),
                const SizedBox(height: T.gap),
                _PeriodByPeriod(store: store),
                const SizedBox(height: 20),
                InvestmentCard(partners: store.partners, ratios: store.ratios),
              ],
            )
          : _span == _Span.thisPeriod
          ? _body(context, l, store, store.monthTxns, periodLabel(store.month))
          : StreamBuilder<List<Txn>>(
              stream: Db.watchTxnsSince(_span.from),
              builder: (context, snap) {
                final txns = snap.data;
                if (txns == null) {
                  return PageBody(children: [EmptyNote(l.t('Loading…'))]);
                }
                return _body(context, l, store, txns, _span.saidAs(l));
              },
            ),
    );
  }

  Widget _body(
    BuildContext context,
    L l,
    FarmStore store,
    List<Txn> txns,
    String spanLabel,
  ) {
    final live = txns.where((t) => !t.isDeleted).toList();
    final income = _byCategory(live, incoming: true);
    final spend = _byCategory(live, incoming: false);
    // The figures themselves are worked out beside the books rather than
    // here, so this page and the summary beside it cannot drift apart. An
    // advance against a wage is money lent, not money spent — the man owes
    // it back and it comes off his next wage — and this page was the one
    // place in the app still calling it a cost, which is what made the same
    // stretch read 16,000 worse here than it did there.
    final sums = ReportTotals.of(live);
    final assets = sums.assets;
    final advances = sums.advances;
    final totalIn = sums.moneyIn;
    final totalOut = sums.moneyOut;
    final net = sums.net;

    // The stretch before this one, the same length, for the pace. Taken
    // off the whole ledger because what is on screen is this stretch and
    // nothing else.
    final before = theStretchBefore(store.ledger, live);

    return PageBody(
      children: [
        // 0 — the whole thing on four dials, and what they add up to said
        // in words. The farm asked for the page to do the thinking: are we
        // all right at this speed, and which zone is losing money. Every
        // figure under it was already in the app, in six different cards,
        // and nobody was going to put them together on a phone at night.
        HealthCard(
          read: readTheBooks(
            now: live,
            before: before,
            owedToUs: store.receivablesDue,
            owedByUs: store.payablesDue,
          ),
          spanLabel: spanLabel,
        ),
        const SizedBox(height: 20),

        HeroCard(
          label: l.t('Net'),
          value: rs(net),
          gradient: T.washOf(net < 0 ? T.moneyOut : T.moneyIn),
          note: l.t3('%s in, %s out', rs(totalIn), rs(totalOut)),
          trailing: Tag(spanLabel),
        ),
        const SizedBox(height: T.gap),

        _SpanPicker(span: _span, onPick: (s) => setState(() => _span = s)),
        const SizedBox(height: T.gap),

        Segmented<_View>(
          value: _view,
          options: [(_View.ring, l.t('Chart')), (_View.list, l.t('Detail'))],
          onChanged: (v) => setState(() => _view = v),
        ),
        const SizedBox(height: T.pad),

        if (_view == _View.ring) ...[
          RegCard(
            child: Column(
              children: [
                SizedBox(
                  height: 210,
                  child: _Ring(income: totalIn, spend: totalOut, net: net),
                ),
                const SizedBox(height: 14),
                // The share as well as the colour. A ring shows which of
                // two is bigger and never says by how much, and this page
                // is read to settle arguments.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ChartKey(
                      colour: T.moneyIn,
                      label: l.t('Money in'),
                      share: totalIn + totalOut == 0
                          ? null
                          : totalIn / (totalIn + totalOut),
                    ),
                    const SizedBox(width: 18),
                    ChartKey(
                      colour: T.moneyOut,
                      label: l.t('Money out'),
                      share: totalIn + totalOut == 0
                          ? null
                          : totalOut / (totalIn + totalOut),
                    ),
                  ],
                ),
                const Divider(height: 24),
                TotalRow(
                  label: l.t('Money in'),
                  value: totalIn,
                  tone: T.moneyIn,
                ),
                TotalRow(
                  label: l.t('Money out'),
                  value: totalOut,
                  tone: T.moneyOut,
                ),
                const Divider(height: 16),
                TotalRow(
                  label: l.t('Net'),
                  value: net,
                  tone: net < 0 ? T.moneyOut : T.moneyIn,
                  strong: true,
                ),
              ],
            ),
          ),
          // 2 — the shape of the stretch. Cattle and advances are already
          // out of these columns, so one big purchase cannot flatten fifty
          // days of trading.
          const SizedBox(height: T.gap),
          DayChart(days: dayTotals(live)),

          // 3 — where the money came from, but only once there is more than
          // one thing being sold. The farm sells milk and little else today,
          // and a chart with one bar on it says nothing the figure above
          // has not already said. It appears by itself the day a second
          // product starts earning.
          if (income.length > 1) ...[
            const SizedBox(height: T.gap),
            RankedBars(
              title: l.t('Where it came from'),
              slices: [for (final e in income) Slice(e.label, e.amount)],
              total: totalIn,
              tone: T.moneyIn,
            ),
          ],

          // 4 — and where it went. This is the one the farm asked for: a
          // running cost of three lakh used to be a dead figure nobody
          // could take apart without reading forty entries.
          if (spend.isNotEmpty) ...[
            const SizedBox(height: T.gap),
            RankedBars(
              title: l.t('Where it went'),
              slices: [for (final e in spend) Slice(e.label, e.amount)],
              total: spend.fold<num>(0, (a, e) => a + e.amount),
              tone: T.moneyOut,
              note: assets > 0 || advances > 0
                  ? l.t(
                      'Cattle, equipment and advances are in this list but '
                      'not in the cost above — the farm still has the one '
                      'and is still owed the other.',
                    )
                  : null,
            ),
          ],

          // 4b — and whether too much went there. "Where it went" ranks the
          // headings and stops; the farm's next question was which of them
          // is out of hand, and a column of rupees cannot answer it. Five
          // lakh of feed is an ordinary month and fifty thousand of repairs
          // is not. So each zone is drawn against the share of sales a
          // dairy usually keeps it inside, and the one furthest past its
          // band — in rupees, which is what is worth chasing — is named.
          const SizedBox(height: T.gap),
          ZoneMeters(zones: spendZones(live)),

          // 5 — the milk itself, in two halves.
          const SizedBox(height: T.gap),
          MilkSplit(book: MilkBook.from(live)),
          const SizedBox(height: T.gap),
          _MilkCard(book: MilkBook.from(live)),

          // 6b — the month's wages, one line a man. Asked for as a record
          // to keep: who was on the list, what each was due, what went out
          // and what is still owed. The crew is a stream of its own rather
          // than part of the farm's figures, so it is waited on here and
          // the card simply does not appear until it lands.
          StreamBuilder<List<Employee>>(
            stream: EmployeeRepo.watch(),
            builder: (_, snap) {
              final crew = snap.data;
              if (crew == null || crew.isEmpty) return const SizedBox.shrink();
              // The latest month on the page, which is the one anybody
              // opening this is asking about.
              final last = live.isEmpty
                  ? DateTime.now()
                  : live
                        .map((t) => t.date)
                        .reduce((a, b) => b.isAfter(a) ? b : a);
              final month = DateTime(last.year, last.month, 1);
              final key =
                  '${month.year}-${month.month.toString().padLeft(2, '0')}';
              return Padding(
                padding: const EdgeInsets.only(top: T.gap),
                child: WagesSheet(
                  monthLabel: monthName(key),
                  rows: wageSheet(
                    store.ledger,
                    crew,
                    wageFor: key,
                    from: month,
                    to: DateTime(month.year, month.month + 1, 0),
                  ),
                ),
              );
            },
          ),

          // 7 — the partners' own question: we put in this much, where is it?
          const SizedBox(height: T.gap),
          CapitalVsSpend(
            putIn: store.capitalIn,
            assets: store.assetsOwned,
            spent: store.lifetimeRunningCosts,
          ),

          // 8 — who owes the farm, and whom it owes.
          const SizedBox(height: T.gap),
          TwoDebts(owedToUs: store.receivablesDue, owedByUs: store.payablesDue),

          if (assets > 0) ...[
            const SizedBox(height: T.gap),
            RegCard(
              wash: T.accent100,
              child: Text(
                l.t2(
                  '%s of cattle and equipment was bought in this stretch. It '
                  'is not counted as a cost above — the farm owns it.',
                  rs(assets),
                ),
                style: T.body,
              ),
            ),
          ],
          if (advances > 0) ...[
            const SizedBox(height: T.gap),
            RegCard(
              wash: T.accent100,
              child: Text(
                l.t2(
                  '%s was given out as advance against wages. It is not '
                  'counted as a cost above — the money is lent, and it comes '
                  'off the wage it was taken against.',
                  rs(advances),
                ),
                style: T.body,
              ),
            ),
          ],
        ] else ...[
          _Block(
            title: l.t('Money in'),
            tone: T.moneyIn,
            lines: income,
            total: totalIn,
          ),
          const SizedBox(height: T.gap),
          _Block(
            title: l.t('Money out'),
            tone: T.moneyOut,
            lines: spend,
            total: totalOut + assets + advances,
          ),
          const SizedBox(height: T.gap),
          RegCard(
            child: Column(
              children: [
                if (assets > 0) ...[
                  TotalRow(
                    label: l.t('Less cattle & equipment'),
                    value: assets,
                    tone: T.accent700,
                  ),
                  const Divider(height: 16),
                ],
                if (advances > 0) ...[
                  TotalRow(
                    label: l.t('Less advance against wages'),
                    value: advances,
                    tone: T.accent700,
                  ),
                  const Divider(height: 16),
                ],
                TotalRow(
                  label: l.t('Net'),
                  value: net,
                  tone: net < 0 ? T.moneyOut : T.moneyIn,
                  strong: true,
                ),
                if (assets > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    l.t(
                      'Cattle and equipment are taken off the costs, because '
                      'the money bought something the farm still has.',
                    ),
                    style: T.meta,
                  ),
                ],
                if (advances > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    l.t(
                      'An advance against wages is taken off the costs, '
                      'because the money is lent — it comes back off the '
                      'wage, and the wage itself is the cost.',
                    ),
                    style: T.meta,
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),
        InvestmentCard(partners: store.partners, ratios: store.ratios),

        if (live.isEmpty) ...[
          const SizedBox(height: T.gap),
          EmptyNote(l.t('Nothing booked in this stretch yet.')),
        ],
      ],
    );
  }

  /// Every category with something in it, biggest first.
  List<_Line> _byCategory(List<Txn> txns, {required bool incoming}) {
    final totals = <String, num>{};
    final counts = <String, int>{};
    // Which entries each category is made of. The farm asked this looking
    // at a running cost of 92,000: press it and what are the forty things
    // that came to 92,000? It was a dead figure, and a dead figure in a
    // report four partners share out on is one somebody has to be believed
    // about.
    final behind = <String, List<Txn>>{};
    for (final t in txns) {
      // A receipt against a sale, or a payment against a bill, is the same
      // money as the entry it settles — counting both would say the farm
      // sold twice as much as it did.
      //
      // But a receipt tied to nothing is money in that nothing else records,
      // and a payment tied to nothing is money out that nothing else records.
      // Skipping every settlement dropped both, so this report disagreed with
      // the profit on the home screen by exactly those two — which is the one
      // thing four partners must never be shown.
      if (!countedInReport(t)) continue;
      if (t.type.isIncoming != incoming) continue;
      final key = t.category.isEmpty ? t.type.label : t.category;
      totals[key] = (totals[key] ?? 0) + t.amount;
      counts[key] = (counts[key] ?? 0) + 1;
      behind.putIfAbsent(key, () => []).add(t);
    }
    final lines = [
      for (final e in totals.entries)
        _Line(
          e.key,
          e.value,
          counts[e.key] ?? 0,
          behind[e.key] ?? const <Txn>[],
        ),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
    return lines;
  }
}

class _Line {
  const _Line(this.label, this.amount, this.count, this.txns);

  final String label;
  final num amount;
  final int count;

  /// The entries the figure was added up from, so the line can open them.
  final List<Txn> txns;
}

class _Block extends StatelessWidget {
  const _Block({
    required this.title,
    required this.tone,
    required this.lines,
    required this.total,
  });

  final String title;
  final Color tone;
  final List<_Line> lines;
  final num total;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: T.kicker.copyWith(color: tone, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (lines.isEmpty)
            Text(l.t('Nothing here.'), style: T.meta)
          else
            for (final line in lines)
              BehindTap(
                title: l.t(line.label),
                rows: line.txns.map(Behind.txn).toList(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.label,
                              style: T.body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              l.t2('%s entries', line.count),
                              style: T.meta.copyWith(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        rs(line.amount),
                        style: T.bodyMid.copyWith(color: tone),
                      ),
                      Icon(Icons.chevron_right, size: 15, color: T.n400),
                    ],
                  ),
                ),
              ),
          const Divider(height: 18),
          TotalRow(label: l.t('Total'), value: total, tone: tone, strong: true),
        ],
      ),
    );
  }
}

class _SpanPicker extends StatelessWidget {
  const _SpanPicker({required this.span, required this.onPick});

  final _Span span;
  final ValueChanged<_Span> onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final s in _Span.values)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 7),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => onPick(s),
                  borderRadius: BorderRadius.circular(T.pill),
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: s == span ? T.fill : T.surface,
                      borderRadius: BorderRadius.circular(T.pill),
                      border: Border.all(
                        color: s == span ? T.fill : T.n300,
                        width: 1.3,
                      ),
                    ),
                    child: Text(
                      l.t(s.label),
                      style: T.meta.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: s == span ? T.onFill : T.n700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Money in against money out, as one ring with the net in the middle.
class _Ring extends StatelessWidget {
  const _Ring({required this.income, required this.spend, required this.net});

  final num income;
  final num spend;
  final num net;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RingPainter(income: income, spend: spend),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(L.of(context).t('Net'), style: T.kicker),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              rs(net),
              style: T.num26.copyWith(color: net < 0 ? T.moneyOut : T.moneyIn),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.income, required this.spend});

  final num income;
  final num spend;

  @override
  void paint(Canvas canvas, Size size) {
    final total = income + spend;
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 16;
    final rect = Rect.fromCircle(center: centre, radius: radius);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..color = T.n200;
    canvas.drawCircle(centre, radius, track);

    if (total <= 0) return;

    // Start at the top and go clockwise, which is how a pie is read.
    const start = -math.pi / 2;
    final inSweep = (income / total) * 2 * math.pi;

    final inPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.butt
      ..color = T.moneyIn;
    final outPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.butt
      ..color = T.moneyOut;

    canvas.drawArc(rect, start, inSweep, false, inPaint);
    canvas.drawArc(
      rect,
      start + inSweep,
      2 * math.pi - inSweep,
      false,
      outPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.income != income || old.spend != spend;
}

/// What the co-founders have put into the farm, and what that makes their
/// share. All time, not this stretch — capital does not belong to a period.
/// The farm from the day it started: what went in, what it sold, what it
/// spent, what is left.
///
/// Six figures, in the order the question is usually asked. Every one of them
/// counts every period — including a period that is sealed and still waiting
/// on the co-founders, whose trading happened whatever is being decided about
/// the profit.
class _SinceDayOne extends StatelessWidget {
  const _SinceDayOne({required this.store});

  final FarmStore store;

  /// The ledger, filtered to what this tile counted.
  ///
  /// Every figure on this card is read back out of closed periods' own
  /// frozen totals rather than off a list, so a sheet of entries could not
  /// be made to add up to it. The honest door is the ledger itself,
  /// already filtered — the whole list, not a copy of part of it.
  void _list(BuildContext context, AccountsFilter filter) {
    final store = context.read<FarmStore>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider<FarmStore>.value(
          value: store,
          child: AccountsScreen(initialFilter: filter),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final money = store.money;
    final profit = store.lifetimeProfit;

    return Column(
      children: [
        HeroCard(
          label: l.t('Made since day one'),
          value: rs(profit),
          gradient: T.washOf(profit < 0 ? T.moneyOut : T.moneyIn),
          note: l.t3(
            '%s sold, %s spent on running the farm',
            rs(store.lifetimeSales),
            rs(store.lifetimeRunningCosts),
          ),
          trailing: Tag(l.t('All time')),
        ),
        const SizedBox(height: T.gap),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l.t('Put in'),
                value: rs(money.capital),
                tone: T.accent700,
                note: l.t('by the co-founders'),
              ),
            ),
            const SizedBox(width: T.gap),
            Expanded(
              child: StatTile(
                label: l.t('Sold'),
                value: rs(store.lifetimeSales),
                tone: T.moneyIn,
                onTap: () => _list(context, AccountsFilter.sales),
              ),
            ),
          ],
        ),
        const SizedBox(height: T.gap),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l.t('Spent'),
                value: rs(store.lifetimeRunningCosts),
                tone: T.moneyOut,
                note: l.t('feed, salaries, bills'),
                onTap: () => _list(context, AccountsFilter.running),
              ),
            ),
            const SizedBox(width: T.gap),
            Expanded(
              child: StatTile(
                label: l.t('Owns'),
                value: rs(money.assets),
                tone: const Color(0xFF6544B0),
                note: l.t('cattle & equipment'),
                onTap: () => _list(context, AccountsFilter.assets),
              ),
            ),
          ],
        ),
        const SizedBox(height: T.gap),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l.t('Cash now'),
                value: rs(money.cash),
                tone: T.moneyIn,
                onTap: () => _list(context, AccountsFilter.received),
              ),
            ),
            const SizedBox(width: T.gap),
            Expanded(
              child: StatTile(
                label: l.t('To receive'),
                value: rs(money.receivable),
                tone: T.moneyGet,
                onTap: () => _list(context, AccountsFilter.receivable),
              ),
            ),
          ],
        ),

        // What will never come back, on a line of its own.
        //
        // A sale the customer is never going to pay for, an animal off the
        // books, an advance a man walked away owing. Spread through the
        // running total it is a cost nobody looks at twice — and this is
        // the one worth looking at, because it is the price of who the
        // farm trusts. Shown only once there is some: a tile reading
        // nothing teaches nobody anything.
        if (store.lostForGood > 0) ...[
          const SizedBox(height: T.gap),
          StatTile(
            label: l.t('Given up on'),
            value: rs(store.lostForGood),
            tone: T.alert,
            note: l.t('never coming back'),
          ),
        ],

        const SizedBox(height: T.gap),
        // Put where every co-founder can reach it, not only the master.
        BalanceCheck(money: money),
      ],
    );
  }
}

/// Every period the farm has settled, one line each — the month-by-month
/// answer to "how did we do".
class _PeriodByPeriod extends StatelessWidget {
  const _PeriodByPeriod({required this.store});

  final FarmStore store;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final settled = store.settledPeriods;
    final open = store.month;
    final books = store.books;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t('Period by period')),
          const SizedBox(height: 4),
          Text(
            l.t('Newest first. The open one is still running.'),
            style: T.meta,
          ),
          const SizedBox(height: 12),

          _PeriodLine(
            label: periodLabel(open),
            state: l.t('open'),
            sales: books.sales,
            costs: books.costs,
            profit: books.profit,
            shared: null,
          ),

          for (final p in settled) ...[
            const Divider(height: 18),
            _PeriodLine(
              label: periodLabel(p),
              state: p.isSealed ? l.t('waiting') : l.t('closed'),
              sales: p.sales ?? 0,
              // Not purchases plus expenses less assets: that drops a rent
              // paid straight out as a payment, and then the three figures on
              // this one line do not add up to each other.
              costs: p.runningCosts,
              profit: p.profit ?? 0,
              shared: p.isClosed ? (p.profitShared ?? 0) : null,
            ),
          ],

          if (settled.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l.t('No period has been settled yet — this is the first one.'),
              style: T.meta,
            ),
          ],
        ],
      ),
    );
  }
}

class _PeriodLine extends StatelessWidget {
  const _PeriodLine({
    required this.label,
    required this.state,
    required this.sales,
    required this.costs,
    required this.profit,
    required this.shared,
  });

  final String label;
  final String state;
  final num sales;
  final num costs;
  final num profit;

  /// What was actually handed to the co-founders. Null while the period is
  /// still running or still being decided.
  final num? shared;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: T.cardTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Tag(
              state,
              tone: state == l.t('closed') ? TagTone.good : TagTone.warn,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _Cell(label: l.t('Sold'), value: sales, tone: T.moneyIn),
            _Cell(label: l.t('Spent'), value: costs, tone: T.moneyOut),
            _Cell(
              label: l.t('Profit'),
              value: profit,
              tone: profit < 0 ? T.moneyOut : T.moneyIn,
            ),
          ],
        ),
        if (shared != null && shared! > 0) ...[
          const SizedBox(height: 4),
          Text(l.t2('%s went to the co-founders', rs(shared!)), style: T.meta),
        ],
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.label, required this.value, required this.tone});

  final String label;
  final num value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: T.kicker.copyWith(fontSize: 10)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(rs(value), style: T.bodyMid.copyWith(color: tone)),
        ),
      ],
    ),
  );
}

/// The milk trade: the herd's own litres, the litres bought off another
/// farm, and what the difference between the two rates came to.
///
/// The farm asked the question this answers — "we buy milk in at a hundred
/// and eighty and sell it on at two hundred, how do we see that separately"
/// — and until now the two ran through the same totals, so the month read as
/// though the buffaloes had produced everything that left the gate.
///
/// The card changes shape depending on whether any milk was bought in. On a
/// farm selling only its own there is no trade to report and no margin to
/// quote, so it shows the day's split and stops.
class _MilkCard extends StatelessWidget {
  const _MilkCard({required this.book});

  final MilkBook book;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (book.isEmpty) return const SizedBox.shrink();

    final bought = book.boughtRate;
    final sold = book.soldRate;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t('Milk')),
          const SizedBox(height: 10),

          _Litres(
            label: l.t('Sold'),
            litres: book.soldLitres,
            note: sold == null
                ? null
                : l.t2('at Rs %s a litre on average', sold.round()),
            tone: T.moneyIn,
          ),
          if (book.trades) ...[
            _Litres(
              label: l.t('Bought in from another farm'),
              litres: book.boughtLitres,
              note: bought == null
                  ? null
                  : l.t2('at Rs %s a litre on average', bought.round()),
              tone: T.moneyOut,
            ),
            _Litres(
              label: l.t('Our own herd'),
              litres: book.ownLitres,
              note: book.ownLitres < 0
                  ? l.t('more was bought in than went out — check the entries')
                  : null,
              tone: book.ownLitres < 0 ? T.alert : T.accent700,
              strong: true,
            ),
          ],

          const Divider(height: 18),

          // The day split. Shown on every farm, because it is the question
          // the milking answers, and the unsaid litres are shown too rather
          // than folded into one of the halves.
          Row(
            children: [
              Expanded(
                child: _Half(
                  label: l.t('Morning'),
                  litres: book.morningLitres,
                  tone: T.moneyGet,
                ),
              ),
              const SizedBox(width: T.gap),
              Expanded(
                child: _Half(
                  label: l.t('Evening'),
                  litres: book.eveningLitres,
                  tone: T.accent700,
                ),
              ),
            ],
          ),
          if (book.unsaidLitres > 0) ...[
            const SizedBox(height: 8),
            Text(
              l.t2(
                '%s L was entered before the app asked which milking. Those '
                'litres are in the totals above but in neither half.',
                qty(book.unsaidLitres),
              ),
              style: T.meta,
            ),
          ],

          if (book.trades) ...[
            const Divider(height: 18),
            TotalRow(
              label: l.t('Milk sold'),
              value: book.soldPk,
              tone: T.moneyIn,
            ),
            TotalRow(
              label: l.t('Paid for milk bought in'),
              value: book.boughtPk,
              tone: T.moneyOut,
            ),
            const Divider(height: 14),
            TotalRow(
              label: l.t('Left on the milk'),
              value: book.marginPk,
              tone: book.marginPk < 0 ? T.moneyOut : T.moneyIn,
              strong: true,
            ),
            const SizedBox(height: 6),
            Text(
              l.t(
                'What the milk itself left, before feed, salaries and '
                'everything else the farm spends.',
              ),
              style: T.meta,
            ),
          ],
        ],
      ),
    );
  }
}

/// A line of litres with its rate underneath.
class _Litres extends StatelessWidget {
  const _Litres({
    required this.label,
    required this.litres,
    required this.tone,
    this.note,
    this.strong = false,
  });

  final String label;
  final num litres;
  final Color tone;
  final String? note;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: strong ? T.cardTitle : T.body),
              if (note != null) Text(note!, style: T.meta),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${qty(litres)} L',
          style: (strong ? T.num22 : T.bodyMid).copyWith(color: tone),
        ),
      ],
    ),
  );
}

/// One half of the day.
class _Half extends StatelessWidget {
  const _Half({required this.label, required this.litres, required this.tone});

  final String label;
  final num litres;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 11, 10),
    decoration: BoxDecoration(
      color: tone.withValues(alpha: T.isDark ? 0.16 : 0.09),
      borderRadius: BorderRadius.circular(T.radiusSm),
      border: Border.all(color: tone.withValues(alpha: 0.28)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: T.kicker),
        const SizedBox(height: 3),
        Text('${qty(litres)} L', style: T.num22.copyWith(color: tone)),
      ],
    ),
  );
}
