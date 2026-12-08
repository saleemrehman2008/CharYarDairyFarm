import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/audit.dart';
import '../../state/farm_store.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ui.dart';
import 'accounts_screen.dart';

/// The books, checked against themselves, in front of everybody.
///
/// Four friends' savings are in here, and the surest way for them to fall
/// out over it is for one of them to doubt a figure and have no way to test
/// it. Every figure in the app comes off the entries, so the entries are the
/// only thing that can be wrong — and this page says which ones, by name,
/// with the way to open each of them.
///
/// It changes nothing. Nobody should have to trust a page that can also
/// quietly mend things.
class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final store = context.watch<FarmStore>();
    final result = auditTheBooks(store.ledger, money: store.money);

    // And every headline figure worked out again from the entries.
    //
    // The checks above read one entry at a time. They would not have
    // caught the thing that actually cost the farm a day — the cash card
    // saying one number while the balance check said another, both built
    // from the same ledger. This adds them up the long way and puts the
    // two side by side.
    final crossed = [
      ...crossCheck(
        store.ledger,
        money: store.money,
        contributions: store.contributions,
        // Exactly as the cash card works it out, so the two can only
        // ever say the same thing.
        hands: cashInHands(
          store.ledger,
          putIn: store.contributions,
          moving: store.transfers,
          founders: store.settings.founders,
          nameOf: store.nameOf,
        ),
      ),
      ?sharesAddUp(store.ratios),
    ];
    final apart = crossed.where((x) => !x.agrees).toList();

    return FarmScaffold(
      title: l.t('Audit'),
      showBack: true,
      body: PageBody(
        children: [
          Text(l.t2('%s entries read.', '${result.checked}'), style: T.meta),
          const SizedBox(height: 12),

          _Crossed(rows: crossed, apart: apart),
          const SizedBox(height: 16),

          if (result.clean)
            RegCard(
              wash: T.moneyIn.withValues(alpha: 0.08),
              child: Row(
                children: [
                  Icon(Icons.verified_outlined, color: T.moneyIn, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.t(
                        'Nothing is out of place. Every entry adds up, every '
                        'settlement has something to settle, and the farm '
                        'holds what the books say it holds.',
                      ),
                      style: T.body,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            if (result.wrong.isNotEmpty) ...[
              SectionTitle(l.t('This cannot be right')),
              const SizedBox(height: 6),
              for (final note in result.wrong) _Note(note: note, store: store),
              const SizedBox(height: 16),
            ],
            if (result.odd.isNotEmpty) ...[
              SectionTitle(l.t('Worth a look')),
              const SizedBox(height: 6),
              for (final note in result.odd) _Note(note: note, store: store),
            ],
          ],

          const SizedBox(height: 16),
          Text(
            l.t(
              'This page only reads. It never changes an entry — a check '
              'that can also mend things is a check nobody can trust. Open '
              'an entry to correct it yourself.',
            ),
            style: T.meta,
          ),
        ],
      ),
    );
  }
}

/// One finding, with the way to the entries behind it.
class _Note extends StatelessWidget {
  const _Note({required this.note, required this.store});

  final AuditNote note;
  final FarmStore store;

  /// What this check means, in the farm's own words.
  static String saidBy(L l, AuditNote n) => switch (n.check) {
    AuditCheck.paidPastAmount => l.t2(
      '%s more has been taken against this entry than the entry is for.',
      rs(n.amount),
    ),
    AuditCheck.saidPaidStillOwing => l.t2(
      'Marked settled, and %s is still owed on it.',
      rs(n.amount),
    ),
    AuditCheck.settlesNothing => l.t(
      'This money was taken against an entry that is no longer on the '
      'books, so nothing came down by it.',
    ),
    AuditCheck.overSettled => l.t2(
      '%s more has been settled against this entry than it was ever for.',
      rs(n.amount),
    ),
    AuditCheck.halfHandover => l.t(
      'Half a handover: one pair of hands went down and no other went up.',
    ),
    AuditCheck.advanceBackPastLent => l.t2(
      '%s more advance has come back off him than was ever handed to him.',
      rs(n.amount),
    ),
    AuditCheck.loanBackPastLent => l.t2(
      '%s more has come back off his loan than was ever lent to him.',
      rs(n.amount),
    ),
    AuditCheck.noName => l.t('An entry with nobody and nothing on it.'),
    AuditCheck.future => l.t('Dated after today.'),
    AuditCheck.twiceOver => l.t(
      'The same name, day, amount and heading more than once. It can be '
      'real — but this is the commonest way a figure goes wrong.',
    ),
    AuditCheck.cashDoesNotAdd => l.t2(
      'What the farm holds is out by %s against what it should hold. It '
      'is nearly always one entry typed twice or one never typed at all.',
      rs(n.amount),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final bad = note.level == AuditLevel.wrong;
    final tone = bad ? T.moneyOut : T.moneyDue;

    final rows = [
      for (final id in note.ids)
        ...store.ledger.where((t) => t.id == id && !t.isDeleted),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RegCard(
        stripe: tone,
        padding: const EdgeInsets.all(12),
        onTap: rows.isEmpty ? null : () => _open(context, rows.first),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  bad ? Icons.priority_high : Icons.error_outline,
                  size: 17,
                  color: tone,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    note.about.isEmpty ? l.t('The farm') : note.about,
                    style: T.bodyMid,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (note.amount > 0)
                  Text(rs(note.amount), style: T.bodyMid.copyWith(color: tone)),
              ],
            ),
            const SizedBox(height: 5),
            Text(saidBy(l, note), style: T.meta),
            if (rows.length > 1) ...[
              const SizedBox(height: 5),
              Text(
                l.t2('%s entries', '${rows.length}'),
                style: T.meta.copyWith(color: tone),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Opens the ledger at the name this is about, where the entry can be
  /// read in its own surroundings and corrected if it needs to be.
  void _open(BuildContext context, Txn txn) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider<FarmStore>.value(
        value: store,
        child: AccountsScreen(
          initialParty: txn.party.trim().isEmpty ? null : txn.party.trim(),
        ),
      ),
    ),
  );
}

/// Every headline figure, worked out twice and put side by side.
///
/// The farm asked for a page that checks the app's own arithmetic rather
/// than only its entries: "sari calculate kr k dekh len k kiya issue hy".
/// This is that. Each line is a figure the app shows, the same figure
/// added up again from the ledger, and the gap where there is one.
///
/// Quiet when they all meet — a page that lists twelve green ticks every
/// time teaches the eye to skip it, and then the one red line is skipped
/// with the rest.
class _Crossed extends StatelessWidget {
  const _Crossed({required this.rows, required this.apart});

  final List<Crossed> rows;

  /// The ones that do not meet.
  final List<Crossed> apart;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (rows.isEmpty) return const SizedBox.shrink();
    final ok = apart.isEmpty;
    final tone = ok ? T.moneyIn : T.moneyOut;

    return RegCard(
      stripe: tone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ok ? Icons.calculate_outlined : Icons.priority_high,
                size: 18,
                color: tone,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.t('Every figure, worked out twice'),
                  style: T.bodyMid.copyWith(color: tone),
                ),
              ),
              Text(
                '${rows.length - apart.length}/${rows.length}',
                style: T.bodyMid.copyWith(color: tone),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            ok
                ? l.t(
                    'Each one adds up to the same thing from the entries as '
                    'it does on the page it is shown on.',
                  )
                : l.t(
                    'These do not. The app shows one figure and the entries '
                    'come to another — one of the two is wrong, and the '
                    'entries are usually the honest half.',
                  ),
            style: T.meta,
          ),

          // Only the ones that disagree. Listing the rest every time
          // teaches the eye to skip the card.
          if (!ok) ...[
            const SizedBox(height: 10),
            for (final x in apart)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.t(x.what), style: T.bodyMid.copyWith(fontSize: 13)),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.t3(
                              'App says %s · the entries come to %s',
                              rs(x.said),
                              rs(x.found),
                            ),
                            style: T.meta,
                          ),
                        ),
                        Text(
                          l.t2('out by %s', rs(x.off.abs())),
                          style: T.meta.copyWith(color: T.moneyOut),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
