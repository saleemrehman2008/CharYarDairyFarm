import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/delivery_repo.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/ui.dart';

/// Putting one day of the round right.
///
/// The farm walked into this the first week: "mene entry kr di per date
/// select krna bhool gaya". A day of milk could be marked and then never
/// touched again — and the thing most likely to be wrong about it was the
/// one thing nothing could change, which day it was.
///
/// Three things here and no more: how many litres, which day, and — for
/// the master alone — that it never happened. Whoever marks the milk can
/// correct it; only the master can say there was none.
Future<void> showFixDay(BuildContext context, Delivery day) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: T.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(T.radius)),
      ),
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheet).viewInsets.bottom,
        ),
        child: ChangeNotifierProvider<Session>.value(
          value: context.read<Session>(),
          child: _FixSheet(day: day),
        ),
      ),
    );

class _FixSheet extends StatefulWidget {
  const _FixSheet({required this.day});

  final Delivery day;

  @override
  State<_FixSheet> createState() => _FixSheetState();
}

class _FixSheetState extends State<_FixSheet> {
  late final _litres = TextEditingController(text: qty(widget.day.litres));
  late DateTime _on = widget.day.date;
  bool _busy = false;

  @override
  void dispose() {
    _litres.dispose();
    super.dispose();
  }

  num? get _typed => num.tryParse(_litres.text.trim());

  bool get _moved => Delivery.dayKey(_on) != Delivery.dayKey(widget.day.date);

  bool get _changed => _moved || (_typed ?? 0) != widget.day.litres;

  bool get _ready => (_typed ?? 0) > 0 && _changed;

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _on,
      firstDate: DateTime(now.year - 1, now.month, now.day),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _on = picked);
  }

  Future<void> _save() async {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    try {
      await DeliveryRepo.correct(
        context.read<Session>().actor,
        widget.day,
        litres: _typed,
        date: _on,
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Put right · ${qty(_typed!)} L on ${fmtDate(_on)}');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, 'Could not change it. $e');
      }
    }
  }

  Future<void> _remove() async {
    final sure = await confirm(
      context,
      title: 'Take this day off?',
      body:
          '${qty(widget.day.litres)} L on ${fmtDate(widget.day.date)} comes '
          'off the round. The customer is never asked to pay for it. This '
          'cannot be undone — mark the day again if it did happen.',
      confirmLabel: 'Take it off',
    );
    if (!sure || !mounted) return;

    setState(() => _busy = true);
    try {
      await DeliveryRepo.remove(context.read<Session>().actor, widget.day);
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Taken off the round');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, 'Could not take it off. $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final isMaster = context.watch<Session>().role == Role.master;

    return SafeArea(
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
            Text('Put this day right', style: T.screenTitle),
            const SizedBox(height: 4),
            Text(
              '${day.customerName}'
              '${day.shift == null ? '' : ' · ${day.shift}'}'
              ' · marked by ${day.deliveredByName}',
              style: T.meta,
            ),
            const SizedBox(height: 16),

            Field(
              label: 'Litres',
              controller: _litres,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: T.pad),

            const Kicker('Which day'),
            const SizedBox(height: 6),
            RegCard(
              padding: const EdgeInsets.all(12),
              onTap: _pickDay,
              stripe: _moved ? T.moneyDue : null,
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: T.accent700,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fmtDateFull(_on), style: T.bodyMid),
                        if (_moved)
                          Text(
                            'was ${fmtDateFull(day.date)}',
                            style: T.meta.copyWith(color: T.moneyDue),
                          ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: T.n500),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'The milk moves with the day, rate and all. Moving a day is '
              'not agreeing a new price for it.',
              style: T.meta,
            ),

            const SizedBox(height: T.gap),
            PrimaryButton(
              label: _busy ? 'Working…' : 'Save it',
              onPressed: !_ready || _busy ? null : _save,
            ),

            if (isMaster) ...[
              const SizedBox(height: 10),
              GhostButton(
                label: 'Take this day off',
                icon: Icons.delete_outline,
                danger: true,
                onPressed: _busy ? null : _remove,
              ),
              const SizedBox(height: 6),
              Text(
                'Only the master. A day taken off is milk the customer is '
                'never asked to pay for.',
                style: T.meta,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
