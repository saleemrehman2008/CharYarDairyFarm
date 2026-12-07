import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/bill_repo.dart';
import '../../services/udhaar_repo.dart';
import '../../state/farm_store.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ui.dart';
import 'khaata_by_hand.dart';
import 'settle_days.dart';

/// Customers asking for monthly credit, and the limit each one gets.
class UdhaarRegistrationsScreen extends StatelessWidget {
  const UdhaarRegistrationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FarmStore>();
    final accounts = store.udhaarAccounts;

    return FarmScaffold(
      title: 'Khaata registrations',
      showBack: true,
      body: PageBody(
        children: [
          Text(
            'A khaata customer takes milk through the month and is billed at '
            'month end. The rate is theirs alone — a regular can be given a '
            'little off the shop price.',
            style: T.meta,
          ),
          const SizedBox(height: 14),

          // Opening one by hand. Until now a khaata could only begin on the
          // customer's own phone, because the account's id was his sign-in
          // — so the round could not carry a household with no smartphone
          // in it, which is most of them.
          if (context.watch<Session>().canWrite) ...[
            PrimaryButton(
              label: 'Add a customer',
              icon: Icons.person_add_alt_1_outlined,
              onPressed: () => showKhaataByHand(context),
            ),
            const SizedBox(height: 16),
          ],

          if (accounts.isEmpty)
            const EmptyNote('No khaata registrations yet.')
          else
            for (final a in accounts)
              _UdhaarCard(
                key: ValueKey(a.uid),
                account: a,
                days: store.monthDeliveries
                    .where((d) => d.customerId == a.uid)
                    .toList(),
                // Settling ten days works from everything still unbilled,
                // whatever month it fell in — the ten days settled on the
                // 3rd of December are mostly November's.
                open: store.unbilledDeliveries
                    .where((d) => d.customerId == a.uid)
                    .toList(),
              ),
        ],
      ),
    );
  }
}

class _UdhaarCard extends StatefulWidget {
  const _UdhaarCard({
    super.key,
    required this.account,
    this.days = const [],
    this.open = const [],
  });

  final UdhaarAccount account;

  /// This month's deliveries for this customer, so the farm can see what has
  /// actually gone out rather than only what it comes to.
  final List<Delivery> days;

  /// Every day of his nobody has been billed for, whatever month.
  final List<Delivery> open;

  @override
  State<_UdhaarCard> createState() => _UdhaarCardState();
}

class _UdhaarCardState extends State<_UdhaarCard> {
  late final _litres = TextEditingController(
    text: qty(widget.account.litresPerDay),
  );
  late final _rate = TextEditingController(
    text: widget.account.rate.round().toString(),
  );
  bool _busy = false;

  @override
  void dispose() {
    _litres.dispose();
    _rate.dispose();
    super.dispose();
  }

  num? get _typedLitres => num.tryParse(_litres.text.trim());
  num? get _typedRate => num.tryParse(_rate.text.trim());

  /// How much milk a day. That is all a khaata needs to start.
  ///
  /// The rate used to be required here too, and it had no business being
  /// — milk goes out before anybody has agreed what it is worth, and
  /// what it was worth is settled every ten days afterwards. Insisting
  /// on one made somebody type a figure nobody had agreed, just to let a
  /// customer start taking milk.
  /// Nothing at all, in the end.
  ///
  /// The rate went first, and the litres a day went after it for the same
  /// reason: neither is a fact about the customer, both are hints to the
  /// round and the settling, and a khaata that cannot be opened until
  /// somebody guesses them is a khaata the farm opens by guessing. Milk
  /// can start going out today and both can be filled in when they are
  /// known — which is the week after, usually.
  bool get _termsFilled => true;

  /// Whether a rate has been agreed and written down, which is what the
  /// month's estimate needs before it can say anything.
  bool get _rateKnown => (_typedRate ?? 0) > 0;

  /// And how much milk a day, which it needs too.
  bool get _litresKnown => (_typedLitres ?? 0) > 0;

  /// Bills one customer for the milk they have taken this month, without
  /// waiting for the month to end.
  Future<void> _billNow(UdhaarAccount account) async {
    final store = context.read<FarmStore>();
    final ok = await confirm(
      context,
      title: 'Bill ${account.name} now?',
      body:
          'They get a bill for this month\'s milk so far, plus anything still '
          'owing. The rest of the month is billed as usual.',
      confirmLabel: 'Bill now',
    );
    if (!ok || !mounted) return;

    await _run(() async {
      final bill = await BillRepo.raise(
        context.read<Session>().actor,
        account: account,
        monthId: store.monthId,
        monthDeliveries: store.monthDeliveries,
      );
      if (bill == null) throw Exception('nothing to bill yet');
    }, '${account.name} billed');
  }

  Future<void> _closeKhaata(UdhaarAccount account) async {
    final ok = await confirm(
      context,
      title: 'Close ${account.name}\'s khaata?',
      body: account.balance > 0
          ? 'They come off the daily round. ${rs(account.balance)} stays owing '
                'and can still be collected.'
          : 'They come off the daily round. Their bills and history stay.',
      confirmLabel: 'Close it',
    );
    if (!ok || !mounted) return;

    await _run(
      () => UdhaarRepo.close(context.read<Session>().actor, account),
      '${account.name} is off the round',
    );
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) toast(context, done);
    } catch (e) {
      if (mounted) toast(context, 'Could not do that. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final actor = context.read<Session>().actor;
    // A silent investor has money in the farm and no hand in running
    // it. He reads this page like any other and is offered nothing to
    // press — see [Session.canWrite]. The rules refuse him anyway; a
    // button hidden is the courtesy, the rule is the guarantee.
    final canWrite = context.watch<Session>().canWrite;

    return Padding(
      padding: const EdgeInsets.only(bottom: T.gap),
      child: RegCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    a.name,
                    style: T.cardTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Tag(a.status.label, tone: _tone(a.status)),
              ],
            ),
            const SizedBox(height: 6),
            Text(a.address, style: T.body),
            const SizedBox(height: 4),
            Text(
              '${a.mobile} · ${a.slotLabel} · ${qty(a.litresPerDay)} L/day',
              style: T.meta,
            ),
            const SizedBox(height: 4),
            Text(
              a.balance > 0
                  ? 'Owes ${rs(a.balance)} from before'
                  : 'Nothing owing from before',
              style: T.meta,
            ),
            if (a.isApproved) ...[
              const SizedBox(height: 8),
              _MonthSoFar(account: a, days: widget.days),
            ],
            const SizedBox(height: 8),
            Text(
              a.approvedByName == null
                  ? 'Awaiting approval · all co-founders notified'
                  : 'Approved by ${a.approvedByName}',
              style: T.meta.copyWith(
                color: a.approvedByName == null ? T.accent700 : T.n600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Field(
                    label: 'Rate / litre (if agreed)',
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Field(
                    label: 'Litres / day',
                    controller: _litres,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: T.accent100, border: T.hair),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _rateKnown && _litresKnown
                        ? rs((_typedLitres ?? 0) * (_typedRate ?? 0) * 30)
                        : '—',
                    style: T.num22.copyWith(color: T.accent800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _rateKnown && _litresKnown
                        ? 'A month at this rate — '
                              '${qty(_typedLitres ?? 0)} L a day × '
                              '${rs(_typedRate ?? 0)} × 30 days'
                        : 'Leave the rate empty until it is agreed. Milk '
                              'goes out first and what it was worth is '
                              'settled every ten days, in Settle days.',
                    style: T.meta,
                  ),
                ],
              ),
            ),
            if (_rateKnown) ...[
              const SizedBox(height: 5),
              Text(
                'An estimate. The real bill is whatever milk actually went '
                'out, day by day, at whatever rate is settled on.',
                style: T.meta,
              ),
            ],
            const SizedBox(height: 12),
            if (canWrite)
              Row(
                children: [
                  if (a.status == UdhaarStatus.pending)
                    GhostButton(
                      label: 'Approve khaata',
                      icon: Icons.check,
                      onPressed: _busy || !_termsFilled
                          ? null
                          : () => _run(
                              () => UdhaarRepo.approve(
                                actor,
                                a,
                                rate: _typedRate,
                                litresPerDay: _typedLitres,
                              ),
                              '${a.name} now has a khaata',
                            ),
                    )
                  else
                    GhostButton(
                      label: 'Save rate & litres',
                      onPressed: _busy || !_termsFilled
                          ? null
                          : () => _run(
                              () => UdhaarRepo.setTerms(
                                actor,
                                a,
                                rate: _typedRate!,
                                litresPerDay: _typedLitres!,
                              ),
                              'Saved',
                            ),
                    ),
                ],
              ),
            if (a.status == UdhaarStatus.pending) ...[
              const SizedBox(height: 8),
              GhostButton(
                label: 'Do not approve',
                compact: true,
                danger: true,
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => UdhaarRepo.reject(actor, a),
                        'Registration declined',
                      ),
              ),
            ],

            // Someone leaving part-way through the month: bill them for what
            // they have taken, then take them off the round.
            if (a.isApproved) ...[
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(
                'Leaving mid-month? Bill them for the milk so far, then close '
                'the khaata so they drop off the daily round.',
                style: T.meta,
              ),
              const SizedBox(height: 8),
              if (canWrite)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // Ten days at a time, at the rate the two of them
                    // settle on afterwards — which is how the milk is
                    // actually sold. See [showSettleDays].
                    GhostButton(
                      label: 'Settle days',
                      icon: Icons.event_available_outlined,
                      compact: true,
                      onPressed: _busy
                          ? null
                          : () => showSettleDays(context, a, widget.open),
                    ),
                    GhostButton(
                      label: 'Bill now',
                      icon: Icons.receipt_outlined,
                      compact: true,
                      onPressed: _busy ? null : () => _billNow(a),
                    ),
                    GhostButton(
                      label: 'Close khaata',
                      compact: true,
                      danger: true,
                      onPressed: _busy ? null : () => _closeKhaata(a),
                    ),
                  ],
                ),
            ],

            if (a.status == UdhaarStatus.closed) ...[
              const SizedBox(height: 10),
              Text(
                a.balance > 0
                    ? 'Closed with ${rs(a.balance)} still owing. Take the '
                          'payment from Khaata bills.'
                    : 'Closed and settled.',
                style: T.meta,
              ),
              const SizedBox(height: 8),
              if (canWrite)
                GhostButton(
                  label: 'Reopen khaata',
                  compact: true,
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () => UdhaarRepo.reopen(actor, a),
                          '${a.name} is back on the round',
                        ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  static TagTone _tone(UdhaarStatus s) => switch (s) {
    UdhaarStatus.approved => TagTone.good,
    UdhaarStatus.pending => TagTone.warn,
    UdhaarStatus.rejected => TagTone.bad,
    UdhaarStatus.none => TagTone.neutral,
    UdhaarStatus.closed => TagTone.neutral,
  };
}

/// What this customer has actually taken this month, day by day.
///
/// The same picture the customer sees on their own phone, so when the two of
/// them talk about a bill they are looking at the same thing.
class _MonthSoFar extends StatelessWidget {
  const _MonthSoFar({required this.account, required this.days});

  final UdhaarAccount account;
  final List<Delivery> days;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final byDay = {for (final d in days) d.date.day: d};
    final litres = days.fold<num>(0, (a, d) => a + d.litres);
    final amount = days.fold<num>(0, (a, d) => a + d.amount);
    final soFar = now.day;
    final missed = soFar - byDay.length;
    final left = daysInMonth(now) - soFar;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: T.accent100, border: T.hair),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${qty(litres)} L this month', style: T.num22),
          const SizedBox(height: 2),
          Text(
            '${byDay.length} ${byDay.length == 1 ? 'day' : 'days'} delivered'
            '${missed > 0 ? ' · $missed missed' : ''} · ${rs(amount)} so far',
            style: T.meta,
          ),
          if (left > 0 && account.litresPerDay > 0) ...[
            const SizedBox(height: 2),
            Text(
              '$left days left · about '
              '${rs(left * account.litresPerDay * account.rate)} still to come',
              style: T.meta,
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var day = 1; day <= soFar; day++)
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: byDay.containsKey(day)
                        ? T.accent300
                        : Colors.transparent,
                    border: Border.all(
                      color: byDay.containsKey(day) ? T.accent300 : T.divider,
                    ),
                  ),
                  child: Text(
                    '$day',
                    style: T.meta.copyWith(
                      fontSize: 9,
                      color: byDay.containsKey(day) ? T.accent900 : T.n400,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
