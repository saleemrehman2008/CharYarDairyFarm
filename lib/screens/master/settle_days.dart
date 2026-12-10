import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/bill_repo.dart';
import '../../services/delivery_repo.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/ui.dart';
import 'fix_day.dart';

/// Agreeing what the last ten days of milk were worth, and billing them.
///
/// This is how the farm actually sells. Milk goes every morning and evening
/// at whatever rate stands; every ten days the two of them add up the
/// litres and settle on what it was worth, and *that* is the rate those
/// days are paid at. The app had the rate fixed the moment the milk left
/// the gate, and the only way to put ten days right was to open ten days.
///
/// So: tick the days, type the rate, and every one of them is written again
/// at it. The litres do not move — only what a litre was worth. Then the
/// same button can raise the bill for exactly those days, and the money
/// comes in the way it always has.
///
/// Days already on a bill are not here. The customer has been asked for
/// that figure and may be holding a paper with it on; the farm does not get
/// to change it behind him.
Future<void> showSettleDays(
  BuildContext context,
  UdhaarAccount account,
  List<Delivery> days,
) => showModalBottomSheet<void>(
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
      child: _SettleSheet(account: account, days: days),
    ),
  ),
);

class _SettleSheet extends StatefulWidget {
  const _SettleSheet({required this.account, required this.days});

  final UdhaarAccount account;
  final List<Delivery> days;

  @override
  State<_SettleSheet> createState() => _SettleSheetState();
}

class _SettleSheetState extends State<_SettleSheet> {
  late final _rate = TextEditingController(
    text: widget.account.rate <= 0
        ? ''
        : widget.account.rate.round().toString(),
  );

  /// Whose hands the money lands in. The farm's own account unless
  /// somebody says otherwise — which is where it normally goes, and a
  /// box left empty is the one way the cash-in-hands page stops adding
  /// up.
  final _hands = TextEditingController(text: 'Farm account');

  final _picked = <String>{};
  bool _busy = false;
  bool _tried = false;

  /// Only what nobody has been billed for, oldest first — which is the order
  /// the two of them will go through them in.
  late final List<Delivery> _open =
      widget.days.where((d) => !d.isBilled).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  @override
  void initState() {
    super.initState();
    // The first ten days of the month are the usual settlement, so they
    // come up ticked. Everything is one press away either way.
    _takeStretch(1, 10);
  }

  @override
  void dispose() {
    _rate.dispose();
    _hands.dispose();
    super.dispose();
  }

  void _takeStretch(int from, int to) {
    _picked
      ..clear()
      ..addAll(
        _open
            .where((d) => d.date.day >= from && d.date.day <= to)
            .map((d) => d.id),
      );
    setState(() {});
  }

  List<Delivery> get _chosen =>
      _open.where((d) => _picked.contains(d.id)).toList();

  num? get _rateNow => num.tryParse(_rate.text.trim());

  num get _litres => _chosen.fold<num>(0, (a, d) => a + d.litres);
  num get _was => _chosen.fold<num>(0, (a, d) => a + d.amount);
  num get _now => _litres * (_rateNow ?? 0);

  /// What is ticked, said the way the two of them would say it.
  ///
  /// Days first, because a man who gave milk twice a day for ten days
  /// gave it for ten days. Counting the records would say twenty, and
  /// twenty is the start of the argument this is here to settle.
  String get _said {
    final days = _chosen.map((d) => Delivery.dayKey(d.date)).toSet().length;
    final times = _chosen.length;
    final word = days == 1 ? 'day' : 'days';
    final milk = '${qty(_litres)} L';
    return times == days
        ? '$days $word · $milk'
        : '$days $word · $times milkings · $milk';
  }

  bool get _ready => _chosen.isNotEmpty && (_rateNow ?? 0) > 0;

  /// The other farm's part of what is ticked, at the rate typed.
  ///
  /// Worked out at a rate of 1 when none is typed yet, so the litres can be
  /// said before the money can.
  ({int days, num litres, num amount}) get _his =>
      otherFarmOver(_chosen, (_rateNow ?? 0) > 0 ? _rateNow! : 1);

  String _otherName(BuildContext context) =>
      context.read<Session>().settings.partnerFarmName;

  Future<void> _apply({required bool thenBill, bool thenTake = false}) async {
    if (!_ready || _busy) return;
    if (thenTake && _hands.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    setState(() => _busy = true);
    final actor = context.read<Session>().actor;
    final chosen = _chosen;
    try {
      final said = await DeliveryRepo.setRateOver(
        actor,
        chosen,
        rate: _rateNow!,
      );

      Bill? bill;
      if (thenBill) {
        // Exactly the days that were ticked. A bill already raised this
        // month is topped up rather than written twice — see [BillRepo].
        bill = await BillRepo.raise(
          actor,
          account: widget.account,
          monthId: chosen.first.monthId,
          monthDeliveries: chosen,
        );
      }

      // And the money, into the hands that took it.
      //
      // The farm asked for this plainly: the amount has to land in the
      // account somebody names, "normally farm account". Without it the
      // rupees are owed to nobody in particular and the cash-in-hands page
      // cannot say who is carrying them.
      if (thenTake && bill != null) {
        await BillRepo.takePayment(
          actor,
          bill: bill,
          amount: said.now,
          payVia: PayVia.cash,
          handledBy: _hands.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      toast(
        context,
        thenTake
            ? '${rs(said.now)} taken in from ${widget.account.name} · '
                  '${_hands.text.trim()}'
            : thenBill
            ? '${said.changed} days at ${rs(_rateNow!)} — '
                  '${rs(said.now)} billed to ${widget.account.name}.'
            : '${said.changed} days now at ${rs(_rateNow!)} — '
                  '${rs(said.was)} becomes ${rs(said.now)}.',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, 'Could not do it. $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rate = _rateNow ?? 0;
    final moved = rate > 0 && _chosen.isNotEmpty && _now != _was;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                T.pad,
                14,
                T.pad,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  Text('Settle days', style: T.screenTitle),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.account.name} · pick the days, then say what '
                    'the rate was agreed at. Days already on a bill are not '
                    'here — he has been asked for those.',
                    style: T.meta,
                  ),
                  const SizedBox(height: 12),

                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Quick(label: '1–10', onTap: () => _takeStretch(1, 10)),
                      _Quick(label: '11–20', onTap: () => _takeStretch(11, 20)),
                      _Quick(
                        label: '21–end',
                        onTap: () => _takeStretch(21, 31),
                      ),
                      _Quick(
                        label: 'All of it',
                        onTap: () => _takeStretch(1, 31),
                      ),
                      _Quick(
                        label: 'None',
                        onTap: () => setState(_picked.clear),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),

            Flexible(
              child: _open.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(T.pad),
                      child: EmptyNote(
                        'Every day so far is already on a bill.',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: T.pad),
                      itemCount: _open.length,
                      itemBuilder: (_, i) {
                        final d = _open[i];
                        final on = _picked.contains(d.id);
                        return _DayRow(
                          day: d,
                          chosen: on,
                          rate: rate,
                          onTap: () => setState(() {
                            if (!_picked.remove(d.id)) _picked.add(d.id);
                          }),
                          // The litres or the day itself, put right — and
                          // taken off altogether by the master. The thing
                          // most likely to be wrong about a day was the one
                          // thing nothing could change before this.
                          onFix: () => showFixDay(context, d),
                        );
                      },
                    ),
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(T.pad),
              decoration: BoxDecoration(
                color: T.accent100,
                border: Border(top: BorderSide(color: T.n200)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Field(
                    label: 'Rate / litre agreed',
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Text(_said, style: T.bodyMid)),
                      if (moved) ...[
                        Text(
                          rs(_was),
                          style: T.meta.copyWith(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        rate > 0 || _was > 0 ? rs(rate > 0 ? _now : _was) : '—',
                        style: T.num22.copyWith(fontSize: 19, color: T.moneyIn),
                      ),
                    ],
                  ),
                  // And the other farm's part of what was just ticked.
                  //
                  // Both farms deliver to the same buyer on the same round,
                  // and this is the moment his milk stops being litres and
                  // becomes money. Said here, before the button, because a
                  // figure that lands on somebody's account should be read
                  // by the person agreeing to it — not found afterwards.
                  if (_his.litres > 0) ...[
                    const SizedBox(height: 10),
                    Divider(height: 1, color: T.n200),
                    const SizedBox(height: 8),
                    // The two farms, each on its own line and then the
                    // whole of it. Three figures and not two, because the
                    // farm reads this to answer two different questions —
                    // what the buyer owes, and what of it is not ours.
                    _Share(
                      label: 'Char Yar',
                      litres: _litres - _his.litres,
                      amount: rate > 0 ? _now - _his.amount : null,
                      tone: T.moneyIn,
                    ),
                    const SizedBox(height: 4),
                    _Share(
                      label: _otherName(context),
                      litres: _his.litres,
                      amount: rate > 0 ? _his.amount : null,
                      tone: T.accent600,
                    ),
                    const SizedBox(height: 4),
                    _Share(
                      label: 'Both together',
                      litres: _litres,
                      amount: rate > 0 ? _now : null,
                      tone: T.n900,
                      strong: true,
                    ),
                    if (rate > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${_otherName(context)}’s part goes onto his '
                        'account the moment you set the rate. The buyer is '
                        'billed for all of it — whose cattle it came from '
                        'is between the two farms.',
                        style: T.meta.copyWith(color: T.n600),
                      ),
                    ],
                  ],

                  const SizedBox(height: 12),

                  // Whose hands the money lands in. Normally the farm's own
                  // account, which is why it is already filled in — but it
                  // is a box and not a fact, because the man who took the
                  // notes at the gate is sometimes carrying them.
                  Field(
                    label: 'Money received by',
                    controller: _hands,
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_tried && _hands.text.trim().isEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Whose hands did it go into?',
                      style: T.meta.copyWith(color: T.moneyDue),
                    ),
                  ],
                  const SizedBox(height: 12),

                  PrimaryButton(
                    label: _busy
                        ? 'Working…'
                        : rate > 0
                        ? 'Bill ${rs(_now)} and take it in'
                        : 'Bill it and take it in',
                    onPressed: !_ready || _busy
                        ? null
                        : () => _apply(thenBill: true, thenTake: true),
                  ),
                  const SizedBox(height: 8),
                  GhostButton(
                    label: 'Bill it, money later',
                    onPressed: !_ready || _busy
                        ? null
                        : () => _apply(thenBill: true),
                  ),
                  const SizedBox(height: 6),
                  GhostButton(
                    label: 'Only set the rate',
                    onPressed: !_ready || _busy
                        ? null
                        : () => _apply(thenBill: false),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Taking it in puts the money into those hands and clears '
                    'the days off his khaata. Left for later, the bill waits '
                    'in Khaata bills the way it always has.',
                    style: T.meta,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One of the quick picks over the list.
class _Quick extends StatelessWidget {
  const _Quick({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(T.pill),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(T.pill),
        border: Border.all(color: T.accent700.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: T.meta.copyWith(color: T.accent800, fontSize: 12),
      ),
    ),
  );
}

/// One day of the round, with what it is worth at the rate being typed.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.chosen,
    required this.rate,
    required this.onTap,
    required this.onFix,
  });

  final Delivery day;
  final bool chosen;
  final num rate;
  final VoidCallback onTap;

  /// Opens the day itself, to put its litres or its date right.
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final now = rate > 0 ? day.litres * rate : day.amount;
    final moved = rate > 0 && now != day.amount;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RegCard(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        onTap: onTap,
        stripe: chosen ? T.moneyIn : null,
        child: Row(
          children: [
            Icon(
              chosen ? Icons.check_box : Icons.check_box_outline_blank,
              size: 19,
              color: chosen ? T.moneyIn : T.n500,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fmtDate(day.date),
                    style: T.bodyMid.copyWith(fontSize: 13),
                  ),
                  Text(
                    '${qty(day.litres)} L'
                    '${day.shift == null ? '' : ' · ${day.shift}'}'
                    ' · at ${rs(day.rate)}',
                    style: T.meta,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              rate > 0 || day.rateAgreed ? rs(now) : '—',
              style: T.bodyMid.copyWith(color: moved ? T.moneyIn : T.text),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onFix,
              borderRadius: BorderRadius.circular(T.pill),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(Icons.edit_outlined, size: 16, color: T.n500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One farm's part of the days that are ticked.
///
/// Litres always, money only once a rate is typed: the litres are a fact
/// the moment the days are picked, and the money is not a fact until
/// somebody says what a litre was worth.
class _Share extends StatelessWidget {
  const _Share({
    required this.label,
    required this.litres,
    required this.amount,
    required this.tone,
    this.strong = false,
  });

  final String label;
  final num litres;
  final num? amount;
  final Color tone;
  final bool strong;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: (strong ? T.bodyMid : T.body).copyWith(color: tone),
        ),
      ),
      Text('${qty(litres)} L', style: T.meta.copyWith(color: T.n600)),
      const SizedBox(width: 10),
      SizedBox(
        width: 86,
        child: Text(
          amount == null ? '—' : rs(amount!),
          textAlign: TextAlign.end,
          style: (strong ? T.bodyMid : T.body).copyWith(color: tone),
        ),
      ),
    ],
  );
}
