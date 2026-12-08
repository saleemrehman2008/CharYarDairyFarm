import 'package:flutter/material.dart';

import '../i18n/words.dart';
import '../models/models.dart';
import '../theme/tokens.dart';
import '../util/money.dart';
import 'ui.dart';

/// Milk that has gone out on khaata and is not on anybody's bill yet.
///
/// The farm asked for this twice, and the second time put it plainly:
/// delivered milk should show in the accounts as litres so the four of
/// them can see what is out there — and the moment a rate is agreed, the
/// value beside it.
///
/// It is not a ledger row and must not be. Milk with no price on it is
/// litres, not money; dropping it into the ledger would have every total
/// on the page move the day somebody typed a rate, and the farm would be
/// reading a figure nobody had agreed to. So it sits above the ledger as
/// its own strip: what has gone out, what it is worth where that is
/// settled, and nothing pretending to be the other.
class KhaataPending extends StatelessWidget {
  const KhaataPending({super.key, required this.days});

  /// Every day of milk nobody has been billed for yet.
  final List<Delivery> days;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final live = days.where((d) => !d.isBilled).toList();
    if (live.isEmpty) return const SizedBox.shrink();

    // One line a customer: his litres, and his money where a rate has been
    // agreed for it.
    final litres = <String, num>{};
    final worth = <String, num>{};
    final priced = <String, int>{};
    final names = <String, String>{};
    for (final d in live) {
      final key = partyKey(d.customerName);
      names[key] = d.customerName;
      litres[key] = (litres[key] ?? 0) + d.litres;
      if (d.rateAgreed) {
        worth[key] = (worth[key] ?? 0) + d.amount;
        priced[key] = (priced[key] ?? 0) + 1;
      }
    }

    final keys = litres.keys.toList()
      ..sort((a, b) => litres[b]!.compareTo(litres[a]!));

    final allLitres = live.fold<num>(0, (a, d) => a + d.litres);
    final allWorth = live
        .where((d) => d.rateAgreed)
        .fold<num>(0, (a, d) => a + d.amount);
    final waiting = live.where((d) => !d.rateAgreed).length;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Kicker(l.t('Milk out on khaata'))),
              Text(
                '${qty(allLitres)} L',
                style: T.num22.copyWith(fontSize: 18, color: T.accent800),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            waiting == 0
                ? l.t('Delivered and not billed yet. Bill it from Settle days.')
                : l.t(
                    'Delivered and not billed yet. The days with no rate '
                    'agreed are litres only — set the rate in Settle days '
                    'and the money appears here.',
                  ),
            style: T.meta,
          ),
          const SizedBox(height: 11),

          for (final key in keys) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      names[key]!,
                      style: T.bodyMid.copyWith(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${qty(litres[key]!)} L',
                    style: T.bodyMid.copyWith(fontSize: 13),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 86,
                    child: Text(
                      // Only where somebody has agreed what a litre was
                      // worth. A dash is the honest answer for the rest.
                      (worth[key] ?? 0) > 0 ? rs(worth[key]!) : '—',
                      textAlign: TextAlign.end,
                      style: T.bodyMid.copyWith(
                        fontSize: 13,
                        color: (worth[key] ?? 0) > 0 ? T.moneyIn : T.n500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const Divider(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  waiting == 0
                      ? l.t('All of it priced')
                      : l.t2('%s still waiting on a rate', '$waiting'),
                  style: T.meta.copyWith(
                    color: waiting == 0 ? T.moneyIn : T.moneyDue,
                  ),
                ),
              ),
              Text(
                allWorth > 0 ? rs(allWorth) : '—',
                style: T.num22.copyWith(
                  fontSize: 18,
                  color: allWorth > 0 ? T.moneyIn : T.n500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l.t(
              'Not in the figures above. Milk becomes money on the books the '
              'day it is billed, and not before.',
            ),
            style: T.meta,
          ),
        ],
      ),
    );
  }
}
