import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/log_service.dart';
import '../../services/partner_farm_repo.dart';
import 'partner_farm_backfill_screen.dart';
import '../../state/farm_store.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/ui.dart';

/// The other farm's account.
///
/// Char Yar sells Samad's milk to the same buyers, buys his cattle's feed out
/// of its own account, and carries half the advance on the place the two of
/// them took together. Money runs both ways and nothing is settled until
/// somebody adds it up.
///
/// Before this screen that sum lived nowhere. His milk money sat in a column
/// of a spreadsheet and in no book; the feed Char Yar paid for his cattle
/// survived as a sentence inside the note of one entry — "Total 42900 paid,
/// 13200 char yaar, 29700 samad" — which no total anywhere could read. A
/// figure written where it cannot be added up is one the farm is trusting
/// somebody to remember.
class PartnerFarmScreen extends StatefulWidget {
  const PartnerFarmScreen({super.key});

  @override
  State<PartnerFarmScreen> createState() => _PartnerFarmScreenState();
}

class _PartnerFarmScreenState extends State<PartnerFarmScreen> {
  /// Which side of the account is being read: what the farm owes him,
  /// what he owes the farm, or the whole of it.
  ///
  /// Null is both, which is how the page opens. Named and worked the same
  /// way as the tabs on the accounts page, because the farm asked for the
  /// two to look alike and gave the reason itself: a team that has learned
  /// one layout has not learned two.
  FarmSide? _side;

  /// Narrowed to one ten-day run, or null for all of them.
  String? _run;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final session = context.watch<Session>();
    final name = session.settings.partnerFarmName;

    return Scaffold(
      backgroundColor: T.bg,
      appBar: AppBar(
        title: Text(name),
        actions: [
          // The two months that ran on the spreadsheet, brought in.
          // Behind an icon rather than on the page, because it is a
          // one-time thing and a button that writes sixty-nine lines
          // does not belong under the farm's thumb every day.
          if (session.canWrite)
            IconButton(
              icon: const Icon(Icons.upload_file_outlined),
              tooltip: l.t('Bring in what the Sheet already had'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PartnerFarmBackfillScreen(),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: session.canWrite
          ? FloatingActionButton.extended(
              onPressed: () => _add(context, name),
              icon: const Icon(Icons.add),
              label: Text(l.t('Put an entry in')),
            )
          : null,
      body: StreamBuilder<List<FarmEntry>>(
        stream: PartnerFarmRepo.watch(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(T.gap),
              child: EmptyNote(
                l.t2('Could not read the account. %s', snap.error ?? ''),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Which runs the buyers have settled, read off the farm's own
          // books — see [settledRunsIn]. Without it his milk all reads as
          // money the farm is holding, when half of it is still with a
          // buyer who has not paid.
          final account = FarmAccount(
            name,
            snap.data!,
            settledRuns: settledRunsIn(context.watch<FarmStore>().ledger),
          );

          // What each chip leaves. The side first, because the run chips
          // are built from what the side left: a run the chosen side has
          // nothing in is not a run worth offering.
          final sided = _side == null
              ? account.entries
              : account.entries.where((e) => e.side == _side).toList();
          final shown = _run == null
              ? sided
              : sided.where((e) => runIdOf(e.date) == _run).toList();
          return ListView(
            padding: const EdgeInsets.all(T.gap),
            children: [
              _Balance(account: account),
              const SizedBox(height: T.gap),

              // The two sides beside each other, before anything else.
              // What a settlement comes to is the hero above; what the
              // account is made of is this.
              _InOut(account: account),
              const SizedBox(height: T.gap),

              // His milk from both ends, in the farm's own words.
              if (account.milkSold > 0) ...[
                _BothEnds(account: account),
                const SizedBox(height: T.gap),
              ],

              // Settling up, which is the only thing on this page that
              // moves the farm's cash. Every other line is a fact about
              // what the two farms owe each other; these two are rupees
              // changing hands, so they write a row in the farm's books
              // as well as a line here.
              if (session.canWrite && account.balance != 0)
                _SettleUp(account: account),

              if (account.breakdown.isNotEmpty) ...[
                _Breakdown(account: account),
                const SizedBox(height: T.gap),
              ],
              // The same chips, in the same order, as the accounts page
              // narrowed to one name. Which side of the account, then
              // which ten days — and the list and every figure under
              // them follow both.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: PillChip(
                        label: l.t('All'),
                        tone: T.accent600,
                        selected: _side == null,
                        onTap: () => setState(() => _side = null),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: PillChip(
                        label: l.t('To pay him'),
                        tone: T.moneyDue,
                        selected: _side == FarmSide.weOweHim,
                        onTap: () => setState(() => _side = FarmSide.weOweHim),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 7),
                      child: PillChip(
                        label: l.t('To take back'),
                        tone: T.moneyGet,
                        selected: _side == FarmSide.heOwesUs,
                        onTap: () => setState(() => _side = FarmSide.heOwesUs),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Which ten days. Offered from the runs the account
              // actually has, newest first.
              Builder(
                builder: (context) {
                  final ids = {for (final e in sided) runIdOf(e.date)}.toList()
                    ..sort((a, b) => b.compareTo(a));
                  if (ids.length < 2) return const SizedBox.shrink();
                  final show = ids.length > 14 ? ids.sublist(0, 14) : ids;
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
                        for (final id in show)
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
              const SizedBox(height: T.gap),

              SectionTitle(l.t('Every line')),
              if (account.entries.isNotEmpty && shown.isEmpty)
                EmptyNote(
                  l.t('Nothing on this side of the account in these days.'),
                )
              else if (account.entries.isEmpty)
                EmptyNote(
                  l.t2(
                    'Nothing on the account yet. His milk, the feed bought for '
                    'his cattle, his share of the rent — whatever runs between '
                    'the farm and %s goes here, and the balance is worked out '
                    'from it.',
                    name,
                  ),
                )
              else
                // Ten days at a time, each with what it came to.
                //
                // A hundred and twenty days of his milk run down this page
                // as one flat list, and a flat list is read by scrolling
                // until something looks familiar. The farm settles with him
                // in tens — the 1st to the 10th, the 11th to the 20th, the
                // 21st to the end — so that is where the page breaks, and
                // each break prints a figure the farm actually has to pay
                // or collect. A month was the wrong break: it holds three
                // settlements and prints a figure that is none of them.
                for (final run in runsOf(shown)) ...[
                  _RunHead(run: run, name: name),
                  for (final e in run.entries) _Line(entry: e, name: name),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  Future<void> _add(BuildContext context, String name) =>
      showEntrySheet(context, name: name);
}

/// Putting a line in, or putting one right.
Future<void> showEntrySheet(
  BuildContext context, {
  required String name,
  FarmEntry? was,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: T.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(T.radius)),
  ),
  builder: (sheet) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(sheet).viewInsets.bottom),
    child: ChangeNotifierProvider<Session>.value(
      value: context.read<Session>(),
      child: _EntrySheet(name: name, was: was),
    ),
  ),
);

/// Which way the account points, in words before figures.
///
/// "Rs 1,51,790" on its own is the question rather than the answer: the farm
/// has to know whether that is money it is holding or money it is owed, and a
/// minus sign in front of a rupee figure is not how four partners read one.
class _Balance extends StatelessWidget {
  const _Balance({required this.account});

  final FarmAccount account;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final net = account.balance;
    final name = account.name;

    return HeroCard(
      label: net == 0
          ? l.t('All square')
          : net > 0
          ? l.t2('We owe %s', name)
          : l.t2('%s owes us', name),
      value: rs(net.abs()),
      note: l.t3(
        'Owed to him %s · owed by him %s',
        rs(account.weOwe),
        rs(account.heOwes),
      ),
    );
  }
}

/// The two sides of his account, side by side, the way a ledger shows them.
///
/// The hero above prints one figure — what the two farms come to between
/// them — and one figure is what a settlement is, not what an account is.
/// The farm asked for the two halves beside each other, the way its own
/// accounts page shows them: what has to be paid out to him, and what has
/// to be collected back off him. The net below is the two subtracted, and
/// saying which way it points in words means nobody has to work out what a
/// minus sign in front of a rupee figure meant.
class _InOut extends StatelessWidget {
  const _InOut({required this.account});

  final FarmAccount account;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final out = account.weOwe;
    final back = account.heOwes;
    final net = account.balance;
    final name = account.name;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Half(
                  label: l.t('To pay out'),
                  what: l.t('his milk the farm collected for him'),
                  value: rs(out),
                  tone: T.moneyDue,
                ),
              ),
              Container(width: T.hairline, height: 54, color: T.n200),
              const SizedBox(width: 12),
              Expanded(
                child: _Half(
                  label: l.t('To take back'),
                  what: l.t('feed, rent, the advance — what the farm laid out'),
                  value: rs(back),
                  tone: T.moneyGet,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  net == 0
                      ? l.t('The two cancel out — nothing to move either way.')
                      : net > 0
                      ? l.t2('After that, the farm hands %s this much', name)
                      : l.t2('After that, %s hands the farm this much', name),
                  style: T.body,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rs(net.abs()),
                style: T.num22.copyWith(
                  color: net == 0
                      ? T.n600
                      : (net > 0 ? T.moneyDue : T.moneyGet),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One side of the box above.
class _Half extends StatelessWidget {
  const _Half({
    required this.label,
    required this.what,
    required this.value,
    required this.tone,
  });

  final String label;
  final String what;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Kicker(label),
      const SizedBox(height: 4),
      Text(value, style: T.num26.copyWith(color: tone)),
      const SizedBox(height: 2),
      Text(what, style: T.meta.copyWith(color: T.n600)),
    ],
  );
}

/// Settling up: the rupees actually changing hands.
///
/// Everything else on this page is a record of what the two farms owe each
/// other. This is the one thing that moves the farm's cash, so it writes a
/// row in the farm's own books beside the line on his account — and until
/// it existed the account could only ever grow, because the money going to
/// him was nowhere in the books at all.
///
/// Not a cost and not income either way. His milk came out of the month's
/// sales and his feed out of its costs on the day each happened, so this is
/// cash moving and no more than that — see [otherFarmOutCategory].
class _SettleUp extends StatefulWidget {
  const _SettleUp({required this.account});

  final FarmAccount account;

  @override
  State<_SettleUp> createState() => _SettleUpState();
}

class _SettleUpState extends State<_SettleUp> {
  bool _busy = false;

  /// What the whole balance is, as a figure to offer.
  num get _due => widget.account.balance.abs();

  /// True when the farm is the one holding his money.
  bool get _weOwe => widget.account.balance > 0;

  Future<void> _settle() async {
    final l = L.read(context);
    final name = widget.account.name;

    // Read before the box opens, because after it closes this page may be
    // gone and the context with it.
    final actor = context.read<Session>().actor;
    final monthId = context.read<FarmStore>().month.id;

    final typed = await askForMoney(
      context,
      title: _weOwe
          ? l.t2('Hand money to %s', name)
          : l.t2('Take money from %s', name),
      note: _weOwe
          ? l.t2(
              'The whole of it is %s. Hand over less and the rest stays on '
              'his account.',
              rs(_due),
            )
          : l.t2(
              'He owes %s. Take less and the rest stays on his account.',
              rs(_due),
            ),
      starting: _due,
    );
    if (typed == null || typed <= 0) return;

    setState(() => _busy = true);
    try {
      await PartnerFarmRepo.settle(
        actor,
        monthId: monthId,
        name: name,
        amount: typed,
        handingOver: _weOwe,
      );
      if (!mounted) return;
      toast(
        context,
        _weOwe
            ? l.t3('%s handed to %s', rs(typed), name)
            : l.t3('%s taken from %s', rs(typed), name),
      );
    } catch (e) {
      if (mounted) toast(context, l.t2('Could not settle it. %s', e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: T.gap),
      child: RegCard(
        stripe: _weOwe ? T.moneyOut : T.moneyIn,
        wash: _weOwe ? T.moneyOutWash : T.moneyInWash,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _weOwe
                  ? l.t(
                      'Hand over what the farm owes him, and the farm\'s '
                      'cash goes down by it. His milk was already left out '
                      'of the month\'s sales, so this is not counted as a '
                      'cost a second time.',
                    )
                  : l.t(
                      'Take back what he owes, and the farm\'s cash goes '
                      'up by it. His feed was already left out of the '
                      'month\'s costs, so this is not counted as income.',
                    ),
              style: T.body,
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: _weOwe ? l.t('Hand money over') : l.t('Take money back'),
              icon: _weOwe
                  ? Icons.arrow_outward
                  : Icons.arrow_downward_outlined,
              busy: _busy,
              onPressed: _busy ? null : _settle,
            ),
          ],
        ),
      ),
    );
  }
}

/// What the balance is made of.
///
/// So it can be read rather than merely believed. The parts add to the whole —
/// there is a test that says so — which is the difference between a figure the
/// four of them can check and one they have to accept.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.account});

  final FarmAccount account;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t('What it is made of')),
          const SizedBox(height: 8),
          for (final e in account.breakdown.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.t(e.key.label), style: T.body)),
                  Money(e.value.abs(), incoming: e.value >= 0, settled: true),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.entry, required this.name});

  final FarmEntry entry;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final gone = entry.isDeleted;
    final ours = entry.side == FarmSide.heOwesUs;

    return RegCard(
      onTap: () {
        if (context.read<Session>().canWrite) {
          showEntrySheet(context, name: name, was: entry);
        }
      },
      stripe: gone ? null : (ours ? T.moneyOut : T.moneyGet),
      dim: gone,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.t(entry.reason.label),
                  style: T.bodyMid.copyWith(
                    decoration: gone ? TextDecoration.lineThrough : null,
                    color: gone ? T.n600 : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    fmtDate(entry.date),
                    if (entry.buyerName.isNotEmpty) entry.buyerName,
                    entry.byName,
                  ].join(' · '),
                  style: T.meta,
                ),
                if (entry.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(entry.note, style: T.meta),
                ],
                if (gone) ...[
                  const SizedBox(height: 5),
                  Tag(
                    l.t2('taken off by %s', entry.deletedByName ?? '—'),
                    tone: TagTone.warn,
                  ),
                ] else if (!entry.byHand) ...[
                  const SizedBox(height: 5),
                  Tag(l.t('from the books')),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Opacity(
            opacity: gone ? 0.45 : 1,
            child: Money(entry.amount, incoming: !ours, settled: entry.moved),
          ),
        ],
      ),
    );
  }
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({required this.name, this.was});

  final String name;
  final FarmEntry? was;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late final _amount = TextEditingController(
    text: widget.was == null ? '' : qty(widget.was!.amount),
  );
  late final _note = TextEditingController(text: widget.was?.note ?? '');
  late final _buyer = TextEditingController(text: widget.was?.buyerName ?? '');
  late DateTime _on = widget.was?.date ?? DateTime.now();
  late FarmReason _reason = widget.was?.reason ?? FarmReason.feed;
  late FarmSide _side = widget.was?.side ?? FarmReason.feed.usually;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _buyer.dispose();
    super.dispose();
  }

  num? get _typed => num.tryParse(_amount.text.trim());

  bool get _ready => (_typed ?? 0) > 0;

  bool get _editing => widget.was != null;

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _on,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) setState(() => _on = picked);
  }

  Future<void> _save() async {
    final l = L.read(context);
    final actor = Actor.of(context.read<Session>().user!);
    setState(() => _busy = true);
    try {
      if (_editing) {
        await PartnerFarmRepo.correct(
          actor,
          widget.was!,
          date: _on,
          side: _side,
          reason: _reason,
          amount: _typed,
          note: _note.text,
          buyerName: _buyer.text,
        );
      } else {
        await PartnerFarmRepo.add(
          actor,
          date: _on,
          side: _side,
          reason: _reason,
          amount: _typed!,
          note: _note.text,
          buyerName: _buyer.text,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, l.t2('Could not save it. %s', e));
      }
    }
  }

  Future<void> _remove() async {
    final l = L.read(context);
    final ok = await confirm(
      context,
      title: l.t('Take this line off?'),
      body: l.t(
        'It stays on the page with your name against it, and stops counting '
        'towards the balance. Nothing here is ever erased.',
      ),
      confirmLabel: l.t('Take it off'),
    );
    if (!ok || !mounted) return;

    final actor = Actor.of(context.read<Session>().user!);
    setState(() => _busy = true);
    try {
      await PartnerFarmRepo.remove(actor, widget.was!);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, l.t2('Could not take it off. %s', e));
      }
    }
  }

  Future<void> _restore() async {
    final l = L.read(context);
    final actor = Actor.of(context.read<Session>().user!);
    setState(() => _busy = true);
    try {
      await PartnerFarmRepo.restore(actor, widget.was!);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, l.t2('Could not put it back. %s', e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final isMaster = context.watch<Session>().role == Role.master;
    final gone = widget.was?.isDeleted == true;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(T.gap),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _editing ? l.t('This line') : l.t('A line on the account'),
                style: T.screenTitle,
              ),
              const SizedBox(height: T.gap),

              Picker<FarmReason>(
                label: l.t('What it is for'),
                value: _reason,
                items: [for (final r in FarmReason.values) (r, l.t(r.label))],
                onChanged: (r) => setState(() {
                  _reason = r;
                  // The side follows the reason only while nobody has said
                  // otherwise, and only on a new line. On a line being put
                  // right, the side on it was somebody's decision.
                  if (!_editing) _side = r.usually;
                }),
              ),
              const SizedBox(height: T.gap),

              Segmented<FarmSide>(
                value: _side,
                options: [
                  (FarmSide.heOwesUs, l.t2('%s owes us', widget.name)),
                  (FarmSide.weOweHim, l.t2('We owe %s', widget.name)),
                ],
                onChanged: (v) => setState(() => _side = v),
              ),
              const SizedBox(height: T.gap),

              Field(
                label: l.t('How much'),
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: T.gap),

              GhostButton(
                label: fmtDateFull(_on),
                icon: Icons.event,
                onPressed: _busy ? null : _pickDay,
              ),
              const SizedBox(height: T.gap),

              Field(
                label: l.t('Which buyer, if it is milk money'),
                controller: _buyer,
                hint: l.t('leave this empty if it is not'),
              ),
              const SizedBox(height: T.gap),

              Field(
                label: l.t('Note'),
                controller: _note,
                hint: l.t('what the two of you agreed'),
              ),
              const SizedBox(height: T.gap),

              if (_editing && !widget.was!.byHand) ...[
                RegCard(
                  stripe: T.moneyDue,
                  wash: T.moneyDueWash,
                  child: Text(
                    l.t(
                      'This line came out of the books. It was written from an '
                      'entry the farm made, so changing it here leaves the two '
                      'disagreeing — put the entry right instead, unless you '
                      'mean to overrule it.',
                    ),
                    style: T.body,
                  ),
                ),
                const SizedBox(height: T.gap),
              ],

              PrimaryButton(
                label: _editing ? l.t('Save the change') : l.t('Put it in'),
                onPressed: _ready && !_busy ? _save : null,
                busy: _busy,
              ),

              if (_editing && isMaster) ...[
                const SizedBox(height: 8),
                GhostButton(
                  label: gone ? l.t('Put it back') : l.t('Take it off'),
                  icon: gone ? Icons.undo : Icons.delete_outline,
                  danger: !gone,
                  onPressed: _busy ? null : (gone ? _restore : _remove),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One month of his account, and what it came to.
/// A ten-day run of his account, the way the khaata is settled.
///
/// The farm settles with him in tens — the 1st to the 10th, the 11th to
/// the 20th, the 21st to whatever the month ends on — and that is how it
/// reads the account back. A month was the wrong break: it holds three
/// settlements, so the one figure a month printed was a figure the farm
/// never has to pay or collect.
class FarmRun {
  const FarmRun({required this.id, required this.entries});

  /// '2026-11-1' for the first ten days of November, '-2' for the second,
  /// '-3' for the last. Padded, so sorting the string sorts the dates.
  final String id;
  final List<FarmEntry> entries;

  /// Which third of the month this is: 1, 2 or 3.
  int get part => int.parse(id.split('-').last);

  int get year => int.parse(id.split('-')[0]);
  int get month => int.parse(id.split('-')[1]);

  /// The first day the run covers, and the last. Worked out beside every
  /// other date helper, so the break is written once in the app.
  DateTime get from => runFrom(id);
  DateTime get to => runTo(id);

  num get weOwe => entries
      .where((e) => !e.isDeleted && e.side == FarmSide.weOweHim)
      .fold<num>(0, (a, e) => a + e.amount);

  num get heOwes => entries
      .where((e) => !e.isDeleted && e.side == FarmSide.heOwesUs)
      .fold<num>(0, (a, e) => a + e.amount);

  /// What the run moved the account by, one way or the other.
  num get net => weOwe - heOwes;
}

/// His account broken into ten-day runs, newest first, each run's own
/// lines left in the order the account already had them.
List<FarmRun> runsOf(List<FarmEntry> entries) {
  final by = <String, List<FarmEntry>>{};
  for (final e in entries) {
    (by[runIdOf(e.date)] ??= []).add(e);
  }
  final ids = by.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final id in ids) FarmRun(id: id, entries: by[id]!)];
}

/// A run's dates, and what it did to the account.
class _RunHead extends StatelessWidget {
  const _RunHead({required this.run, required this.name});

  final FarmRun run;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final net = run.net;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Two numbers, a dash and a month name. Nothing here is
                // a word, so nothing here goes through the words table:
                // the month name arrives already in the reader's own
                // language and the days are digits in every one of them.
                Text(runLabel(run.id), style: T.title),
                Text(
                  l.t3('his %s · ours %s', rs(run.weOwe), rs(run.heOwes)),
                  style: T.meta,
                ),
              ],
            ),
          ),
          Text(
            net >= 0 ? rs(net) : '-${rs(net.abs())}',
            style: T.num22.copyWith(color: net >= 0 ? T.moneyDue : T.moneyGet),
          ),
        ],
      ),
    );
  }
}

/// His milk from both ends: what has come in off the buyers and what the
/// farm has passed on to him.
///
/// Read the way the accounts page is read, because the farm asked for it
/// in those words — kitna mil chuka hai, kitna milna hai, kitna de chuka
/// hai, kitna dena hai — and because four partners who have learned one
/// page have not learned two.
///
/// The top row is the buyers' side: his milk the farm has been paid for,
/// and his milk still sitting with a buyer. The bottom row is his: what
/// the farm has handed him, and what it still owes him. The two are not
/// the same question, and running them together is how a farm comes to
/// pay out of a pocket the buyer has not filled yet.
class _BothEnds extends StatelessWidget {
  const _BothEnds({required this.account});

  final FarmAccount account;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final name = account.name;
    final whenAll = account.owedWhenAllIn;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t2('%s\'s milk, and the money for it', name)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _End(
                  label: l.t('Mil chuka — collected'),
                  what: l.t('the buyer has paid the farm for it'),
                  value: rs(account.milkIn),
                  tone: T.moneyIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _End(
                  label: l.t('Milna hai — still out'),
                  what: l.t('his milk still sitting with a buyer'),
                  value: rs(account.milkOut),
                  tone: T.moneyDue,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _End(
                  label: l.t('De chuke — handed to him'),
                  what: l.t('rupees that have actually left the farm'),
                  value: rs(account.handedHim),
                  tone: T.moneyGet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _End(
                  label: l.t('Dena hai — payable now'),
                  what: l.t(
                    'out of money the farm is holding, after what he owes',
                  ),
                  value: rs(account.payableNow),
                  tone: T.accent700,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  whenAll >= 0
                      ? l.t('Once every buyer has paid, the farm will owe him')
                      : l.t('Once every buyer has paid, he will owe the farm'),
                  style: T.body,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rs(whenAll.abs()),
                style: T.num22.copyWith(
                  color: whenAll >= 0 ? T.moneyDue : T.moneyGet,
                ),
              ),
            ],
          ),
          if (account.hisCosts > 0) ...[
            const SizedBox(height: 5),
            Text(
              l.t2(
                'Both figures already have the %s he owes the farm taken '
                'off — the feed, the rent, his share of the advance.',
                rs(account.hisCosts),
              ),
              style: T.meta,
            ),
          ],
        ],
      ),
    );
  }
}

/// One of the four figures above.
class _End extends StatelessWidget {
  const _End({
    required this.label,
    required this.what,
    required this.value,
    required this.tone,
  });

  final String label;
  final String what;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Kicker(label),
      const SizedBox(height: 4),
      Text(value, style: T.num26.copyWith(color: tone)),
      const SizedBox(height: 2),
      Text(what, style: T.meta.copyWith(color: T.n600)),
    ],
  );
}
