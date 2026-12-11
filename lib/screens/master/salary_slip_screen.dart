import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/employee_repo.dart';
import '../../state/farm_store.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ui.dart';
import '../shared/statement_screen.dart';
import 'wage_change_sheet.dart';

/// One man's wage, a month at a time.
///
/// The farm asked for this and the reason is the whole of it: a wage goes
/// out in pieces — five thousand on the 5th, ten on the 28th, the rest in
/// the first week of the next month — and a slip that shows one total
/// answers no question anybody has. Whoever is paying wants to know which
/// month is short. The man being paid wants to know the same thing about a
/// different month. Both are reading for a month that does not add up, and
/// neither of them can find it in a total.
///
/// So every month he has worked is on this page with its own figures, the
/// pieces under it with the day each went out, and the total at the foot
/// for the one question a total does answer: what has this man cost us.
class SalarySlipScreen extends StatefulWidget {
  const SalarySlipScreen({super.key, required this.who});

  final Employee who;

  @override
  State<SalarySlipScreen> createState() => _SalarySlipScreenState();
}

class _SalarySlipScreenState extends State<SalarySlipScreen> {
  /// The man as he stands now, not as he stood when this page opened.
  ///
  /// The page was handed a record and read it once. Then somebody wrote a
  /// wage change down from this very page and nothing on it moved — the
  /// figure had gone to Firestore and the page was still reading the copy
  /// it came in with. Whoever did it had no way to tell a write that
  /// worked from one that did not, which on a wage is the worst thing a
  /// page can do. So the page watches the record instead of holding it.
  late Employee _e;
  StreamSubscription<List<Employee>>? _sub;

  @override
  void initState() {
    super.initState();
    _e = widget.who;
    _sub = EmployeeRepo.watch().listen((all) {
      for (final x in all) {
        if (x.id == widget.who.id) {
          if (mounted) setState(() => _e = x);
          return;
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  /// Takes a wage change back off.
  ///
  /// Here because a wage change is dated, and a date typed wrong moves a
  /// month that was already settled. Without this the only way back was
  /// to write another change on top of the mistake, which leaves both of
  /// them on the record and the months between them paid by the day.
  Future<void> _changeOff(WageFrom w) async {
    final l = L.read(context);
    final ok = await confirm(
      context,
      title: l.t('Take this change off?'),
      body: l.t3(
        'The change dated %s, of %s a month, comes off his record. The '
        'months it was moving go back to the wage that was in force before '
        'it. Nothing that has been paid to him is touched.',
        fmtDateFull(w.from),
        rs(w.monthly),
      ),
      confirmLabel: l.t('Take it off'),
    );
    if (!ok || !mounted) return;
    try {
      await EmployeeRepo.wageChangeOff(
        context.read<Session>().actor,
        _e,
        from: w.from,
      );
      if (mounted) toast(context, l.t('Taken off'));
    } catch (err) {
      if (mounted) toast(context, '$err');
    }
  }

  /// Which month is opened out to show its pieces.
  ///
  /// One at a time, and the latest open to begin with: the page is read
  /// top down and the month just gone is the one being asked about.
  String? _open;
  bool _seeded = false;

  /// Months with nothing against them, hidden or shown.
  ///
  /// Shown by default, because a month with nothing paid is the most
  /// important line on this page. The switch is for a man two years in
  /// whose early months are all settled and all alike.
  bool _onlyUnpaid = false;

  void _ledger() {
    final store = context.read<FarmStore>();
    final session = context.read<Session>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider<FarmStore>.value(value: store),
            ChangeNotifierProvider<Session>.value(value: session),
          ],
          child: StatementScreen(party: _e.name, title: 'Every entry'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final e = _e;
    final store = context.watch<FarmStore>();

    final months = wageMonthsFor(store.ledger, e, upTo: DateTime.now());
    final sum = wageTotals(months);
    final short = months.where((m) => m.left > 0).toList();

    if (!_seeded && months.isNotEmpty) {
      _seeded = true;
      _open = months.first.key;
    }

    final shown = _onlyUnpaid ? short : months;

    return FarmScaffold(
      title: l.t('Salary slip'),
      showBack: true,
      body: PageBody(
        children: [
          // What the man has earned since the day he started, and what of
          // it is still with the farm. The second figure is the one the
          // page exists for.
          HeroCard(
            label: l.t2('%s · earned since joining', e.name),
            value: rs(sum.due),
            gradient: T.washOf(sum.left > 0 ? T.moneyDue : T.moneyOut),
            note: sum.left > 0
                ? l.t3('%s paid · %s still owed', rs(sum.paid), rs(sum.left))
                : l.t2('%s paid · nothing owed', rs(sum.paid)),
          ),
          const SizedBox(height: T.pad),

          // The wage on record, so the months below can be read against it.
          RegCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(
                  label: l.t('A month'),
                  value: rs(e.monthly),
                  strong: true,
                ),
                if (e.allowance > 0)
                  _Line(
                    label: e.allowanceFor.trim().isEmpty
                        ? l.t2('%s of it is allowance', rs(e.allowance))
                        : l.t3(
                            '%s of it is allowance (%s)',
                            rs(e.allowance),
                            e.allowanceFor.trim(),
                          ),
                    value: '',
                    meta: true,
                  ),
                _Line(
                  label: e.isWorking
                      ? l.t2('Since %s', fmtDateFull(e.joinedOn))
                      : l.t3(
                          '%s to %s',
                          fmtDateFull(e.joinedOn),
                          fmtDateFull(e.leftOn!),
                        ),
                  value: l.t2(
                    months.length == 1 ? '%s month' : '%s months',
                    '${months.length}',
                  ),
                  meta: true,
                ),

                // Every time his pay changed, with the day it changed
                // from. Kept on the page because a figure that moves is
                // the figure somebody will come back and argue about,
                // and the months above are worked out at these and not
                // at the one above them.
                if (e.changesInOrder.isNotEmpty) ...[
                  const Divider(height: 18),
                  for (final w in e.changesInOrder)
                    InkWell(
                      onTap: context.watch<Session>().canWrite
                          ? () => _changeOff(w)
                          : null,
                      child: _Line(
                        label: w.why.trim().isEmpty
                            ? l.t2('From %s', fmtDateFull(w.from))
                            : l.t3(
                                'From %s — %s',
                                fmtDateFull(w.from),
                                w.why.trim(),
                              ),
                        value: rs(w.monthly),
                        meta: true,
                      ),
                    ),
                  if (context.watch<Session>().canWrite)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        l.t('Dated wrong? Tap the line to take it off.'),
                        style: T.meta.copyWith(color: T.n600),
                      ),
                    ),
                ],
              ],
            ),
          ),

          // Writing a change down, from this page rather than from his
          // record. It belongs beside the months it moves.
          if (context.watch<Session>().canWrite) ...[
            const SizedBox(height: 10),
            GhostButton(
              label: l.t('His pay changed'),
              icon: Icons.trending_up,
              compact: true,
              onPressed: () => showWageChange(context, e),
            ),
          ],

          // The months that are short, named. The farm reads this page to
          // find them, so the page says which they are rather than making
          // somebody scroll for them.
          if (short.isNotEmpty) ...[
            const SizedBox(height: T.gap),
            RegCard(
              wash: T.washOf(T.moneyDue).colors.first,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule, size: 15, color: T.moneyDue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l.t2(
                            short.length == 1
                                ? '%s month is short'
                                : '%s months are short',
                            '${short.length}',
                          ),
                          style: T.bodyMid.copyWith(color: T.moneyDue),
                        ),
                      ),
                      Text(
                        rs(sum.left),
                        style: T.num22.copyWith(color: T.moneyDue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    short.map((m) => monthShort(m.key)).join(' · '),
                    style: T.meta,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: T.gap),

          if (short.isNotEmpty)
            SwitchRow(
              title: l.t('Only the months that are short'),
              note: l.t('Hide the months that are settled'),
              value: _onlyUnpaid,
              onChanged: (v) => setState(() => _onlyUnpaid = v),
            ),

          if (months.isEmpty)
            RegCard(
              child: Text(l.t('Nothing on his wage yet.'), style: T.body),
            ),

          for (final m in shown) ...[
            const SizedBox(height: T.gap),
            _MonthCard(
              month: m,
              open: _open == m.key,
              onTap: () =>
                  setState(() => _open = _open == m.key ? null : m.key),
            ),
          ],

          // The total, which is the other half of what the farm asked for.
          // Added up off the same months listed above, so the foot of the
          // page cannot disagree with the lines on it.
          if (months.isNotEmpty) ...[
            const SizedBox(height: T.gap),
            RegCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(l.t('Everything, from the day he started')),
                  const SizedBox(height: 6),
                  _Line(
                    label: l.t2(
                      months.length == 1
                          ? 'Earned over %s month'
                          : 'Earned over %s months',
                      '${months.length}',
                    ),
                    value: rs(sum.due),
                  ),
                  _Line(label: l.t('Paid'), value: rs(sum.paid)),
                  if (sum.advanceOff > 0) ...[
                    _Line(
                      label: l.t('Of that, taken back off advances'),
                      value: rs(sum.advanceOff),
                      meta: true,
                    ),
                    _Line(
                      label: l.t('In his hand'),
                      value: rs(sum.inHand),
                      meta: true,
                    ),
                  ],
                  const Divider(height: 14),
                  _Line(
                    label: sum.left > 0
                        ? l.t('Still owed')
                        : l.t('Nothing owed'),
                    value: rs(sum.left),
                    strong: true,
                    tone: sum.left > 0 ? T.moneyDue : T.moneyIn,
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: T.gap),
          GhostButton(
            label: l.t('Every entry on his name'),
            icon: Icons.receipt_long_outlined,
            onPressed: _ledger,
          ),
          const SizedBox(height: 4),
          Text(
            l.t(
              'Advances, loans and anything else — the whole ledger, '
              'not just his wage',
            ),
            style: T.meta,
          ),
        ],
      ),
    );
  }
}

/// One month, and what went out against it.
class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.month,
    required this.open,
    required this.onTap,
  });

  final WageMonth month;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final m = month;

    final tone = m.untouched
        ? T.moneyDue
        : m.left > 0
        ? T.moneyDue
        : T.moneyIn;

    return RegCard(
      stripe: tone,
      onTap: m.opens ? onTap : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(monthName(m.key), style: T.cardTitle)),
              Text(rs(m.paid), style: T.num22.copyWith(color: tone)),
            ],
          ),

          // The days the name covers, written out.
          //
          // A man taken on the 20th is paid 20 October to 19 November and
          // the farm calls that run November. Reading "November" alone,
          // two people can mean two different stretches of days and both
          // think they agree — which is the argument this whole page is
          // here to end before it starts.
          Text(
            l.t3('%s to %s', fmtDateFull(m.from), fmtDateFull(m.to)),
            style: T.meta.copyWith(color: T.n600),
          ),
          const SizedBox(height: 2),

          // What the month was worth and what is left of it. A part month
          // says so, because a figure short of his wage with no reason
          // beside it reads as a mistake.
          Text(
            m.running
                ? l.t3(
                    '%s so far · the month is not finished, a whole one is %s',
                    rs(m.due),
                    rs(m.fullMonth),
                  )
                : m.partMonth
                ? l.t3(
                    '%s due · he was here part of the month, not the %s of a full one',
                    rs(m.due),
                    rs(m.fullMonth),
                  )
                : l.t2('%s due', rs(m.due)),
            style: T.meta,
          ),

          const SizedBox(height: 7),

          if (m.untouched)
            Row(
              children: [
                Icon(Icons.remove_circle_outline, size: 14, color: T.moneyDue),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    l.t('Nothing paid against this month'),
                    style: T.meta.copyWith(color: T.moneyDue),
                  ),
                ),
                Text(rs(m.left), style: T.bodyMid.copyWith(color: T.moneyDue)),
              ],
            )
          else ...[
            Row(
              children: [
                Icon(
                  m.settled ? Icons.check_circle_outline : Icons.schedule,
                  size: 14,
                  color: tone,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    m.settled
                        ? l.t2(
                            m.pieces == 1
                                ? 'Paid in full · %s payment'
                                : 'Paid in full · %s payments',
                            '${m.pieces}',
                          )
                        : l.t3(
                            m.pieces == 1
                                ? '%s payment · %s still owed'
                                : '%s payments · %s still owed',
                            '${m.pieces}',
                            rs(m.left),
                          ),
                    style: T.meta.copyWith(color: tone),
                  ),
                ),
                Icon(
                  open ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: T.n600,
                ),
              ],
            ),

            if (m.over > 0) ...[
              const SizedBox(height: 4),
              Text(
                l.t2('%s more than the month was worth', rs(m.over)),
                style: T.meta.copyWith(color: T.moneyDue),
              ),
            ],

            // The pieces. This is the thing the farm asked for: a wage
            // handed over in parts, every part with the day it went out.
            if (open) ...[
              const Divider(height: 14),
              for (final p in m.parts) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 62,
                        child: Text(fmtDate(p.date), style: T.meta),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (p.handOverLine.isNotEmpty)
                              Text(p.handOverLine, style: T.meta),
                            if (p.note.trim().isNotEmpty)
                              Text(p.note.trim(), style: T.meta),
                            if (!p.carriesItsMonth)
                              Text(
                                l.t('found by its date'),
                                style: T.meta.copyWith(color: T.n600),
                              ),
                            if (p.enteredBy.trim().isNotEmpty)
                              Text(
                                l.t2('entered by %s', p.enteredBy.trim()),
                                style: T.meta.copyWith(color: T.n600),
                              ),
                          ],
                        ),
                      ),
                      Text(rs(p.amount), style: T.bodyMid),
                    ],
                  ),
                ),
              ],
              // Money tagged to a month none of his runs is named
              // after, shown here rather than counted in.
              //
              // His runs are named by the month they end in, so a man
              // taken on the 20th of October has no October — and a wage
              // marked "October" before the page read him this way would
              // have left the page altogether. Counting it into this run
              // instead would be the app deciding where another man's
              // money goes. So it is shown, with the month it was tagged
              // to, for somebody to put right.
              if (m.strays.isNotEmpty) ...[
                const Divider(height: 14),
                Text(
                  l.t('Marked for a month he has none of'),
                  style: T.meta.copyWith(color: T.moneyDue),
                ),
                const SizedBox(height: 4),
                for (final p in m.strays)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 62,
                          child: Text(fmtDate(p.date), style: T.meta),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (p.handOverLine.isNotEmpty)
                                Text(p.handOverLine, style: T.meta),
                              Text(
                                l.t2(
                                  'marked for %s — not counted here',
                                  monthName(p.taggedTo ?? ''),
                                ),
                                style: T.meta.copyWith(color: T.moneyDue),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          rs(p.amount),
                          style: T.bodyMid.copyWith(color: T.moneyDue),
                        ),
                      ],
                    ),
                  ),
              ],
              if (m.advanceOff > 0) ...[
                const Divider(height: 10),
                _Line(
                  label: l.t('Taken back off his advance'),
                  value: rs(m.advanceOff),
                  meta: true,
                ),
                _Line(
                  label: l.t('In his hand'),
                  value: rs(m.inHand),
                  meta: true,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }
}

/// A label with a figure at the end of it.
class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    this.strong = false,
    this.meta = false,
    this.tone,
  });

  final String label;
  final String value;
  final bool strong;
  final bool meta;
  final Color? tone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: meta
                ? T.meta
                : strong
                ? T.bodyMid
                : T.body,
          ),
        ),
        if (value.isNotEmpty)
          Text(
            value,
            style:
                (meta
                        ? T.meta
                        : strong
                        ? T.num22
                        : T.bodyMid)
                    .copyWith(color: tone),
          ),
      ],
    ),
  );
}
