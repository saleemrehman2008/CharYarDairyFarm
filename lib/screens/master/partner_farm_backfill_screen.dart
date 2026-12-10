import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/log_service.dart';
import '../../services/partner_farm_backfill.dart';
import '../../services/partner_farm_repo.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/ui.dart';

/// Bringing the other farm's two months in off the spreadsheet.
///
/// The farm ran on a spreadsheet before it ran on this, and the other farm's
/// milk was a column in it. Those sixty-nine lines are real trade and the
/// account is wrong without them — but an import that writes money into the
/// books on a tap, out of a list nobody has read, is exactly the kind of
/// thing these books exist to make impossible.
///
/// So every line is on the screen before anything is written, with its day,
/// its side and its figure, and the two things the spreadsheet does not hold
/// are named rather than quietly left out. The farm reads it, and then it
/// decides.
class PartnerFarmBackfillScreen extends StatefulWidget {
  const PartnerFarmBackfillScreen({super.key});

  @override
  State<PartnerFarmBackfillScreen> createState() =>
      _PartnerFarmBackfillScreenState();
}

class _PartnerFarmBackfillScreenState extends State<PartnerFarmBackfillScreen> {
  bool _busy = false;
  int _done = 0;

  Future<void> _write(BackfillPlan plan, Actor actor) async {
    final l = L.read(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _done = 0;
    });
    try {
      for (final line in plan.toWrite) {
        await PartnerFarmRepo.add(
          actor,
          date: line.date,
          side: line.side,
          reason: line.reason,
          amount: line.amount,
          note: line.note,
          buyerName: line.buyerName,
        );
        if (!mounted) return;
        setState(() => _done++);
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l.t2('%s lines written.', '$_done'))),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      // Said with the count, because a half-finished import is the one
      // outcome the farm has to know the shape of: what went in stays in,
      // and running it again writes only what is still missing.
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l.t3(
              'Stopped after %s lines. %s. Nothing already written was '
                  'touched — run it again and it will carry on from there.',
              '$_done',
              '$e',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final session = context.watch<Session>();
    final name = session.settings.partnerFarmName;

    return Scaffold(
      backgroundColor: T.bg,
      appBar: AppBar(title: Text(l.t2('%s — off the Sheet', name))),
      body: StreamBuilder<List<FarmEntry>>(
        stream: PartnerFarmRepo.watch(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final plan = planBackfill(sheetLines, snap.data!);
          return ListView(
            padding: const EdgeInsets.all(T.gap),
            children: [
              HeroCard(
                label: l.t('Waiting to go in'),
                value: '${plan.toWrite.length}',
                note: plan.alreadyThere.isEmpty
                    ? l.t2(
                        '%s lines read off the farm\'s own book',
                        '${plan.lines}',
                      )
                    : l.t3(
                        '%s lines in the book · %s already on his account',
                        '${plan.lines}',
                        '${plan.alreadyThere.length}',
                      ),
              ),
              const SizedBox(height: T.gap),

              if (plan.nothingToDo)
                EmptyNote(
                  l.t(
                    'Every line off the Sheet is already on his account. '
                    'Nothing would be written.',
                  ),
                )
              else ...[
                RegCard(
                  child: Column(
                    children: [
                      _Total(
                        label: l.t2('What the farm owes %s', name),
                        value: rs(plan.owedHim),
                        tone: T.moneyDue,
                      ),
                      const SizedBox(height: 8),
                      _Total(
                        label: l.t2('What %s owes the farm', name),
                        value: rs(plan.owedUs),
                        tone: T.moneyGet,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: T.gap),
              ],

              // Named, not guessed. The balance would tell us what these two
              // come to, and working them out backwards from a balance is
              // how a figure nobody can check gets into a book.
              RegCard(
                stripe: T.moneyDue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Two things the Sheet does not hold'),
                      style: T.title,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l.t2(
                        'These are not in the list below and will not be '
                        'written. Put them in by hand once this is done:'
                        '\n\n· %s',
                        BackfillPlan.missing.join('\n· '),
                      ),
                      style: T.meta,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: T.gap),

              Kicker(l.t('Every line, as the Sheet has it')),
              const SizedBox(height: 6),
              for (final line in plan.toWrite)
                _LineRow(line: line, fresh: true),
              for (final line in plan.alreadyThere)
                _LineRow(line: line, fresh: false),

              const SizedBox(height: 22),
              if (session.canWrite && !plan.nothingToDo)
                PrimaryButton(
                  label: _busy
                      ? l.t3(
                          'Writing %s of %s…',
                          '$_done',
                          '${plan.toWrite.length}',
                        )
                      : l.t2('Write all %s', '${plan.toWrite.length}'),
                  busy: _busy,
                  onPressed: () => _write(plan, session.actor),
                ),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line, required this.fresh});

  final BackfillLine line;

  /// False where the account already carries this line, which is shown
  /// rather than hidden: the farm asked what the import would do, and "it
  /// skipped eleven of them" is part of the answer.
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final owed = line.side == FarmSide.weOweHim;
    return Opacity(
      opacity: fresh ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 62, child: Text(fmtDate(line.date), style: T.meta)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.title, style: T.body),
                  if (line.note.isNotEmpty)
                    Text(line.note, style: T.meta.copyWith(color: T.n600)),
                  if (!fresh)
                    Text(
                      l.t('already on his account'),
                      style: T.meta.copyWith(color: T.moneyIn),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              rs(line.amount),
              style: T.body.copyWith(color: owed ? T.moneyDue : T.moneyGet),
            ),
          ],
        ),
      ),
    );
  }
}

/// One figure of the two the import adds up to.
class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.tone});

  final String label;
  final String value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: T.body)),
      Text(value, style: T.num22.copyWith(color: tone)),
    ],
  );
}
