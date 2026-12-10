import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/employee_repo.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/ui.dart';

/// His pay changed, from a day.
///
/// Written beside the old figure instead of over it, and that is the whole
/// reason this is its own screen rather than a box on his record. The wage
/// on the record is what every past month is worked out at. Typed over, a
/// raise reaches backwards: every month he already worked goes up with it,
/// and months both sides settled and shook hands on turn into arrears
/// nobody agreed to.
///
/// It happened on this farm. Rafiq's first cycle was closed at 28,470 and
/// paid in full. His wage then went to 30,000, the app read 30,000 back
/// across the settled cycle, and the farm came out 1,530 short on a month
/// that was finished — a figure neither side would have recognised.
Future<void> showWageChange(BuildContext context, Employee who) {
  final session = context.read<Session>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: T.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(T.radius)),
    ),
    builder: (_) => ChangeNotifierProvider<Session>.value(
      value: session,
      child: _WageChange(who: who),
    ),
  );
}

class _WageChange extends StatefulWidget {
  const _WageChange({required this.who});

  final Employee who;

  @override
  State<_WageChange> createState() => _WageChangeState();
}

class _WageChangeState extends State<_WageChange> {
  late final _basic = TextEditingController(
    text: widget.who.basic.round().toString(),
  );
  late final _allowance = TextEditingController(
    text: widget.who.allowance.round().toString(),
  );
  final _why = TextEditingController();

  /// Today, until somebody picks. A raise is usually written down the month
  /// it starts, and the day it starts from is the one figure here that
  /// cannot be left to a default nobody looked at — so it is on the screen,
  /// with what it means spelled out underneath.
  DateTime _from = DateTime.now();
  bool _busy = false;
  String? _wrong;

  @override
  void dispose() {
    _basic.dispose();
    _allowance.dispose();
    _why.dispose();
    super.dispose();
  }

  num get _basicNow => num.tryParse(_basic.text.trim()) ?? 0;
  num get _allowanceNow => num.tryParse(_allowance.text.trim()) ?? 0;
  num get _newMonthly => _basicNow + _allowanceNow;
  num get _oldMonthly => widget.who.monthlyOn(_from);

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      // Never before he started: a wage for days he was not here is a
      // figure with nothing behind it.
      firstDate: widget.who.joinedOn,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _from = picked);
  }

  Future<void> _save() async {
    final l = L.read(context);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _wrong = null;
    });
    try {
      await EmployeeRepo.wageChanged(
        context.read<Session>().actor,
        widget.who,
        from: _from,
        basic: _basicNow,
        allowance: _allowanceNow,
        why: _why.text.trim(),
      );
      if (!mounted) return;
      nav.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l.t4(
              '%s is on %s from %s. Nothing before that day moves.',
              widget.who.name,
              rs(_newMonthly),
              fmtDate(_from),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _wrong = '$e'.replaceFirst('Bad state: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final e = widget.who;
    final up = _newMonthly > _oldMonthly;
    final same = _newMonthly == _oldMonthly;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(T.gap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.t('His pay changed'), style: T.title),
            const SizedBox(height: 4),
            Text(
              l.t2(
                '%s — what he is on now stays on the months he has already '
                'worked. Only the days from the date below are on the new '
                'figure.',
                e.name,
              ),
              style: T.meta,
            ),
            const SizedBox(height: T.gap),

            Kicker(l.t('From which day')),
            const SizedBox(height: 6),
            GhostButton(
              label: fmtDateFull(_from),
              icon: Icons.event_outlined,
              compact: true,
              onPressed: _pickDay,
            ),
            const SizedBox(height: 5),
            Text(
              l.t(
                'Give the day his month begins and the whole of that month '
                'is on the new wage. Give a day inside one and the month is '
                'split: the old rate for the days before it, the new rate '
                'for the days after.',
              ),
              style: T.meta,
            ),
            const SizedBox(height: T.gap),

            Row(
              children: [
                Expanded(
                  child: Field(
                    label: l.t('Basic (Rs)'),
                    controller: _basic,
                    keyboardType: TextInputType.number,
                    hint: '0',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Field(
                    label: l.t('Allowance (Rs)'),
                    controller: _allowance,
                    keyboardType: TextInputType.number,
                    hint: '0',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: T.gap),

            // What the change actually is, said as a sum rather than left
            // to be worked out off two boxes.
            RegCard(
              stripe: same ? T.n600 : (up ? T.moneyIn : T.moneyDue),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      same
                          ? l.t('That is what he is already on.')
                          : l.t4(
                              'From %s: %s a month, was %s',
                              fmtDate(_from),
                              rs(_newMonthly),
                              rs(_oldMonthly),
                            ),
                      style: T.body,
                    ),
                  ),
                  if (!same)
                    Text(
                      '${up ? '+' : ''}${rs(_newMonthly - _oldMonthly)}',
                      style: T.num22.copyWith(
                        color: up ? T.moneyIn : T.moneyDue,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: T.gap),

            Field(
              label: l.t('Why (not required)'),
              controller: _why,
              hint: l.t('what the farm said at the time'),
            ),

            if (_wrong != null) ...[
              const SizedBox(height: T.gap),
              EmptyNote(_wrong!),
            ],

            const SizedBox(height: 18),
            PrimaryButton(
              label: l.t('Write the change down'),
              busy: _busy,
              onPressed: same || _newMonthly <= 0 ? null : _save,
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
