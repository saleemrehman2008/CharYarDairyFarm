import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/lang_notice.dart';
import '../../i18n/words.dart';
import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../state/farm_store.dart';
import '../../state/round_data.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/balance_check.dart';
import '../../widgets/day_chart.dart';
import '../../widgets/decision_banner.dart';
import '../../widgets/refund_card.dart';
import '../../widgets/transfer_card.dart';
import '../../widgets/farm_icons.dart';
import '../../widgets/month_chart.dart';
import '../../widgets/investment_card.dart';
import '../../widgets/worth_bar.dart';
import '../../widgets/ui.dart';
import '../shared/accounts_screen.dart';
import '../shared/bills_screen.dart';
import '../shared/cash_hands.dart';
import '../shared/deliveries_screen.dart';
import '../shared/new_entry_screen.dart';
import '../shared/products_screen.dart';
import '../shared/report_screen.dart';
import '../shared/statement_screen.dart';
import 'activity_log_screen.dart';
import 'cattle_screen.dart';
import 'close_month_screen.dart';
import 'farm_setup_screen.dart';
import 'handovers_screen.dart';
import 'partner_farm_screen.dart';
import '../../state/session.dart';
import 'udhaar_registrations_screen.dart';
import 'users_screen.dart';

/// Sends the person to another tab by name.
///
/// By name rather than by number because the bottom bar is no longer a fixed
/// list — the master can switch parts of the farm off, and Orders may simply
/// not be there.
typedef GoTab = void Function(String tabId, {AccountsFilter? accountsFilter});

class MasterHome extends StatelessWidget {
  const MasterHome({super.key, required this.onGo});

  final GoTab onGo;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FarmStore>();
    final l = L.of(context);
    final f = store.features;
    final books = store.books;

    return PageBody(
      children: [
        const LangNotice(),
        const DecisionBanner(),
        // Money somebody says he has handed you. It cannot be scrolled
        // past, which on the free plan is the only notification there is.
        const TransferInbox(),
        const RefundCard(),
        HeroCard(
          label: l.t('Cash in hand'),
          value: rs(books.cash),
          // How the period is going, beside how much there is. The two
          // questions anybody asks at the gate, answered on one card.
          chip: HeroChip(
            label: shortRs(books.profit, signed: true),
            up: books.profit >= 0,
          ),
          note: books.withRider > 0
              ? l.t2('%s is still with the rider', rs(books.withRider))
              : l.t2('Made %s this period so far.', rs(books.profit)),
          trailing: Tag(monthShort(store.month.id), tone: TagTone.accent),
          // Whose hands it is in. The figure is the farm's whole cash, and
          // the only true answer to "what is it made of" is the list of
          // four men and what each of them is holding — where every row
          // now opens the entries it was counted from.
          onTap: () => onGo('partners'),
        ),
        const SizedBox(height: T.gap),

        // Two pairs of tiles: what the period has done, and what is still
        // owed either way. Colour carries the meaning — deep for money that
        // has moved, pale for money that has not.
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l.t('Sales'),
                value: rs(books.sales),
                tone: T.moneyIn,
                // Whose sales, once two farms' milk goes out together. The
                // tile shows the farm's own, because that is what the four
                // of them divide — and says so on its face, rather than
                // leaving somebody to wonder why it is short of the bills.
                note: books.otherFarmMilk > 0
                    ? l.t2('ours · %s billed', rs(books.billed))
                    : monthShort(store.month.id),
                onTap: () =>
                    onGo('accounts', accountsFilter: AccountsFilter.sales),
              ),
            ),
            const SizedBox(width: T.gap),
            Expanded(
              child: StatTile(
                label: l.t('Running costs'),
                value: rs(books.costs),
                tone: T.moneyOut,
                note: books.assetsBought > 0
                    ? l.t2('+ %s assets', rs(books.assetsBought))
                    : l.t('feed, salaries, bills'),
                onTap: () =>
                    onGo('accounts', accountsFilter: AccountsFilter.running),
              ),
            ),
          ],
        ),
        const SizedBox(height: T.gap),
        Row(
          children: [
            Expanded(
              child: StatTile(
                label: l.t('To receive'),
                value: rs(books.receivable),
                tone: T.moneyGet,
                note: l.t2('%s unpaid', store.receivablesDue.length),
                onTap: () =>
                    onGo('accounts', accountsFilter: AccountsFilter.receivable),
              ),
            ),
            const SizedBox(width: T.gap),
            Expanded(
              child: StatTile(
                label: l.t('To pay'),
                value: rs(books.payable),
                tone: T.moneyDue,
                note: l.t2('%s bills', store.payablesDue.length),
                onTap: () =>
                    onGo('accounts', accountsFilter: AccountsFilter.payable),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // The shape of the period, not just its totals. Four figures tell
        // you where the farm stands; the columns tell you which way it is
        // going, which is the thing a partner actually asks at the gate.
        DayChart(days: dayTotals(store.monthTxns)),
        const SizedBox(height: T.gap),

        // Which way the farm is going, which no figure on this page said.
        MonthChart(
          bars: periodBars(
            store.periods,
            open: store.month,
            books: books,
            shortName: monthShort,
          ),
        ),
        const SizedBox(height: T.gap),

        // And where its money actually sits, in one bar.
        WorthBar(money: store.money),
        const SizedBox(height: 20),

        SectionTitle(l.t('Do')),
        const SizedBox(height: 4),
        ActionGrid(tiles: _actions(context, store, l, f)),
        const SizedBox(height: 20),

        _PeriodCard(store: store),
        const SizedBox(height: 20),

        _MoneyCard(money: store.money),
        const SizedBox(height: 20),

        // What the four of them have in, under where the money went. The
        // card above opens at what came out of their pockets, which is the
        // figure the cash has to answer to; this one says what they own,
        // which grows every time somebody leaves their share in. Two
        // questions, two places, and neither pretending to be the other.
        InvestmentCard(partners: store.partners, ratios: store.ratios),
        const SizedBox(height: 20),

        SectionTitle(l.t('Needs attention')),
        const SizedBox(height: 4),
        ..._attention(context, store, l, f),
      ],
    );
  }

  List<ActionTile> _actions(
    BuildContext context,
    FarmStore store,
    L l,
    Features f,
  ) => [
    // Two doors, not one. The old single "New entry" opened a form that
    // then asked which of five kinds of entry this was — a question nobody
    // outside a ledger can answer. Which way the money went is a question
    // anybody can answer, so it is asked here, in the two colours money is
    // written in everywhere else in the app.
    ActionTile(
      icon: Icons.south_west_rounded,
      label: l.t('Money in'),
      tone: T.moneyIn,
      onTap: () =>
          _push(context, store, const NewEntryScreen(flow: MoneyFlow.incoming)),
    ),
    ActionTile(
      icon: Icons.north_east_rounded,
      label: l.t('Money out'),
      tone: T.moneyOut,
      onTap: () =>
          _push(context, store, const NewEntryScreen(flow: MoneyFlow.outgoing)),
    ),
    // Money moving between the four of them. Neither in nor out of the
    // farm, which is why it is its own door rather than a kind of entry.
    ActionTile(
      icon: Icons.swap_horiz,
      label: l.t('Transfer'),
      tone: T.accent600,
      onTap: () => showHandover(context),
    ),
    if (f.rider)
      ActionTile(
        icon: Icons.local_shipping_outlined,
        label: l.t('Round'),
        tone: T.moneyIn,
        badge: store.roundLeft,
        onTap: () => _push(context, store, const DeliveriesScreen()),
      ),
    if (f.khaata)
      ActionTile(
        icon: Icons.receipt_outlined,
        label: l.t('Khaata bills'),
        tone: T.moneyGet,
        badge: store.unpaidBills.length,
        onTap: () => _push(context, store, const BillsScreen()),
      ),
    if (f.khaata)
      ActionTile(
        icon: Icons.handshake_outlined,
        label: l.t('Khaata sign-ups'),
        tone: T.moneyDue,
        badge: store.pendingUdhaar.length,
        onTap: () => _push(context, store, const UdhaarRegistrationsScreen()),
      ),
    if (f.rider)
      ActionTile(
        icon: Icons.account_balance_wallet_outlined,
        label: l.t('Handover'),
        tone: T.accent700,
        badge: store.handoversWaiting.length,
        onTap: () => _push(context, store, const HandoversScreen()),
      ),
    if (f.cattle)
      ActionTile(
        drawn: const CattleIcon(size: 22, color: Color(0xFF6544B0)),
        label: l.t('Cattle'),
        tone: const Color(0xFF6544B0),
        badge: store.dueChecks.length,
        onTap: () => _push(context, store, const CattleScreen()),
      ),

    // The other farm, on the front page rather than two taps inside
    // More.
    //
    // His milk goes out with the farm's every day and his account moves
    // with it, so what he is owed changes daily — and a running account
    // nobody passes on the way to anything else is one nobody reads. The
    // farm asked for the door to be here, and it is the same reason the
    // round and the bills are here: a figure that moves every day
    // belongs where it is walked past.
    //
    // Named for him rather than labelled 'The other farm', because the
    // four of them call him by his name and a tile that does not is a
    // tile they have to translate.
    if (f.partnerFarm)
      ActionTile(
        icon: Icons.handshake_outlined,
        label: context.watch<Session>().settings.partnerFarmName,
        tone: T.accent600,
        onTap: () => _push(context, store, const PartnerFarmScreen()),
      ),
    ActionTile(
      icon: Icons.bar_chart,
      label: l.t('Report'),
      tone: T.moneyIn,
      onTap: () => _push(context, store, const ReportScreen()),
    ),
    ActionTile(
      icon: Icons.receipt_long_outlined,
      label: l.t('Statement'),
      tone: T.accent700,
      onTap: () => _push(context, store, const StatementScreen()),
    ),
    ActionTile(
      icon: Icons.sell_outlined,
      label: l.t('Rates'),
      tone: T.accent500,
      onTap: () =>
          _push(context, store, const ProductsScreen(asSubScreen: true)),
    ),
    ActionTile(
      icon: Icons.manage_accounts_outlined,
      label: l.t('Users'),
      tone: T.n600,
      badge: store.pendingUsers.length,
      onTap: () => _push(context, store, const UsersScreen()),
    ),
    // The Sheet keeps up on its own, but the farm reads it and sometimes
    // wants it brought up to date now — and it was three taps deep.
    ActionTile(
      icon: Icons.table_chart_outlined,
      label: l.t('Google Sheet'),
      tone: T.moneyIn,
      onTap: () => _push(context, store, const FarmSetupScreen()),
    ),
    ActionTile(
      icon: Icons.history,
      label: l.t('Activity log'),
      tone: T.moneyDue,
      onTap: () => _push(context, store, const ActivityLogScreen()),
    ),
  ];

  List<Widget> _attention(
    BuildContext context,
    FarmStore store,
    L l,
    Features f,
  ) {
    final rows = <Widget>[];

    if (f.orders) {
      for (final o in store.pendingOrders) {
        rows.add(
          _AttentionRow(
            tag: l.t('Order'),
            tone: TagTone.warn,
            text: '#${o.number} · ${o.customerName} · ${rs(o.total)}',
            meta: o.itemsText,
            onTap: () => onGo('orders'),
          ),
        );
      }
    }
    if (f.khaata) {
      for (final u in store.pendingUdhaar) {
        rows.add(
          _AttentionRow(
            tag: l.t('Khaata'),
            tone: TagTone.warn,
            text: l.t2('%s wants a monthly account', u.name),
            meta:
                '${qty(u.litresPerDay)} L/day · ${rs(u.monthlyEstimate)} '
                '${l.t('a month')}',
            onTap: () =>
                _push(context, store, const UdhaarRegistrationsScreen()),
          ),
        );
      }
    }
    for (final u in store.pendingUsers) {
      rows.add(
        _AttentionRow(
          tag: l.t('User'),
          tone: TagTone.neutral,
          text: l.t2('%s signed up', u.name),
          meta: u.email,
          onTap: () => _push(context, store, const UsersScreen()),
        ),
      );
    }
    for (final t in store.payablesDue) {
      rows.add(
        _AttentionRow(
          tag: l.t('To pay'),
          tone: TagTone.bad,
          text: '${t.party} · ${rs(t.amount)}',
          meta: '${t.category} · ${fmtDate(t.date)}',
          onTap: () => onGo('accounts', accountsFilter: AccountsFilter.payable),
        ),
      );
    }

    if (rows.isEmpty) {
      return [EmptyNote(l.t('Nothing waiting. The farm is up to date.'))];
    }
    return rows;
  }

  void _push(BuildContext context, FarmStore store, Widget screen) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MultiProvider(
            providers: [
              ChangeNotifierProvider<FarmStore>.value(value: store),
              ChangeNotifierProvider<RoundData>.value(value: store),
            ],
            child: screen,
          ),
        ),
      );
}

/// What the open period has earned, and the way out of it.
class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.store});

  final FarmStore store;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final books = store.books;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Kicker(l.t('Earned, not held'))),
              Tag(monthName(store.month.id), tone: TagTone.accent),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rs(books.profit),
            style: T.num28.copyWith(
              color: books.profit < 0 ? T.moneyOut : T.moneyIn,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l.t('Sales')} ${rs(books.sales)} − ${l.t('costs')} '
            '${rs(books.costs)}',
            style: T.meta,
          ),
          // What was taken out before those two figures, said out loud.
          //
          // The money really passed through the farm's hands, so leaving it
          // unmentioned would read as the figures being wrong. Named here,
          // the sum works: the farm billed more and paid more than this,
          // and the difference belongs to the other farm.
          if (books.hasOtherFarm) ...[
            const SizedBox(height: 4),
            Text(
              l.t3(
                'The other farm is out of both: %s of the milk and %s of '
                'what was bought',
                rs(books.otherFarmMilk),
                rs(books.otherFarmSpent),
              ),
              style: T.meta,
            ),
          ],
          if (books.assetsBought > 0) ...[
            const SizedBox(height: 2),
            Text(
              l.t2(
                '%s of cattle & equipment bought is not counted here — the '
                'farm still owns it.',
                rs(books.assetsBought),
              ),
              style: T.meta,
            ),
          ],
          if (books.profit < 0) ...[
            const SizedBox(height: 6),
            Text(
              l.t2(
                'This period has spent more than it has sold. That is not '
                'money lost — the farm still holds %s in cash. It is normal '
                'while stocking up: feed is bought in one go and eaten over '
                'months, while milk sells a little each day.',
                rs(books.cash),
              ),
              style: T.meta.copyWith(color: T.accent700),
            ),
          ],
          const SizedBox(height: 12),
          RatioBar(
            fraction: books.profitBar,
            color: books.profit < 0 ? T.moneyOut : T.moneyIn,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: store.sealedPeriod == null
                ? l.t('Work out shares')
                : l.t2(
                    '%s is out for decisions',
                    periodLabel(store.sealedPeriod!, short: true),
                  ),
            icon: store.sealedPeriod == null
                ? Icons.pie_chart_outline
                : Icons.how_to_vote_outlined,
            onPressed: store.partners.isEmpty
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: store,
                        child: const CloseMonthScreen(),
                      ),
                    ),
                  ),
          ),
          if (store.partners.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              l.t(
                'Add co-founders before closing a period — there is nobody to '
                'share the profit with yet.',
              ),
              style: T.meta,
            ),
          ],
        ],
      ),
    );
  }
}

/// The whole route the farm's money has taken, laid out so the closing figure
/// can be checked line by line instead of taken on trust.
class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.money});

  final MoneySummary money;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Two things a figure can be a share of. What the co-founders put in is
    // what the money above the line came out of; what was sold is what the
    // money below it is measured against. Anything measured against the
    // wrong one would be a percentage of nothing in particular.
    final capital = money.capital;
    final sales = money.sales + money.otherIncome;

    return RegCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(l.t('Where the money is')),
          const SizedBox(height: 12),
          _MoneyLine(
            label: l.t('Co-founders put in'),
            value: money.capital,
            tone: T.moneyIn,
          ),
          _MoneyLine(
            label: l.t('Cattle & equipment owned'),
            value: -money.assets,
            note: l.t('money that turned into animals, not money spent'),
            tone: T.moneyOut,
            outOf: capital,
          ),
          _MoneyLine(
            label: l.t('Running costs so far'),
            value: -money.runningCosts,
            note: l.t('feed, salaries, bills'),
            tone: T.moneyOut,
            outOf: sales,
          ),
          _MoneyLine(
            label: l.t('Sales so far'),
            value: money.sales,
            tone: T.moneyIn,
          ),
          // Money in that no sale accounts for. The other side of a rent
          // paid straight out, and counted the same way round.
          if (money.otherIncome > 0)
            _MoneyLine(
              label: l.t('Other money in'),
              value: money.otherIncome,
              note: l.t('receipts with no sale booked against them'),
              tone: T.moneyIn,
              outOf: sales,
            ),
          // Not a cost, but the cash is gone all the same. Without this line
          // the four above it stop adding up to the figure below, from the
          // first time anybody takes their share out.
          if (money.paidOut > 0)
            _MoneyLine(
              label: l.t('Paid out to co-founders'),
              value: -money.paidOut,
              note: l.t('their share of the profit'),
              tone: T.moneyOut,
              outOf: sales,
            ),
          const Divider(height: 20),
          _MoneyLine(
            label: l.t('Cash in hand'),
            value: money.cash,
            strong: true,
            tone: T.text,
            outOf: capital,
          ),
          if (money.withRider > 0)
            _MoneyLine(
              label: l.t('With the rider'),
              value: money.withRider,
              note: l.t('taken at doors, not handed in yet'),
              tone: T.moneyGet,
              outOf: sales,
            ),
          if (money.receivable > 0)
            _MoneyLine(
              label: l.t('Still to collect'),
              value: money.receivable,
              tone: T.moneyGet,
              outOf: sales,
            ),
          if (money.payable > 0)
            _MoneyLine(
              label: l.t('Still to pay'),
              value: -money.payable,
              tone: T.moneyDue,
              outOf: money.runningCosts,
            ),
          // In the box, and owed to the four of them. Not taken off the cash
          // above, because it was never added to it — a share kept in moves
          // no money, it only puts a name on money already there. It is here
          // so that a big closing figure is not mistaken for a big figure to
          // spend.
          if (money.profitHeld != 0)
            _MoneyLine(
              label: l.t('Of that, the co-founders'),
              value: money.profitHeld,
              note: l.t('profit they have earned and left in the farm'),
              tone: T.accent700,
              outOf: capital,
            ),
          // Out of the box and still the farm's. The other way round from an
          // advance, and it has to be said or the figures stop agreeing.
          if (money.loansOut > 0)
            _MoneyLine(
              label: l.t('Lent to co-founders'),
              value: money.loansOut,
              note: l.t('out of the cash, and still owed to the farm'),
              tone: T.moneyGet,
              outOf: capital,
            ),
          // The same shape as a loan to a co-founder: the farm's own money,
          // out of the box, waiting to come back. Peshgi to a labourer, a
          // deposit left with a supplier.
          if (money.securitiesOut > 0)
            _MoneyLine(
              label: l.t('Security paid out'),
              value: money.securitiesOut,
              note: l.t('out of the cash, and still owed to the farm'),
              tone: T.moneyGet,
              outOf: capital,
            ),
          // The same shape again, one rung down: money handed to a farm hand
          // before his wage. It is not a cost — the wage is the cost, in the
          // month he worked — so it sits out here with the loans until the
          // wage takes it back. It was in [MoneySummary.farmMoney] from the
          // start and had no line of its own, which is how a figure ends up
          // on a card with nothing on the page accounting for it.
          if (money.wagesAdvanced > 0)
            _MoneyLine(
              label: l.t('Advance against wages'),
              value: money.wagesAdvanced,
              note: l.t('out of the cash, and coming back off a wage'),
              tone: T.moneyGet,
              outOf: capital,
            ),
          // In the box, but not the farm's. It goes back when a contract
          // ends, so it is never counted as anything the farm has made.
          if (money.securitiesHeld > 0)
            _MoneyLine(
              label: l.t('Security held'),
              value: -money.securitiesHeld,
              note: money.guaranteedForOtherFarm > 0
                  // The promise is bigger than the box. Said on this line
                  // rather than as a line of its own, because a figure in
                  // the column would have to come off the cash — and this
                  // money never came into it. See
                  // [FarmStore.guaranteedForOtherFarm].
                  ? l.t3(
                      'customers\' money, back when a contract ends · and %s '
                      'more guaranteed for %s, which never came into the box',
                      rs(money.guaranteedForOtherFarm),
                      money.otherFarmName,
                    )
                  : l.t(
                      'money that belongs to customers, and goes back when a '
                      'contract ends',
                    ),
              tone: T.moneyDue,
            ),
          const SizedBox(height: 12),
          BalanceCheck(money: money),
        ],
      ),
    );
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.label,
    required this.value,
    required this.tone,
    this.note,
    this.strong = false,
    this.outOf = 0,
  });

  final String label;
  final num value;
  final Color tone;
  final String? note;
  final bool strong;

  /// What this figure is a share of — the capital, or the sales. Zero leaves
  /// the share off, for a line that is not a part of anything.
  ///
  /// A rupee figure on its own says how much. It does not say whether that is
  /// most of the money or a corner of it, and that is usually the question:
  /// thirty lakh of buffalo means one thing on a farm of forty-five and
  /// another on a farm of three hundred.
  final num outOf;

  String? get _share {
    if (outOf <= 0 || value == 0) return null;
    final pc = (value.abs() / outOf.abs() * 100).round();
    return pc < 1 ? '<1%' : '$pc%';
  }

  @override
  Widget build(BuildContext context) {
    final share = _share;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: strong ? T.cardTitle : T.body),
                if (note != null)
                  Text(note!, style: T.meta.copyWith(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value < 0 ? '− ${rs(value.abs())}' : rs(value),
                style: (strong ? T.num22 : T.bodyMid).copyWith(color: tone),
              ),
              if (share != null)
                Text(
                  share,
                  style: T.meta.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({
    required this.tag,
    required this.tone,
    required this.text,
    required this.meta,
    required this.onTap,
  });

  final String tag;
  final TagTone tone;
  final String text;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: RegCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      child: Row(
        children: [
          Tag(tag, tone: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: T.bodyMid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  meta,
                  style: T.meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: T.n500),
        ],
      ),
    ),
  );
}
