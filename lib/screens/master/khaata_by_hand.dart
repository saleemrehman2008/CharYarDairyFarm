import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/udhaar_repo.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../widgets/ui.dart';

/// Opening a khaata for somebody who will never hold the app.
///
/// Every khaata until now began on the customer's own phone, because the
/// account's id was his sign-in — which quietly decided who the farm was
/// allowed to sell milk to on credit. Most of the round is households with
/// no smartphone between them, and they were on the books as a name typed
/// on an entry: no khaata, no round, no bill.
///
/// Six boxes and a button. The partner typing it is the approval, so there
/// is no second screen to come back to.
Future<void> showKhaataByHand(BuildContext context) =>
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
          child: const _ByHandSheet(),
        ),
      ),
    );

class _ByHandSheet extends StatefulWidget {
  const _ByHandSheet();

  @override
  State<_ByHandSheet> createState() => _ByHandSheetState();
}

class _ByHandSheetState extends State<_ByHandSheet> {
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  final _litres = TextEditingController();
  final _rate = TextEditingController();

  /// Which round he is on. Morning unless somebody says otherwise, because
  /// that is when most of the milk goes.
  String _slot = 'morning';

  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _address.dispose();
    _litres.dispose();
    _rate.dispose();
    super.dispose();
  }

  num? get _rateNow => num.tryParse(_rate.text.trim());
  num? get _litresNow => num.tryParse(_litres.text.trim());

  bool get _ready => _name.text.trim().isNotEmpty && (_rateNow ?? 0) > 0;

  Future<void> _save() async {
    setState(() => _tried = true);
    if (!_ready || _busy) return;

    setState(() => _busy = true);
    try {
      final made = await UdhaarRepo.addByHand(
        context.read<Session>().actor,
        name: _name.text,
        mobile: _mobile.text,
        address: _address.text,
        slot: _slot,
        litresPerDay: _litresNow ?? 0,
        rate: _rateNow ?? 0,
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, '${made.name} is on the round.');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        toast(context, 'Could not open the khaata. $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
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
            Text('Open a khaata', style: T.screenTitle),
            const SizedBox(height: 4),
            Text(
              'For a customer who does not use the app. He goes on the round '
              'from today and is billed at month end, the same as any other.',
              style: T.meta,
            ),
            const SizedBox(height: 16),

            Field(
              label: 'Name',
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
            if (_tried && _name.text.trim().isEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'A khaata needs a name.',
                style: T.meta.copyWith(color: T.moneyDue),
              ),
            ],
            const SizedBox(height: T.pad),

            Field(
              label: 'Mobile',
              controller: _mobile,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: T.pad),

            Field(label: 'Address', controller: _address),
            const SizedBox(height: T.pad),

            const Kicker('Which round?'),
            const SizedBox(height: 4),
            Text(
              'Both means milk twice a day — the round asks for his morning '
              'and his evening separately, and each is its own litres at '
              'its own rate.',
              style: T.meta,
            ),
            const SizedBox(height: 6),
            Segmented<String>(
              value: _slot,
              options: const [
                ('morning', 'Morning'),
                ('evening', 'Evening'),
                ('both', 'Both'),
              ],
              onChanged: (v) => setState(() => _slot = v),
            ),
            const SizedBox(height: T.pad),

            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Field(
                    label: 'Litres / day',
                    controller: _litres,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Field(
                    label: 'Rate / litre (if agreed)',
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Litres a day is only what the round offers up each time — '
              'whoever marks it types what actually went. The rate can be '
              'left empty: milk goes out first and what it was worth is '
              'agreed every ten days, in Settle days.',
              style: T.meta,
            ),

            const SizedBox(height: T.gap),
            PrimaryButton(
              label: _busy ? 'Opening…' : 'Open the khaata',
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
    ),
  );
}
