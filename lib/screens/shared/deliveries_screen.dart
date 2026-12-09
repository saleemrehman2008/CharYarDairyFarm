import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/delivery_repo.dart';
import '../../services/order_repo.dart';
import '../../state/round_data.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ui.dart';

/// The daily milk round, one row per khaata customer.
///
/// Built to be used standing at a gate with one hand: each customer's usual
/// litres are already filled in, so an ordinary day is a single tap per house,
/// and only the exceptions need typing.
class DeliveriesScreen extends StatefulWidget {
  const DeliveriesScreen({super.key, this.asTab = false});

  /// True when a root already provides the chrome, as it does for staff.
  final bool asTab;

  @override
  State<DeliveriesScreen> createState() => _DeliveriesScreenState();
}

class _DeliveriesScreenState extends State<DeliveriesScreen> {
  DateTime _day = DateTime.now();

  /// Which round is on screen. Nothing is locked to the clock: a customer
  /// missed in the morning is marked from the morning list at nine at night,
  /// and the day still reads correctly afterwards.
  String _slot = DateTime.now().hour >= 12 ? 'evening' : 'morning';

  /// Near the end of a round, "what is left" is the only question. Off by
  /// default: the whole street in order is what the rider walks by.
  bool _onlyLeft = false;

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  /// The calendar, for a day further back than the arrows are worth.
  ///
  /// Never forward of today: the round cannot be walked in advance, and
  /// milk marked for tomorrow is milk on a bill that has not left the
  /// shed. A year back is as far as it goes, which is further than any
  /// round anybody is still arguing about.
  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  void _shiftDay(int days) {
    final next = _day.add(Duration(days: days));
    // The round cannot be done in advance.
    if (next.isAfter(DateTime.now())) return;
    setState(() => _day = next);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RoundData>();
    final customers = store.khaataCustomers;
    final dayKey = Delivery.dayKey(_day);
    // Keyed by the customer *and* the milking, because a house taking milk
    // morning and evening has two lots of milk on one day and the round has
    // to be able to mark one without wiping the other.
    final marked = {
      for (final d in store.monthDeliveries)
        if (Delivery.dayKey(d.date) == dayKey)
          '${d.customerId}|${d.shift ?? ''}': d,
    };

    /// What this customer already has marked for this milking.
    ///
    /// A day written before the round counted milkings carries none, and
    /// belongs to the one round that customer was on — so it is only
    /// offered back there, where it has always been.
    Delivery? markedFor(UdhaarAccount c, String slot) =>
        marked['${c.uid}|$slot'] ??
        (c.slot == slot ? marked['${c.uid}|'] : null);

    // A house can be on one round or on both. "Both" is the one the farm
    // actually asked for: milk twice a day, counted twice, billed as two
    // lots at whatever each was worth.
    bool inSlot(String slot, String theirs) =>
        theirs == 'both' || (theirs == 'evening') == (slot == 'evening');

    // One list of doors, not two. The rider walks a street, not a category —
    // so a khaata house and an order house sit in the same list, in name
    // order, each saying which it is and what has to be collected.
    List<_Stop> stopsIn(String slot) => <_Stop>[
      for (final c in customers)
        if (inSlot(slot, c.slot))
          _Stop(
            name: c.name,
            account: c,
            delivery: markedFor(c, slot),
            shift: slot,
          ),
      for (final o in store.roundOrders)
        if (o.dueOn(dayKey) && inSlot(slot, o.slot))
          _Stop(name: o.customerName, order: o),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final all = stopsIn(_slot);
    final left = all.where((x) => !x.done(dayKey)).length;
    final stops = _onlyLeft ? all.where((x) => !x.done(dayKey)).toList() : all;

    // What has to come back in the rider's pocket. Khaata milk is billed at
    // month end, so only orders are counted.
    final toCollect = all
        .where((x) => !x.done(dayKey))
        .fold<num>(0, (a, x) => a + (x.order?.toCollectOn(dayKey) ?? 0));

    final litres = marked.values.fold<num>(0, (a, d) => a + d.litres);
    final amount = marked.values.fold<num>(0, (a, d) => a + d.amount);

    int leftIn(String slot) =>
        stopsIn(slot).where((x) => !x.done(dayKey)).length;

    final l = L.of(context);
    final waiting = store.awaitingApprovalOn(dayKey);
    final later = store.laterThan(dayKey);

    final body = PageBody(
      children: [
        RegCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftDay(-1),
                    icon: const Icon(Icons.chevron_left, size: 20),
                    tooltip: 'Previous day',
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: _pickDay,
                      borderRadius: BorderRadius.circular(T.radiusSm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            Text(
                              _isToday
                                  ? '${l.t('Today')} · ${fmtDate(_day)}'
                                  : fmtDateFull(_day),
                              textAlign: TextAlign.center,
                              style: T.cardTitle,
                            ),
                            Text(
                              l.t('Tap to pick a day'),
                              textAlign: TextAlign.center,
                              style: T.meta.copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isToday ? null : () => _shiftDay(1),
                    icon: const Icon(Icons.chevron_right, size: 20),
                    tooltip: 'Next day',
                  ),
                ],
              ),
              const Divider(height: 16),
              Text(
                '${l.t2('%s khaata houses done', marked.length)} · '
                '${qty(litres)} L · ${rs(amount)}',
                style: T.meta,
              ),
              if (toCollect > 0) ...[
                const SizedBox(height: 6),
                Text(
                  l.t2('%s still to collect from orders', rs(toCollect)),
                  style: T.bodyMid.copyWith(color: T.moneyGet),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: T.pad),

        // Two rounds a day, so two lists. Either can be opened at any hour —
        // the morning list is where a morning customer is marked off, even if
        // it is being done in the evening.
        Segmented<String>(
          value: _slot,
          options: [
            ('morning', '${l.t('Morning')} ${_count(leftIn('morning'))}'),
            ('evening', '${l.t('Evening')} ${_count(leftIn('evening'))}'),
          ],
          onChanged: (v) => setState(() => _slot = v),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                left == 0
                    ? l.t('This round is done.')
                    : l.t3(
                        '%s still to go on the %s round.',
                        left,
                        l.t(_slot == 'evening' ? 'evening' : 'morning'),
                      ),
                style: T.meta,
              ),
            ),
            if (left > 0 && all.length > left)
              GhostButton(
                label: _onlyLeft
                    ? l.t('Show all')
                    : l.t2('Only left (%s)', left),
                compact: true,
                onPressed: () => setState(() => _onlyLeft = !_onlyLeft),
              ),
          ],
        ),

        // An empty list is not an explanation. If an order is not here, the
        // round says why rather than leaving the rider to wonder.
        if (waiting.isNotEmpty || later.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: T.n100, border: T.hair),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (waiting.isNotEmpty)
                  Text(
                    l.t2(
                      '%s orders are waiting for a co-founder to approve. '
                      'They appear here as soon as that happens.',
                      waiting.length,
                    ),
                    style: T.meta.copyWith(color: T.accent800),
                  ),
                if (waiting.isNotEmpty && later.isNotEmpty)
                  const SizedBox(height: 4),
                if (later.isNotEmpty)
                  Text(
                    l.t2('%s orders are for later days.', later.length),
                    style: T.meta,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: T.pad),

        if (stops.isEmpty)
          EmptyNote(
            l.t(
              'Nothing on this round. Khaata customers appear here every day '
              'once a co-founder approves them, and shop orders appear on the '
              'days the customer asked for.',
            ),
          )
        else
          for (final stop in stops)
            if (stop.account != null)
              _RoundRow(
                key: ValueKey('${stop.account!.uid}_${dayKey}_${stop.shift}'),
                account: stop.account!,
                delivery: stop.delivery,
                day: _day,
                shift: stop.shift,
              )
            else
              _OrderRow(
                key: ValueKey('${stop.order!.id}_$dayKey'),
                order: stop.order!,
                dayKey: dayKey,
              ),
      ],
    );

    if (widget.asTab) return body;
    return FarmScaffold(title: l.t('Daily round'), showBack: true, body: body);
  }

  /// "· 3 left", or nothing at all when the round is clear.
  static String _count(int left) => left == 0 ? '' : '· $left';
}

/// One door on the round: either a khaata house or a shop order.
class _Stop {
  const _Stop({
    required this.name,
    this.account,
    this.delivery,
    this.order,
    this.shift,
  });

  final String name;
  final UdhaarAccount? account;
  final Delivery? delivery;
  final FarmOrder? order;

  /// Which milking this stop is for, on a khaata house.
  final String? shift;

  bool done(String dayKey) =>
      account != null ? delivery != null : order!.deliveredOn(dayKey);
}

/// One shop order on the round, for one of its days.
///
/// A week's order shows up here every day it was ordered for, and each day is
/// delivered and paid for on its own.
class _OrderRow extends StatefulWidget {
  const _OrderRow({super.key, required this.order, required this.dayKey});

  final FarmOrder order;
  final String dayKey;

  @override
  State<_OrderRow> createState() => _OrderRowState();
}

class _OrderRowState extends State<_OrderRow> {
  bool _busy = false;

  /// Master only: this day was marked delivered by mistake.
  Future<void> _undo() async {
    final o = widget.order;
    final l = L.read(context);
    final ok = await confirm(
      context,
      title: l.t('Undo this delivery?'),
      body:
          '#${o.number} · ${o.customerName}\n\n'
          '${l.t2('%s comes back out of the books, and the day goes back on '
          'the round. The entry stays in the log marked deleted.', rs(o.amountOn(widget.dayKey)))}',
      confirmLabel: l.t('Undo it'),
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await OrderRepo.undoDay(
        context.read<Session>().actor,
        o,
        dayKey: widget.dayKey,
      );
      if (mounted) toast(context, l.t('Undone'));
    } catch (e) {
      if (mounted) toast(context, l.t2('Could not undo it. %s', e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deliver() async {
    final l = L.read(context);
    final o = widget.order;
    final settlement = o.isUdhaar
        ? const Settlement(payVia: PayVia.cash, handledBy: '')
        : await askSettlement(
            context,
            incoming: true,
            party: o.customerName,
            amount: o.amountOn(widget.dayKey),
            allowUnpaid: true,
          );
    if (settlement == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await OrderRepo.deliverDay(
        context.read<Session>().actor,
        o,
        dayKey: widget.dayKey,
        collected: !o.isUdhaar && settlement.collected,
        payVia: settlement.payVia ?? PayVia.cash,
        handledBy: settlement.handledBy,
      );
      if (mounted) toast(context, l.t2('#%s delivered', o.number));
    } catch (e) {
      if (mounted) toast(context, l.t2('Could not save it. %s', e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final o = widget.order;
    final which = o.dayLabel(widget.dayKey);
    // Only the person actually at the door marks a delivery. A co-founder
    // tapping it by mistake would book money the farm never took.
    final role = context.watch<Session>().role;
    final canMark = role == Role.staff;
    final canUndo = role == Role.master;
    final done = o.deliveredOn(widget.dayKey);

    return Padding(
      padding: const EdgeInsets.only(bottom: T.gap),
      child: RegCard(
        padding: const EdgeInsets.all(12),
        stripe: done ? T.done : T.pending,
        wash: done ? T.doneWash : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.customerName,
                    style: T.cardTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Tag(
                  done
                      ? l.t('Delivered')
                      : o.isApproved
                      ? '${l.t('Ready')} · #${o.number}'
                      : '${l.t('Order')} #${o.number}',
                  tone: done ? TagTone.good : TagTone.warn,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(o.itemsTextOn(widget.dayKey), style: T.body),
            if (which.isNotEmpty) Text(which, style: T.meta),
            const SizedBox(height: 8),

            // The one thing the rider must not get wrong: an order is paid at
            // the door, a khaata order is not.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: o.isUdhaar ? Colors.transparent : T.accent100,
                border: T.hair,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    o.isUdhaar
                        ? l.t('Nothing to collect')
                        : l.t2('Collect %s', rs(o.amountOn(widget.dayKey))),
                    style: T.bodyMid.copyWith(
                      color: o.isUdhaar ? T.n700 : T.moneyGet,
                    ),
                  ),
                  Text(
                    o.isUdhaar
                        ? l.t('Goes on their khaata — billed at month end')
                        : l.t(o.pay.short),
                    style: T.meta,
                  ),
                ],
              ),
            ),
            if (o.address.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${o.address} · ${o.mobile}', style: T.meta),
            ],
            const SizedBox(height: 10),
            if (done)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      o.isUdhaar
                          ? l.t('On their khaata.')
                          : l.t2('%s taken.', rs(o.amountOn(widget.dayKey))),
                      style: T.meta.copyWith(color: T.moneyIn),
                    ),
                  ),
                  if (canUndo)
                    GhostButton(
                      label: l.t('Undo'),
                      compact: true,
                      danger: true,
                      onPressed: _busy ? null : _undo,
                    ),
                ],
              )
            else if (canMark)
              GhostButton(
                label: l.t('Mark delivered'),
                icon: Icons.check,
                compact: true,
                onPressed: _busy ? null : _deliver,
              )
            else
              Text(l.t('The rider marks this delivered.'), style: T.meta),
          ],
        ),
      ),
    );
  }
}

class _RoundRow extends StatefulWidget {
  const _RoundRow({
    super.key,
    required this.account,
    required this.delivery,
    required this.day,
    this.shift,
  });

  final UdhaarAccount account;
  final Delivery? delivery;

  /// Which milking this row marks — morning or evening.
  final String? shift;
  final DateTime day;

  @override
  State<_RoundRow> createState() => _RoundRowState();
}

class _RoundRowState extends State<_RoundRow> {
  late final TextEditingController _litres = TextEditingController(
    text: qty(widget.delivery?.litres ?? widget.account.litresPerDay),
  );

  /// The other farm's part of this day, when the farm runs one.
  ///
  /// Seeded from the day itself and from no standing figure, unlike the
  /// litres beside it. How much of a day is his changes day to day, and a
  /// box that filled itself in would be the app putting litres on a bill
  /// that nobody counted.
  late final TextEditingController _other = TextEditingController(
    text: (widget.delivery?.otherLitres ?? 0) > 0
        ? qty(widget.delivery!.otherLitres)
        : '',
  );

  bool _busy = false;

  @override
  void dispose() {
    _litres.dispose();
    _other.dispose();
    super.dispose();
  }

  /// His litres as typed, never more than the day has.
  ///
  /// The whole day is what the buyer took; his part is inside it. Typed
  /// over the total it would make the farm's own milk negative, so it is
  /// held at the total and the day reads as entirely his, which is what
  /// somebody typing that meant.
  num get _otherLitres {
    final typed = num.tryParse(_other.text.trim()) ?? 0;
    if (typed <= 0) return 0;
    final day = num.tryParse(_litres.text.trim()) ?? 0;
    return typed > day ? day : typed;
  }

  bool get _delivered => widget.delivery != null;

  Future<void> _save({required bool clear}) async {
    final l = L.read(context);
    final litres = clear ? 0 : (num.tryParse(_litres.text.trim()) ?? 0);
    if (!clear && litres <= 0) {
      toast(context, l.t('How many litres?'));
      return;
    }
    // An account approved before rates existed has none, and the milk would be
    // recorded at zero. Better to stop than to bill nothing.
    if (!clear && widget.account.rate <= 0) {
      toast(
        context,
        l.t2(
          'Set a rate for %s first, in Khaata sign-ups.',
          widget.account.name,
        ),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await DeliveryRepo.mark(
        context.read<Session>().actor,
        widget.account,
        litres: litres,
        date: widget.day,
        shift: widget.shift,
        otherLitres: clear ? 0 : _otherLitres,
      );
      if (!mounted) return;
      // On the last day of the month marking a delivery also raises that
      // customer's bill, so say so — the delivery man should know the customer
      // has just been told what they owe.
      final lastDay = !clear && isLastDayOfMonth(widget.day);
      toast(
        context,
        clear
            ? l.t2('%s cleared', widget.account.name)
            : lastDay
            ? '${widget.account.name} · ${qty(litres)} L · '
                  '${l.t('bill raised')}'
            : '${widget.account.name} · ${qty(litres)} L',
      );
    } catch (e) {
      if (mounted) toast(context, l.t2('Could not save it. %s', e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final a = widget.account;
    final litres = num.tryParse(_litres.text.trim()) ?? 0;
    // Whoever handed the milk over marks it — the delivery man, or any of
    // the four of them. It was the delivery man's alone, on the reasoning
    // that a co-founder tapping by mistake puts milk on a bill that never
    // left the van. The farm asked for it the other way and the farm is
    // right: four of them run the round between them, and a round only one
    // man can write is a round that stops when he is busy. The day carries
    // who marked it, and every correction is in the activity log.
    final session = context.watch<Session>();
    final role = session.role;
    final founder = role == Role.master || role == Role.investor;
    final canMark = role == Role.staff || founder;
    final canUndo = founder;

    // The other farm, and what the four of them call it. Switched off, and
    // this card is the card it has always been.
    final sharedRound = session.features.partnerFarm;
    final otherName = session.settings.partnerFarmName;

    return Padding(
      padding: const EdgeInsets.only(bottom: T.gap),
      child: RegCard(
        padding: const EdgeInsets.all(12),
        stripe: _delivered ? T.done : T.pending,
        wash: _delivered ? T.doneWash : null,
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
                Tag(l.t('Khaata'), tone: TagTone.neutral),
                const SizedBox(width: 6),
                if (_delivered)
                  Tag(l.t('Delivered'), tone: TagTone.good)
                else
                  Tag(l.t('Not yet'), tone: TagTone.neutral),
              ],
            ),
            const SizedBox(height: 2),
            // No rate on this card, on purpose. What a litre was worth is
            // agreed every ten days, after the milk has gone — see
            // Settle days. Asking it at the gate asked the wrong man.
            Text(
              '${l.t2('usually %s L', qty(a.litresPerDay))} · '
              '${l.t('nothing to collect, billed at month end')}',
              style: T.meta,
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: 92,
                  child: canMark
                      ? Field(
                          label: l.t('Litres'),
                          controller: _litres,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Kicker(l.t('Litres')),
                            const SizedBox(height: 5),
                            Text(
                              qty(widget.delivery?.litres ?? a.litresPerDay),
                              style: T.num22,
                            ),
                          ],
                        ),
                ),
                // The other farm's part of this day, beside the day's
                // litres rather than under them: the two figures are read
                // together, and his is only ever a part of hers.
                if (sharedRound && canMark) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 92,
                    child: Field(
                      label: otherName,
                      controller: _other,
                      keyboardType: TextInputType.number,
                      hint: '0',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      litres <= 0
                          ? ''
                          : _otherLitres > 0
                          // Said in full, both farms named, because this
                          // is the line somebody reads back to check they
                          // typed the day the way they meant it.
                          ? l.t3(
                              '%s L ours · %s L his',
                              qty(litres - _otherLitres),
                              qty(_otherLitres),
                            )
                          : l.t2('%s L on his khaata', qty(litres)),
                      style: T.meta,
                    ),
                  ),
                ),
                if (canMark)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: GhostButton(
                      label: _delivered ? l.t('Update') : l.t('Mark delivered'),
                      icon: _delivered ? null : Icons.check,
                      compact: true,
                      onPressed: _busy ? null : () => _save(clear: false),
                    ),
                  ),
              ],
            ),
            if (_delivered) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.t2('by %s', widget.delivery!.deliveredByName),
                      style: T.meta,
                    ),
                  ),
                  if (canMark || canUndo)
                    GhostButton(
                      label: canMark ? 'Not delivered' : 'Undo',
                      compact: true,
                      danger: true,
                      onPressed: _busy ? null : () => _save(clear: true),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
