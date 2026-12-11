import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/accounting.dart';
import '../../services/employee_repo.dart';
import '../../services/month_repo.dart';
import '../../services/partner_farm_repo.dart';
import '../../services/contribution_repo.dart';
import '../../services/txn_repo.dart';
import '../../state/farm_store.dart';
import '../../state/session.dart';
import '../../theme/tokens.dart';
import '../../util/money.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/category_field.dart';
import '../../widgets/party_field.dart';
import '../../widgets/photo.dart';
import '../../widgets/salary_picker.dart';
import '../../widgets/ui.dart';

/// One form for every kind of money that moves, opened in one of two
/// directions.
///
/// It used to open on five buttons — Sale, Purchase, Expense, Receipt,
/// Payment — and the farm said plainly that the five words did not tell
/// anybody what they did. They were right. The difference between them is
/// not a difference between things that happen on a farm; it is a difference
/// in what the books do afterwards, and no button can carry that.
///
/// So the question the form asks is the one the person can answer without
/// being taught anything: did the money come in, or did it go out. The
/// heading decides the rest — see [MoneyFlow.typeOf] — and a line under it
/// says out loud what this entry is about to do to the profit.
class NewEntryScreen extends StatefulWidget {
  const NewEntryScreen({super.key, required this.flow});

  final MoneyFlow flow;

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  late String _category = widget.flow.categories.first;

  /// What the books will record this as, worked out from the heading rather
  /// than asked. A typed heading falls back to earned or spent, whichever
  /// way the money went.
  TxnType get _type => widget.flow.typeOf(_category);

  /// Set only when the category was written out rather than picked, because
  /// only then is there no list to read the answer off. See [Txn.capital].
  bool? _capital;
  String _unit = 'L';

  /// Which milking, on a milk entry. Null until picked, and save refuses
  /// while it is — see [_shiftNeeded].
  MilkShift? _shift;

  /// Left unanswered unless the master has said the farm may be trusted
  /// to change a filled-in answer. See [Insists].
  bool? _paid;

  /// Whether a save has been tried and turned back.
  ///
  /// Nothing is marked as missing before the farm has asked for it. After
  /// that the unanswered questions wear it, because "fill that in first" at
  /// the bottom of a long form does not say which.
  bool _tried = false;
  PayVia _payVia = PayVia.cash;
  bool _busy = false;

  /// Which day the entry is for. Today unless somebody says otherwise.
  ///
  /// Two dates are kept on every entry and this is the one that matters to
  /// the books: the day the milk went out or the feed came in. The other is
  /// the moment this form was saved, which the app writes itself and nobody
  /// can type over — so an entry put in two days late reads as what it is,
  /// Monday's trade written on Wednesday.
  DateTime _day = DateTime.now();

  /// The receipt that came with the money, if there was one.
  File? _receipt;

  final _party = TextEditingController();
  final _qty = TextEditingController();

  /// How many of [_qty]'s litres are the other farm's.
  ///
  /// Asked beside the farm's own, in its own colour, on a milk sale while
  /// the other farm is running. Typed in litres and not in rupees, because
  /// litres is what the man at the gate counts — the rupees follow from the
  /// rate and nobody has to work them out.
  /// The farm's own litres, in a box of its own beside his.
  ///
  /// The farm reads its sheet across: a Char Yar column and a Samad column
  /// side by side, and it types what each column says. Asked for the total
  /// and then "how many of those are his", somebody has to do the
  /// subtraction in his head before he can type anything — and the one
  /// mistake nobody catches is a subtraction nobody wrote down.
  final _ourQty = TextEditingController();
  final _otherQty = TextEditingController();
  final _rate = TextEditingController();
  final _total = TextEditingController();
  final _note = TextEditingController();

  /// The other farm's part of this bill, read off the bill rather than
  /// worked out. The split is different every time — eight man of booh
  /// against eighteen on one bill, half and half on the rent — so no ratio
  /// the app could hold would be right twice. Empty means none of it is his.
  /// The farm's own rupees on a bill the two of them share.
  ///
  /// The rupee twin of [_ourQty], for everything that is not litres —
  /// feed, rent, a bill split some other way. Same reason: two columns
  /// typed as two columns.
  final _ourAmt = TextEditingController();
  final _otherFarm = TextEditingController();

  /// What his share is usually for, which the direction decides: feed on a
  /// bill the farm paid, his milk money on a sale it took in. Set once, so
  /// changing the heading afterwards does not undo what somebody picked.
  late FarmReason _otherFarmFor = _incoming
      ? FarmReason.milkMoney
      : FarmReason.feed;

  /// Whether the money is coming in, which decides which way his share
  /// points and how the line under the box reads.
  bool get _incoming => widget.flow == MoneyFlow.incoming;

  /// Starts empty, and the farm asked for that: nothing in this form is
  /// filled in for somebody, because a figure nobody chose is a figure
  /// nobody checked.
  ///
  /// The one exception is a man who has said out loud that he is working as
  /// the farm's account. That is not the app guessing — it is him having
  /// answered this question already, on a switch he can see across the top
  /// of every page for as long as it is on.
  final _handledBy = TextEditingController();

  /// Guards the qty/rate/total loop so each edit only drives the others once.
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _crewWatch = EmployeeRepo.watch().listen((crew) {
      if (mounted) setState(() => _crew = crew);
    });

    // The hands he has said he is working as. Only when he has said it —
    // see [_handledBy]. Still a field he can type over, like every other.
    final session = context.read<Session>();
    if (session.asFarm) _handledBy.text = session.handsOf;
  }

  @override
  void dispose() {
    _crewWatch?.cancel();
    _party.dispose();
    _qty.dispose();
    _ourQty.dispose();
    _otherQty.dispose();
    _rate.dispose();
    _total.dispose();
    _note.dispose();
    _ourAmt.dispose();
    _otherFarm.dispose();
    _handledBy.dispose();
    _wage.dispose();
    _advCut.dispose();
    _loanCut.dispose();
    super.dispose();
  }

  /// What the entry comes to, and the only place it is read from.
  ///
  /// The two farm boxes write into the total rather than standing beside
  /// it as a second answer. One figure, one box, however it got there —
  /// two sums that agree today are the ones this app has been bitten by
  /// every time, right up until they did not.
  num get _amount => num.tryParse(_total.text.trim()) ?? 0;

  /// The month a wage belongs to, kept apart from the day it goes out.
  ///
  /// October's wage is October's whether it is handed over on the 31st, on
  /// the 1st, or — when the farm is busy — on the 5th of November. Null
  /// until somebody moves it, when it follows the guess below.
  DateTime? _payMonth;

  /// Paying in the first days of a month almost always means the month just
  /// gone. Almost always is not always, so the card lets it be moved.
  DateTime get _wageMonth =>
      _payMonth ??
      (_when.day <= 10
          ? DateTime(_when.year, _when.month - 1, 1)
          : DateTime(_when.year, _when.month, 1));

  /// The man this wage is for, where the name on screen is one of the
  /// crew. Null while nobody is picked, or when the name is somebody who
  /// is not on the wage list.
  Employee? get _wageMan => _crew
      .where((e) => partyKey(e.name) == partyKey(_party.text.trim()))
      .firstOrNull;

  /// The run on screen, end to end — his, not the calendar's.
  ///
  /// A man taken on the 20th is paid 20th to 19th and the slip reads him
  /// that way, so the form has to ask on the same run. Asked on the
  /// calendar month instead, the form would hand over a figure the slip
  /// never shows, which is the one bug this field exists to stop. With
  /// nobody picked yet there is no run to ask on, so it falls back to the
  /// calendar month — and for a man taken on the first they are the same
  /// thing anyway.
  DateTime get _payStart =>
      _wageMan?.cycleEndingIn(_wageMonth).from ??
      DateTime(_wageMonth.year, _wageMonth.month, 1);

  DateTime get _payEnd =>
      _wageMan?.cycleEndingIn(_wageMonth).to ??
      DateTime(_wageMonth.year, _wageMonth.month + 1, 0);

  /// What he still owes against advances already drawn — all of them, not
  /// only this month's. An advance is a debt until it is recovered; see
  /// [advanceOwed].
  num _owesBy(Employee who) =>
      advanceOwed(context.read<FarmStore>().ledger, who: who.name);

  /// How much of that debt this wage is taking off, as typed — held to
  /// what he owes and to what the wage can carry. See [advanceComingOff].
  /// What the row says, under the figure.
  ///
  /// On a wage that had an advance come off it, the farm's own words
  /// first and whatever was typed after — because what a man was handed
  /// is the thing somebody will come back to this row for.
  String _noteOn({required bool wage, required num took, required num handed}) {
    final said = _note.text.trim();
    if (!wage || took <= 0) return said;
    final own = '${rs(took)} advance taken back · ${rs(handed)} handed over';
    return said.isEmpty ? own : '$own · $said';
  }

  /// This month's wage as typed, never below nothing.
  num get _wageSaid {
    final said = num.tryParse(_wage.text.trim()) ?? 0;
    return said < 0 ? 0 : said;
  }

  num _cutFor(Employee who) => advanceComingOff(
    asked: num.tryParse(_advCut.text.trim()) ?? 0,
    owed: _owesBy(who),
    wage: _wageSaid,
  );

  /// What the saved wage says it recovered — the same figure the card
  /// showed, worked out by the same function.
  num get _cutSaved {
    final who = _crew
        .where((e) => partyKey(e.name) == partyKey(_party.text.trim()))
        .firstOrNull;
    return who == null ? 0 : _cutFor(who);
  }

  /// What he still owes against loans — the advance's twin, kept apart
  /// because the farm keeps them apart.
  num _owesLoanBy(Employee who) =>
      staffLoanOwed(context.read<FarmStore>().ledger, who: who.name);

  /// The instalment agreed when the loan was given, offered in the box.
  num _loanMonthlyBy(Employee who) => who.loanMonthly;

  /// What this wage can actually take off his loan: never more than he
  /// owes, and never more than is left of the wage once the advance has
  /// had its share.
  num get _loanCutSaved {
    final asked = num.tryParse(_loanCut.text.trim()) ?? 0;
    if (asked <= 0) return 0;
    final who = _crew
        .where((e) => partyKey(e.name) == partyKey(_party.text.trim()))
        .firstOrNull;
    if (who == null) return 0;
    final owing = _owesLoanBy(who);
    final room = _amount - _cutSaved;
    final cap = owing < room ? owing : room;
    return asked > cap ? (cap < 0 ? 0 : cap) : asked;
  }

  /// What has already gone out against the month on screen.
  num _wagePaid(Employee who) => wagePaidSoFar(
    context.read<FarmStore>().ledger,
    who: who.name,
    wageFor: _wageKey,
    from: _payStart,
    to: _payEnd,
  );

  /// The month on screen, as the entry will carry it.
  String get _wageKey =>
      '${_wageMonth.year}-${_wageMonth.month.toString().padLeft(2, '0')}';

  bool _wageDone(Employee who) => wagePaidIn(
    context.read<FarmStore>().ledger,
    who: who.name,
    from: _payStart,
    to: _payEnd,
  );

  /// What is actually handed over: the wage for the days being paid for,
  /// less what he has already drawn against them, and never less than
  /// nothing.
  /// The men the farm pays a wage to.
  ///
  /// Held here so the name box can offer them the moment Salaries is
  /// picked, before a letter has been typed. The ordinary list of names is
  /// built from whoever the farm has traded with, so a man taken on last
  /// week and not yet paid was not in it and tapping the box showed
  /// nothing.
  List<Employee> _crew = const [];
  StreamSubscription<List<Employee>>? _crewWatch;

  /// Everyone who could be on the other end of a wage: those still here,
  /// and those who left with a last month still to be paid.
  List<String> get _crewNames => [
    for (final e in _crew)
      if (e.isWorking || e.daysOnIn(_payStart, _payEnd) > 0) e.name,
  ];

  bool get _aboutAWage =>
      _category == salariesCategory || _category == salaryAdvanceCategory;

  /// Whether the co-founder named above paid for this out of his own
  /// pocket.
  ///
  /// The farm's way of working, and the thing it was doing on a second
  /// screen: a man buys the feed with his own money and afterwards that
  /// amount goes onto what he has put into the farm. Done over there the
  /// line stood on its own, tied to nothing — so correcting the entry
  /// never moved it, and an evening went on 550 that would not budge.
  ///
  /// Asked here, the line is tied to this entry. Change whose entry it is
  /// and the money is asked about with it.
  bool _ownMoney = false;

  /// The co-founder named in "Paid by", if the name is one of theirs.
  Partner? get _payer {
    final said = _handledBy.text.trim();
    if (said.isEmpty) return null;
    return context
        .read<FarmStore>()
        .partners
        .where((p) => partyKey(p.name) == partyKey(said))
        .firstOrNull;
  }

  /// Whether this entry is the kind a man can pay for out of his own
  /// pocket: something going out, that is not money being handed on.
  bool get _canBeOwnMoney =>
      !_type.isIncoming && !_type.isSettlement && _payer != null;

  /// What this month's wage comes to, typed.
  ///
  /// The form worked it out — his record times the days of the window,
  /// less a tap for each day off — and the farm asked for that to go. A
  /// wage is settled between two men, and a figure the app argues about
  /// is one somebody works around.
  final _wage = TextEditingController();

  /// How much of his standing advance this wage takes off.
  ///
  /// Offered in full when the man is picked and then theirs to change. The
  /// farm asked for exactly this — "16k advance di hy, user choose kar sake
  /// ke is month kitni deduction ho, baqi next month carry forward" — and
  /// it is also the only way an advance larger than one month's wage can be
  /// recovered at all.
  final _advCut = TextEditingController();
  final _loanCut = TextEditingController();

  /// Something the farm keeps. Off the list when it was picked off the list,
  /// and off what was said at the time when it was written out.
  bool get _isAsset => _capital ?? assetCategories.contains(_category);

  /// What the farm calls the other farm, for the heading on its box.
  String get _otherFarmName => context.read<Session>().settings.partnerFarmName;

  /// Asked on money going out, and on a milk sale coming in.
  ///
  /// Money out, because the farm buys his feed on its own bill and pays
  /// the rent on a place they share. A milk sale in, because the daily
  /// sale is entered here and some of those litres are his.
  ///
  /// Not on anything else coming in. A khaata receipt is money against a
  /// bill, and his part of that bill was already said on the days behind
  /// it — see [Delivery.otherLitres]. Asking again here would put the same
  /// milk on his account twice.
  bool get _otherFarmAsked {
    if (!context.read<Session>().features.partnerFarm) return false;
    if (widget.flow == MoneyFlow.outgoing) return true;
    return _type == TxnType.sale && _category == milkCategory;
  }

  /// Which way his share points, which the direction of the money decides.
  ///
  /// Money the farm paid out is money he owes it back. Money the farm took
  /// in for his milk is money it owes him — it is holding his cash, not
  /// earning it.
  FarmSide get _otherFarmSide =>
      widget.flow == MoneyFlow.outgoing ? FarmSide.heOwesUs : FarmSide.weOweHim;

  /// Whether this entry asks for his litres rather than his rupees.
  ///
  /// Milk coming in, and only then. Litres times the rate is exact — the
  /// buyer pays one rate for the lot — so his share works itself out and
  /// the farm types what it counted at the gate.
  ///
  /// Money going out is the other case and stays in rupees. The farm said
  /// it reads that share off each bill, and a bill of feed is not litres
  /// of anything: eight man of booh against eighteen on one bill, half and
  /// half on the rent. See the money-out box below.
  bool get _otherFarmInLitres =>
      _otherFarmAsked && _incoming && !_type.isSettlement;

  /// His litres, never more than the day's own.
  ///
  /// All of them when the farm said the load was all his, which is why
  /// that answer asks for no second figure: the one in the box above is
  /// already the answer to both questions.
  num get _otherFarmLitres {
    if (!_otherFarmInLitres) return 0;
    final typed = num.tryParse(_otherQty.text.trim()) ?? 0;
    return typed > 0 ? typed : 0;
  }

  /// Everything that went out, both farms' together.
  ///
  /// Added up from the two boxes where the two farms are asked for
  /// separately, and read off the one box where they are not. Added and
  /// never typed: a total somebody can type over is a total that can
  /// disagree with the halves printed right above it.
  num get _allLitres => _otherFarmInLitres
      ? _ourLitres + _otherFarmLitres
      : (num.tryParse(_qty.text.trim()) ?? 0);

  /// The farm's own litres, as typed.
  num get _ourLitres {
    if (!_otherFarmInLitres) return num.tryParse(_qty.text.trim()) ?? 0;
    final typed = num.tryParse(_ourQty.text.trim()) ?? 0;
    return typed > 0 ? typed : 0;
  }

  /// His rupees on a bill, as typed — for everything that is not litres.
  num get _otherFarmAmt {
    final typed = num.tryParse(_otherFarm.text.trim()) ?? 0;
    return typed > 0 ? typed : 0;
  }

  /// The farm's own rupees on that same bill.
  num get _ourAmount {
    final typed = num.tryParse(_ourAmt.text.trim()) ?? 0;
    return typed > 0 ? typed : 0;
  }

  /// True where the two farms are each asked for their own rupees.
  ///
  /// Everything the other farm shares that is not litres: feed, rent, a
  /// bill split some way of its own. The farm reads that share off the
  /// bill itself and never off a ratio — it differs bill to bill.
  bool get _otherFarmInRupees => _otherFarmAsked && !_otherFarmInLitres;

  /// Both farms' rupees together, where they are asked for separately.
  num get _bothAmount => _ourAmount + _otherFarmAmt;

  /// Whether either of the two farm boxes has anything in it.
  ///
  /// Nothing typed in either means the entry is not shared at all, and
  /// the total goes back to being the farm's own single box — filling one
  /// box must leave the other alone and must not take the whole entry
  /// over.
  bool get _splitTyped =>
      _ourAmt.text.trim().isNotEmpty || _otherFarm.text.trim().isNotEmpty;

  /// His part of this entry, or zero when the box is empty or not a number.
  ///
  /// Never more than the entry itself: a share larger than the bill would
  /// put a figure on his account that no paper backs.
  ///
  /// On milk it comes off his litres at the day's own rate, because that
  /// is what he is owed and the farm should not be made to work it out.
  /// Rounded to the rupee: the account is kept in rupees and a third of a
  /// paisa carried down a year of entries is a figure nobody can check.
  num get _otherFarmShare {
    if (_otherFarmInLitres) {
      final rate = num.tryParse(_rate.text.trim()) ?? 0;
      final his = (_otherFarmLitres * rate).round();
      return his > _amount ? _amount : his;
    }
    final typed = _otherFarmAmt;
    if (typed <= 0) return 0;
    return typed > _amount ? _amount : typed;
  }

  /// True when this entry is milk moving in or out, and so has to say which
  /// milking it came from.
  bool get _shiftNeeded =>
      (_type == TxnType.sale && _category == milkCategory) ||
      (_type == TxnType.purchase && _category == milkBoughtInCategory);

  /// Either farm's box typed in: the total is what the two come to.
  ///
  /// Written here rather than in the boxes, so the two of them cannot
  /// come to disagree about what adding up means.
  void _fromFarmBoxes() {
    if (_syncing) return;
    _syncing = true;
    if (_otherFarmInLitres) {
      final both = _ourLitres + _otherFarmLitres;
      _qty.text = both <= 0
          ? ''
          : (both % 1 == 0 ? both.toInt().toString() : both.toString());
      final r = num.tryParse(_rate.text.trim());
      if (r != null && both > 0) {
        final t = both * r;
        _total.text = t % 1 == 0 ? t.toInt().toString() : t.toStringAsFixed(2);
      }
    } else if (_splitTyped) {
      final both = _bothAmount;
      _total.text = both <= 0
          ? ''
          : (both % 1 == 0 ? both.toInt().toString() : both.toString());
    }
    _syncing = false;
    setState(() {});
  }

  /// Quantity times rate fills the total.
  void _fromQtyRate() {
    if (_syncing) return;
    final q = _otherFarmInLitres ? _allLitres : num.tryParse(_qty.text.trim());
    final r = num.tryParse(_rate.text.trim());
    if (q == null || r == null) return;
    _syncing = true;
    _total.text = (q * r) % 1 == 0
        ? (q * r).toInt().toString()
        : (q * r).toStringAsFixed(2);
    _syncing = false;
    setState(() {});
  }

  /// Editing the total back-solves the rate — that is how bulk pricing is
  /// entered ("240 litres for Rs 45,000").
  void _fromTotal() {
    if (_syncing) return;
    final q = num.tryParse(_qty.text.trim());
    final t = num.tryParse(_total.text.trim());
    setState(() {});
    if (q == null || q == 0 || t == null) return;
    _syncing = true;
    final rate = t / q;
    _rate.text = rate % 1 == 0
        ? rate.toInt().toString()
        : rate.toStringAsFixed(2);
    _syncing = false;
  }

  Future<void> _pickReceipt(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      // Big enough that an account number on a bank slip survives, and
      // shrunk properly once it is read — see [PhotoKind.receipt].
      maxWidth: 2000,
      imageQuality: 88,
    );
    if (picked == null || !mounted) return;
    setState(() => _receipt = File(picked.path));
  }

  bool get _isToday => _sameDay(_day, DateTime.now());

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The day the entry carries, with a time of day on it.
  ///
  /// Today's entries are stamped with the clock, so a morning sale and an
  /// evening one stay in the order they happened. A day gone by is stamped at
  /// noon: the hour is not known and pretending to it would put a back-dated
  /// entry either side of entries written at the time for no reason.
  DateTime get _when =>
      _isToday ? DateTime.now() : DateTime(_day.year, _day.month, _day.day, 12);

  /// How far back this person may date an entry.
  ///
  /// A founder may go back to the start of the period that is open — far
  /// enough for the milk nobody wrote down on Tuesday, and no further. The
  /// day before that belongs to a period whose figures have been sent round
  /// and agreed, and an entry appearing inside it would change a statement
  /// four people have already read. The master can go further back, because
  /// somebody has to be able to.
  DateTime _floor(FarmStore store, bool isMaster) {
    if (isMaster) {
      final now = DateTime.now();
      return DateTime(now.year - 2, now.month, now.day);
    }
    return periodFirstDay(store.month);
  }

  Future<void> _pickDay(FarmStore store, bool isMaster) async {
    final now = DateTime.now();
    final floor = _floor(store, isMaster);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.isBefore(floor) ? floor : _day,
      firstDate: floor,
      // Nothing is dated forward. Milk that has not been sold is not an
      // entry.
      lastDate: now,
      helpText: 'Which day is this for?',
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  void _setCategory(String category, bool? capital) {
    setState(() {
      _category = category;
      _capital = capital;
      // A receipt or a payment settles rather than owes, so there is no
      // credit side to it — the money has moved by definition.
      if (_type.isSettlement) _paid = true;
    });
  }

  Future<void> _save() async {
    final party = _party.text.trim();
    if (party.isEmpty) {
      toast(context, 'Who is this entry for? Add a party name.');
      return;
    }
    if (_amount <= 0) {
      toast(context, 'Add the total amount.');
      return;
    }
    // A buffalo is milked twice a day. Left unanswered, the litres land in
    // neither half and every figure built on the split is short by them.
    final insists = context.read<FarmStore>().settings.insists;

    // Read before anything is awaited, because after an await this screen
    // may be gone and the context with it.
    final otherFarmShare = _otherFarmAsked ? _otherFarmShare : 0;
    final otherFarmSide = _otherFarmSide;
    final otherFarmFor = _otherFarmFor;

    if (_aboutAWage) {
      final who = _party.text.trim();
      final known = _crew.any((e) => partyKey(e.name) == partyKey(who));
      if (!known) {
        setState(() => _tried = true);
        toast(
          context,
          who.isEmpty
              ? 'Pick the man off the wage list first.'
              : '$who is not on the wage list. Put him on it under '
                    'More → Wages, then pay him.',
        );
        return;
      }
    }

    if (insists.shift && _shiftNeeded && _shift == null) {
      setState(() => _tried = true);
      toast(context, 'Morning or evening? Pick one first.');
      return;
    }
    // Has the money moved or not. Picked for them, an entry on credit went
    // in as cash whenever nobody looked at the toggle.
    if (insists.paid && !_type.isSettlement && _paid == null) {
      setState(() => _tried = true);
      toast(context, 'Has it been paid? Pick one first.');
      return;
    }
    // Money that moved needs a name against it, or nobody can be asked about
    // it a month later.
    if (insists.handler && _paid == true && _handledBy.text.trim().isEmpty) {
      setState(() => _tried = true);
      toast(context, 'Who handled the money? Fill that in first.');
      return;
    }

    // Nobody can pay back more than they borrowed. The last instalment is
    // where this bites: the figure filled in for them is a whole month, the
    // loan has less than a month left on it, and they press save. Past that
    // point the farm is owed a negative amount, which is not a thing — and
    // the extra would sit in the cash with nothing to account for it.
    //
    // Not quietly trimmed to fit, either. Somebody typing ten thousand should
    // be told what is actually owed, rather than handed a receipt for eight
    // and left to find out later.
    if (_category == loanRepaidCategory) {
      final loan = context.read<FarmStore>().loanFor(party);
      if (loan == null) {
        toast(context, 'No loan is running against that name.');
        return;
      }
      if (_amount > loan.left) {
        toast(context, 'Only ${rs(loan.left)} is left on that loan.');
        return;
      }
    }

    // And nobody can be handed back more advance than they left. Less is
    // ordinary — a contract winding down in stages, or a customer taking
    // part of it and leaving the rest against next month — but more is the
    // farm giving away its own cash under the heading of somebody else's.
    //
    // Past that point the advances held come out negative, which reads as
    // the farm being owed money by a man who is owed money by the farm, and
    // it takes the whole balance check down with it.
    if (_category == securityBackCategory) {
      final held = context.read<FarmStore>().securityHeldFrom(party);
      if (held <= 0) {
        toast(context, 'No advance is being held for that name.');
        return;
      }
      if (_amount > held) {
        toast(context, 'Only ${rs(held)} of advance is held for $party.');
        return;
      }
    }

    // And the same the other way round: an advance the farm handed out can
    // only come back as far as nothing. More than that and the farm is
    // taking in money it was never owed, under a heading that keeps it out
    // of the earnings — so it lands in the cash with nothing to account for
    // it, which is the one shape of mistake the balance check cannot name.
    if (_category == securityRefundCategory) {
      final owed = context.read<FarmStore>().securityOutWith(party);
      if (owed <= 0) {
        toast(context, 'No advance is outstanding against that name.');
        return;
      }
      if (_amount > owed) {
        toast(context, 'Only ${rs(owed)} of advance is left with $party.');
        return;
      }
    }

    final store = context.read<FarmStore>();
    final actor = context.read<Session>().actor;

    // The same rule the correction sheet runs and the server enforces. The
    // picker already keeps the days it offers inside it; this is for the
    // entry left sitting open across midnight, or across a period close.
    final refused = dateMoveRefusal(
      isMaster: context.read<Session>().role == Role.master,
      to: _day,
      periodStart: periodFirstDay(store.month),
    );
    if (refused != null) {
      toast(context, refused);
      return;
    }

    setState(() => _busy = true);
    try {
      await MonthRepo.ensureOpen(store.month.id);

      // A wage with an advance coming off it is two things, and the farm
      // asked to see both: the whole wage going out, and its own money
      // coming back. The entry the form saves is the whole wage, not the
      // cash handed over — see [_wageSaid] — and the taking-back is the
      // row below it.
      final wage = _category == salariesCategory;
      final took = wage ? _cutSaved : 0;
      final lentBack = wage ? _loanCutSaved : 0;
      final handed = wage ? _amount - took - lentBack : _amount;

      final id = await TxnRepo.add(
        actor: actor,
        monthId: store.month.id,
        type: _type,
        party: party,
        category: _category,
        capital: _capital,
        shift: _shiftNeeded ? _shift : null,
        amount: _amount,
        // His part of this row, whichever way the money went. Off the
        // month's sales when it came in and off its costs when it went
        // out, and never off the cash either way: the rupees moved in
        // full, and what the two farms owe each other is on his account.
        otherAmount: otherFarmShare,
        paid: _paid ?? !insists.paid,
        qty: num.tryParse(_qty.text.trim()),
        unit: _unit,
        rate: num.tryParse(_rate.text.trim()),
        // What was actually put in his hand, written on the row itself.
        // The two figures are both true and neither is the other: 24,000
        // is what he earned, 8,000 is what he was given, and a month
        // later nobody remembers which the entry meant.
        note: _noteOn(wage: wage, took: took, handed: handed),
        payVia: _payVia,
        handledBy: _handledBy.text.trim(),
        // The day the trade happened. The moment it was typed is written
        // alongside it by the server, and neither can be had without the
        // other.
        date: _when,
        receipt: _receipt,
        // Nothing, on a wage saved since the taking-back got a row of its
        // own. The row does the saying now — see [advanceOwed] — and a
        // figure said twice is a figure counted twice.
        advanceCut: wage ? 0 : null,
      );

      if (wage && took > 0) {
        await TxnRepo.add(
          actor: actor,
          monthId: store.month.id,
          type: TxnType.receipt,
          party: party,
          category: salaryAdvanceBackCategory,
          amount: took,
          paid: true,
          note:
              'Off the wage of ${fmtDate(_when)} — '
              '${rs(handed)} handed over',
          payVia: _payVia,
          handledBy: _handledBy.text.trim(),
          date: _when,
          settlesTxnId: id,
        );
      }
      // An instalment of a loan, on its own line for the reason the
      // advance's is: a man paid his wage less five thousand should be
      // able to read where the five thousand went.
      if (wage && lentBack > 0) {
        await TxnRepo.add(
          actor: actor,
          monthId: store.month.id,
          type: TxnType.receipt,
          party: party,
          category: staffLoanBackCategory,
          amount: lentBack,
          paid: true,
          note: 'Off the wage of ${fmtDate(_when)}',
          payVia: _payVia,
          handledBy: _handledBy.text.trim(),
          date: _when,
          settlesTxnId: id,
        );
      }
      // His own money, said once and tied to the entry it paid for.
      //
      // Done on the Co-founders page instead, the line stands on its own
      // and nothing ever connects the two again: correct the entry and the
      // money sits where it was, on a man who did not pay it. That is the
      // whole of what went wrong with 550 of fodder.
      final payer = _payer;
      if (_ownMoney && payer != null && !_type.isIncoming) {
        try {
          await ContributionRepo.putIn(
            actor,
            partner: payer,
            amount: _amount,
            source: ContributionSource.spent,
            date: _when,
            payVia: _payVia,
            entry: Txn(
              id: id,
              date: _when,
              monthId: store.month.id,
              type: _type,
              party: party,
              category: _category,
              amount: _amount,
              paid: true,
              paidOnCreate: true,
              note: _note.text.trim(),
              payVia: _payVia,
              handledBy: _handledBy.text.trim(),
              createdBy: actor.uid,
              createdAt: _when,
            ),
          );
        } catch (e) {
          if (mounted) {
            toast(context, 'Entry saved, but his money did not go on. $e');
          }
        }
      }

      // His part of the bill, on his account and tied to this entry.
      //
      // Written after the entry rather than with it, and in its own try:
      // the entry is the farm's own record and has to stand whatever
      // happens next. A line that fails to go on can be put on by hand
      // from his page; an entry that failed to save is a bill nobody paid.
      if (otherFarmShare > 0) {
        try {
          await PartnerFarmRepo.add(
            actor,
            date: _when,
            side: otherFarmSide,
            reason: otherFarmFor,
            amount: otherFarmShare,
            note: _category,
            txnId: id,
          );
        } catch (e) {
          if (mounted) {
            toast(
              context,
              'Entry saved, but his share did not go on his account. $e',
            );
          }
        }
      }

      if (!mounted) return;
      Navigator.pop(context);
      toast(context, '${_type.label} saved · ${rs(_amount)}');
    } catch (e) {
      if (mounted) toast(context, 'Could not save it. $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final measured = !_type.isSettlement;

    final coming = widget.flow == MoneyFlow.incoming;
    final tone = coming ? T.moneyIn : T.moneyOut;

    return FarmScaffold(
      title: coming ? 'Money in' : 'Money out',
      showBack: true,
      body: PageBody(
        children: [
          // Which way the money went, said once at the top and then left
          // alone. It cannot be changed here: the two directions are two
          // buttons on the page before this, so a person who picked the
          // wrong one goes back rather than discovering halfway down a
          // filled-in form that everything under it has quietly changed.
          _Heading(flow: widget.flow, tone: tone),
          const SizedBox(height: T.pad),

          // Which day the entry is for, which is today unless somebody says
          // otherwise. The milk nobody wrote down on Tuesday is still
          // Tuesday's milk, and before this it could only be entered as
          // today's — so a day's sales were wrong in both directions at once
          // and the only record of why was in somebody's head.
          DayPicker(
            day: _day,
            isToday: _isToday,
            floor: _floor(
              context.watch<FarmStore>(),
              context.watch<Session>().role == Role.master,
            ),
            period: monthName(context.watch<FarmStore>().month.id),
            onPick: () => _pickDay(
              context.read<FarmStore>(),
              context.read<Session>().role == Role.master,
            ),
            onToday: () => setState(() => _day = DateTime.now()),
          ),
          const SizedBox(height: T.pad),

          // Names come off the books as they are typed, so one customer
          // never ends up written two ways and split across two accounts.
          PartyField(
            label: coming ? 'Who it came from' : 'Who it went to',
            controller: _party,
            hint: coming ? 'Who paid, or who bought it' : 'Who you paid',
            onChanged: (_) => setState(() {}),
            offer: _aboutAWage ? _crewNames : const [],
            offerNote: _aboutAWage ? 'On the wage list' : '',
            onlyOffered: _aboutAWage,
          ),
          const SizedBox(height: T.gap),

          CategoryField(
            label: 'What for',
            flow: widget.flow,
            value: _category,
            onChanged: _setCategory,
          ),
          // What this is about to do to the books, in one line. The old form
          // never said, so the only way to know whether an entry moved the
          // profit was to know already.
          const SizedBox(height: 7),
          Text(
            entryEffect(type: _type, category: _category, isAsset: _isAsset),
            style: T.meta,
          ),
          // A loan instalment. The figure is filled in for them and stays
          // theirs to change: somebody who can spare more this month should
          // not have to work out what more means, and somebody who can spare
          // less should not have to skip the whole thing.
          // A wage. The farm keeps a list of who it pays and what they are
          // owed — see [WagesScreen] — so the name comes off that list and
          // the figure is worked out from his record rather than from
          // somebody's memory of what he is on.
          // Part of a wage, handed out before the month is out. The only
          // thing the farm needs written down is which man it was — the wage
          // at month end finds the advance by itself.
          if (_category == salaryAdvanceCategory) ...[
            const SizedBox(height: 10),
            SalaryPicker(
              chosen: _party.text.trim(),
              payingFor: _when,
              onMonth: (_) {},
              advance: true,
              owesAdvance: _owesBy,
              onPicked: (who, _, _) => setState(() => _party.text = who.name),
            ),
          ],
          if (_category == salariesCategory) ...[
            const SizedBox(height: 10),
            SalaryPicker(
              chosen: _party.text.trim(),
              payingFor: _wageMonth,
              onMonth: (m) => setState(() => _payMonth = m),
              owesAdvance: _owesBy,
              alreadyPaid: _wageDone,
              // What has already gone out against this month, so a wage
              // handed over in pieces shows its own balance.
              paidThisMonth: _wagePaid,
              owesLoan: _owesLoanBy,
              loanMonthly: _loanMonthlyBy,
              loanCut: num.tryParse(_loanCut.text.trim()) ?? 0,
              loanBox: _loanCut,
              onLoanCut: (_, _) => setState(() {}),
              wage: _wageSaid,
              wageBox: _wage,
              // Typed by hand, and the only figure this month's pay comes
              // from. What goes in the entry is it, less his advance.
              onWage: (who, wage, _) {
                setState(() => _total.text = wage > 0 ? '${wage.round()}' : '');
                _fromTotal();
              },
              cut: num.tryParse(_advCut.text.trim()) ?? 0,
              cutBox: _advCut,
              // Typed by hand. The card has already held it to what the
              // wage can carry; the box keeps what was typed so a man
              // correcting a digit is not fought with.
              onCut: (_, _, _) => setState(() {}),
              // Picking a man fills in nothing but his name. The wage is
              // typed; until it is, there is nothing for his advance to
              // come out of either.
              onPicked: (who, _, cut) {
                setState(() {
                  _party.text = who.name;
                  _advCut.text = cut > 0 ? '${cut.round()}' : '';
                  // The instalment that was agreed when the loan was
                  // given, offered rather than imposed — the farm may
                  // want to take less this month, and what it leaves
                  // stays on his name.
                  final owing = _owesLoanBy(who);
                  final plan = who.loanMonthly;
                  final offer = plan <= 0
                      ? 0 as num
                      : plan > owing
                      ? owing
                      : plan;
                  _loanCut.text = offer > 0 ? '${offer.round()}' : '';
                });
              },
            ),
          ],
          if (_category == loanRepaidCategory) ...[
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final loan = context.watch<FarmStore>().loanFor(
                  _party.text.trim(),
                );
                if (loan == null) {
                  return Text(
                    _party.text.trim().isEmpty
                        ? 'Put the name in and the instalment fills itself.'
                        : 'No loan running against that name. Money taken in '
                              'here comes off a loan — if this is something '
                              'else, pick another kind of entry.',
                    style: T.meta.copyWith(color: T.moneyDue),
                  );
                }
                // The last instalment is smaller than the rest, and the
                // button has to say so. Offering a whole month on a loan with
                // less than a month left is offering a figure that will be
                // refused on save, which is a strange way to treat somebody
                // who is finishing paying.
                final due = loan.instalment < loan.left
                    ? loan.instalment
                    : loan.left;
                final last = due >= loan.left;
                return RegCard(
                  wash: T.moneyInWash,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${loan.name} · ${rs(loan.left)} still owed',
                        style: T.bodyMid,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        last
                            ? 'This is the last of it. Nothing more than '
                                  '${rs(loan.left)} can go on this loan.'
                            : 'One month comes to ${rs(due)}. Change it to '
                                  'whatever is actually being handed over — it '
                                  'comes straight off the loan, and it is not '
                                  'income.',
                        style: T.meta,
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: 'Fill in ${rs(due)}',
                        icon: Icons.south_west,
                        compact: true,
                        onPressed: () {
                          _total.text = '${due.round()}';
                          _fromTotal();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          // Handing an advance back. What is actually being held is put on
          // the screen before anything is typed, because the figure is the
          // one thing nobody carries in their head — a customer leaves an
          // advance once and takes it back a year later.
          //
          // Less than the whole is ordinary: a contract winding down in
          // stages, or somebody taking part of it and leaving the rest
          // against next month. More is not, and save refuses it.
          if (_category == securityBackCategory) ...[
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final name = _party.text.trim();
                final held = context.watch<FarmStore>().securityHeldFrom(name);
                if (name.isEmpty) {
                  return Text(
                    'Put the name in and it will say what is being held.',
                    style: T.meta,
                  );
                }
                if (held <= 0) {
                  return Text(
                    'No advance is being held for that name. Money handed '
                    'back here comes off an advance — if this is something '
                    'else, pick another heading.',
                    style: T.meta.copyWith(color: T.moneyDue),
                  );
                }
                return RegCard(
                  wash: T.moneyDueWash,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$name · ${rs(held)} held', style: T.bodyMid),
                      const SizedBox(height: 2),
                      Text(
                        'Hand back all of it or part of it. Nothing more '
                        'than ${rs(held)} can go back, because that is all '
                        'the farm is holding.',
                        style: T.meta,
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: 'Fill in ${rs(held)}',
                        icon: Icons.north_east,
                        compact: true,
                        onPressed: () {
                          _total.text = '${held.round()}';
                          _fromTotal();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          // Taking back an advance the farm handed out. Same courtesy as
          // handing one back: what is outstanding is on the screen before
          // anything is typed, and more than that is refused.
          if (_category == securityRefundCategory) ...[
            const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final name = _party.text.trim();
                final owed = context.watch<FarmStore>().securityOutWith(name);
                if (name.isEmpty) {
                  return Text(
                    'Put the name in and it will say what is outstanding.',
                    style: T.meta,
                  );
                }
                if (owed <= 0) {
                  return Text(
                    'No advance is outstanding against that name. Money '
                    'taken in here comes off an advance the farm handed '
                    'out — if this is something else, pick another heading.',
                    style: T.meta.copyWith(color: T.moneyDue),
                  );
                }
                return RegCard(
                  wash: T.moneyGetWash,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$name · ${rs(owed)} still out', style: T.bodyMid),
                      const SizedBox(height: 2),
                      Text(
                        'Take back all of it or part of it — stopped out of '
                        'wages or handed over. Nothing more than ${rs(owed)} '
                        'can come back, because that is all that went out.',
                        style: T.meta,
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: 'Fill in ${rs(owed)}',
                        icon: Icons.south_west,
                        compact: true,
                        onPressed: () {
                          _total.text = '${owed.round()}';
                          _fromTotal();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          if (_isAsset && !_type.isSettlement) ...[
            const SizedBox(height: 6),
            Text(
              'This counts as a farm asset, not a monthly cost. The cash still '
              'leaves the balance, but the profit is not reduced — the farm '
              'owns what it bought.',
              style: T.meta.copyWith(color: T.accent700),
            ),
          ],

          if (measured) ...[
            const SizedBox(height: T.gap),

            // The two farms, each in its own box.
            //
            // The farm reads its sheet across — a Char Yar column and a
            // Samad column side by side — and types what each column
            // says. Asked for the total and then "how many of those are
            // his", somebody has to do the subtraction in his head before
            // he can type anything, and a subtraction nobody wrote down
            // is the one mistake nobody catches.
            //
            // His box carries its own colour on its label, its edge and
            // the ground behind it, because the two are a single slip
            // apart all day and the slip is silent: nothing about the
            // entry looks wrong afterwards, the litres simply sat under
            // the wrong farm's name and the money followed them.
            //
            // Filling one box leaves the other alone. A day that was all
            // the farm's own is one box and nothing else to think about.
            if (_otherFarmInLitres) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Field(
                      label: 'Char Yar — litres',
                      controller: _ourQty,
                      keyboardType: TextInputType.number,
                      hint: '0',
                      onChanged: (_) => _fromFarmBoxes(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Field(
                      label: '$_otherFarmName — litres',
                      controller: _otherQty,
                      keyboardType: TextInputType.number,
                      hint: '0',
                      tone: T.accent600,
                      onChanged: (_) => _fromFarmBoxes(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],

            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 3,
                  child: _otherFarmInLitres
                      // Added up, never typed: a total somebody can type
                      // over is a total that can disagree with the two
                      // halves printed right above it.
                      ? _Added(
                          label: 'Both farms together',
                          value: _allLitres > 0 ? qty(_allLitres) : '—',
                        )
                      : Field(
                          label: 'Qty',
                          controller: _qty,
                          keyboardType: TextInputType.number,
                          hint: '0',
                          onChanged: (_) => _fromQtyRate(),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: Picker<String>(
                    label: 'Unit',
                    value: _unit,
                    items: [for (final u in txnUnits) (u, u)],
                    onChanged: (v) => setState(() => _unit = v),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: Field(
                    label: 'Rate / unit',
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    hint: '0',
                    onChanged: (_) => _fromQtyRate(),
                  ),
                ),
              ],
            ),

            // What the two boxes have just been made to mean, in words.
            if (_otherFarmInLitres && _allLitres > 0) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.call_split, size: 14, color: T.n600),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _otherFarmLitres <= 0
                          ? 'All ${qty(_allLitres)} L is the farm\'s own.'
                          : _ourLitres <= 0
                          ? 'All ${qty(_allLitres)} L is $_otherFarmName\'s.'
                          : '${qty(_ourLitres)} L ours · '
                                '${qty(_otherFarmLitres)} L $_otherFarmName '
                                '· ${qty(_allLitres)} L in all',
                      style: T.meta.copyWith(
                        color: _otherFarmLitres > 0 ? T.accent700 : T.n600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],

          // Which milking. Asked on milk and on nothing else, and left blank
          // until somebody picks — a buffalo gives twice a day and the two
          // are different trades, so a guess here would quietly halve the
          // worth of every figure built on top of it.
          if (_shiftNeeded) ...[
            const SizedBox(height: T.pad),
            const Kicker('Which milking?'),
            const SizedBox(height: 6),
            if (_tried && _shift == null) ...[
              Text(
                'Which milking? A buffalo is milked twice a day, and left '
                'unanswered the litres land in neither half.',
                style: T.meta.copyWith(color: T.moneyDue),
              ),
              const SizedBox(height: 6),
            ],
            Segmented<MilkShift?>(
              value: _shift,
              options: [for (final s in MilkShift.values) (s, s.label)],
              onChanged: (v) => setState(() => _shift = v),
            ),
          ],

          const SizedBox(height: T.gap),
          Field(
            label: 'Total amount (Rs)',
            controller: _total,
            keyboardType: TextInputType.number,
            hint: '0',
            onChanged: (_) => _fromTotal(),
          ),
          if (measured) ...[
            const SizedBox(height: 5),
            Text(
              'Qty × rate fills the total. Change the total for a bulk deal '
              'and the rate works itself out.',
              style: T.meta,
            ),
          ],

          if (!_type.isSettlement) ...[
            const SizedBox(height: T.pad),
            const Kicker('Settled?'),
            const SizedBox(height: 6),
            Segmented<bool?>(
              value: _paid,
              compact: true,
              options: [(true, 'Paid now'), (false, _type.unpaidLabel)],
              onChanged: (v) => setState(() => _paid = v),
            ),
            if (_tried && _paid == null) ...[
              const SizedBox(height: 5),
              Text(
                'Pick one — cash now, or on the account.',
                style: T.meta.copyWith(color: T.moneyDue),
              ),
            ],
          ],

          // Only worth asking once the money has actually moved.
          if (_type.isSettlement ||
              (_paid ?? !context.watch<FarmStore>().settings.insists.paid)) ...[
            const SizedBox(height: T.pad),
            const Kicker('How'),
            const SizedBox(height: 6),
            Segmented<PayVia>(
              value: _payVia,
              compact: true,
              options: [for (final v in PayVia.values) (v, v.label)],
              onChanged: (v) => setState(() => _payVia = v),
            ),
            const SizedBox(height: T.gap),
            WhoField(
              label: _type.isIncoming ? 'Received by' : 'Paid by',
              controller: _handledBy,
              hint: _type.isIncoming
                  ? 'Who took the money'
                  : 'Who handed it over',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 5),
            Text(
              _tried && _handledBy.text.trim().isEmpty
                  ? 'This one is needed. Money that moved with no name '
                        'against it cannot be asked about a month later.'
                  : 'The person who actually handled the cash — not whoever '
                        'is typing this in.',
              style: T.meta.copyWith(
                color: _tried && _handledBy.text.trim().isEmpty
                    ? T.moneyDue
                    : null,
              ),
            ),

            // The one question that used to be a second screen.
            if (_canBeOwnMoney) ...[
              const SizedBox(height: 10),
              SwitchRow(
                title: 'Was this his own money?',
                note:
                    'Put it onto what ${_payer!.name} has invested, against '
                    'this entry. Leave it off if the farm\'s own cash paid.',
                value: _ownMoney,
                onChanged: (v) => setState(() => _ownMoney = v),
              ),
            ],
          ],

          // The receipt that came with the money. A bank slip, a chit from
          // the mandi — the one thing that settles an argument about a
          // transfer three months later, when nobody can remember.
          const SizedBox(height: T.pad),
          const Kicker('Receipt'),
          const SizedBox(height: 6),
          if (_receipt == null)
            Row(
              children: [
                Expanded(
                  child: GhostButton(
                    label: 'Take a photo',
                    icon: Icons.photo_camera_outlined,
                    compact: true,
                    onPressed: _busy
                        ? null
                        : () => _pickReceipt(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GhostButton(
                    label: 'From the gallery',
                    icon: Icons.photo_outlined,
                    compact: true,
                    onPressed: _busy
                        ? null
                        : () => _pickReceipt(ImageSource.gallery),
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FarmPhotoView(file: _receipt, size: 64),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'It goes on the entry and opens full size when '
                        'anybody taps it.',
                        style: T.meta,
                      ),
                      const SizedBox(height: 7),
                      GhostButton(
                        label: 'Take it off',
                        compact: true,
                        onPressed: () => setState(() => _receipt = null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 5),
          Text(
            'Not required. Worth it on a bank transfer, where the slip is '
            'the only proof there is.',
            style: T.meta,
          ),
          const SizedBox(height: T.gap),
          Field(
            label: 'Note',
            controller: _note,
            hint: 'Anything worth remembering',
            maxLines: 2,
          ),

          // The other farm's part of this bill, when there is one.
          //
          // Typed, never worked out. The farm said the split is read off
          // each bill and is different every time — eight man of booh
          // against eighteen on one bill, half and half on the rent — so
          // no ratio the app could hold would be right twice. The figure
          // here is the figure on the bill, and the app keeps no opinion
          // of its own to disagree with it.
          //
          // The whole amount stays the farm's money out. His share is a
          // second fact about the same bill, not a smaller first one: the
          // farm really did pay all of it, and he really does owe his part.
          if (_otherFarmAsked) ...[
            const SizedBox(height: T.gap),
            const Divider(height: 22),
            Kicker(
              _incoming
                  ? '$_otherFarmName and this sale'
                  : '$_otherFarmName and this bill',
            ),
            const SizedBox(height: 6),
            // Typed in rupees only where there are no litres to type.
            // On milk the two farms were already asked for above, in
            // litres, and asking the same thing twice in two units is how
            // one entry comes to carry two answers.
            if (_otherFarmInRupees) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Field(
                      label: 'Char Yar (Rs)',
                      controller: _ourAmt,
                      keyboardType: TextInputType.number,
                      hint: '0',
                      onChanged: (_) => _fromFarmBoxes(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Field(
                      label: '$_otherFarmName (Rs)',
                      controller: _otherFarm,
                      keyboardType: TextInputType.number,
                      hint: '0',
                      tone: T.accent600,
                      onChanged: (_) => _fromFarmBoxes(),
                    ),
                  ),
                ],
              ),
              if (_splitTyped) ...[
                const SizedBox(height: 8),
                _Added(label: 'Both farms together', value: rs(_bothAmount)),
              ],
              const SizedBox(height: 5),
              Text(
                'Read it off the bill. Fill in whichever of the two this '
                'one is — fill in only one and the other is left alone.',
                style: T.meta,
              ),
            ] else
              Row(
                children: [
                  Icon(Icons.functions, size: 15, color: T.accent700),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _otherFarmLitres > 0
                          ? '${qty(_otherFarmLitres)} L at the day\'s rate'
                          : 'None of this one is his.',
                      style: T.body,
                    ),
                  ),
                  Text(
                    rs(_otherFarmShare),
                    style: T.num22.copyWith(color: T.accent700),
                  ),
                ],
              ),
            if (_otherFarmShare > 0) ...[
              const SizedBox(height: 5),
              Text(
                _incoming
                    // Cash the farm is holding for him, not cash it earned.
                    ? 'All ${rs(_amount)} came into the farm, and '
                          '${rs(_otherFarmShare)} of it goes on '
                          "$_otherFarmName's account as money the farm owes "
                          'him for his milk.'
                    : 'Read it off the bill. All ${rs(_amount)} still goes '
                          'out of the farm, and ${rs(_otherFarmShare)} of it '
                          "goes on $_otherFarmName's account as money he "
                          'owes.',
                style: T.meta,
              ),
              const SizedBox(height: T.pad),
              Picker<FarmReason>(
                label: 'What his share is for',
                value: _otherFarmFor,
                items: [for (final r in FarmReason.values) (r, r.label)],
                onChanged: (v) => setState(() => _otherFarmFor = v),
              ),
            ],
          ],

          const SizedBox(height: 22),
          PrimaryButton(
            label: 'Save & sync to Sheets',
            busy: _busy,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

/// Which day the entry is for.
///
/// Today, until somebody taps the date. It matters that this is one tap away
/// rather than hidden: the entry that gets written late is the one nobody had
/// a hand free for at the time — the morning milk, the feed that arrived
/// while the round was out — and a form that can only say "today" moves that
/// trade onto the wrong day and takes the other day's figures down with it.
///
/// Both dates are kept. This one is the trade; the other is the moment the
/// form was saved, which the server writes and nobody can type over. The
/// period the entry is booked into is a third thing again and does not move:
/// it is always the period that is open, which is what keeps a settled
/// month's profit settled.
class DayPicker extends StatelessWidget {
  const DayPicker({
    super.key,
    required this.day,
    required this.isToday,
    required this.floor,
    required this.period,
    required this.onPick,
    required this.onToday,
  });

  final DateTime day;
  final bool isToday;

  /// The earliest day this person may pick, so the form can say so before
  /// the picker refuses it.
  final DateTime floor;

  /// The period the entry will be booked into, whatever its date.
  final String period;

  final VoidCallback onPick;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final tone = isToday ? T.accent600 : T.moneyDue;
    return RegCard(
      stripe: tone,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 11, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_outlined, size: 18, color: tone),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Kicker('Which day is this for?'),
                    const SizedBox(height: 3),
                    Text(
                      isToday
                          ? '${fmtDateFull(day)} · today'
                          : fmtDateFull(day),
                      style: T.bodyMid,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GhostButton(
                label: 'Change',
                icon: Icons.edit_calendar_outlined,
                compact: true,
                onPressed: onPick,
              ),
            ],
          ),
          if (!isToday) ...[
            const SizedBox(height: 9),
            Text(
              'This entry will show on ${fmtDateFull(day)}, not today. Both '
              'days are kept on it: the day it happened, and the day it was '
              'typed in.',
              style: T.meta.copyWith(color: T.moneyDue),
            ),
            const SizedBox(height: 8),
            GhostButton(
              label: 'Back to today',
              icon: Icons.today_outlined,
              compact: true,
              onPressed: onToday,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Booked into $period either way. Nothing can be dated before '
            '${fmtDateFull(floor)}.',
            style: T.meta,
          ),
        ],
      ),
    );
  }
}

/// Which way the money went, stated across the top of the form in that
/// direction's own colour — the same green and red the figures are written
/// in everywhere else, so the page is recognisable before a word is read.
class _Heading extends StatelessWidget {
  const _Heading({required this.flow, required this.tone});

  final MoneyFlow flow;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final coming = flow == MoneyFlow.incoming;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(13, 11, 13, 12),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: T.isDark ? 0.16 : 0.09),
        borderRadius: T.roundSm,
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(T.radiusXs),
            ),
            child: Icon(
              coming ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 21,
              color: tone,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coming ? 'Money in' : 'Money out',
                  style: T.cardTitle.copyWith(color: tone),
                ),
                Text(
                  coming
                      ? 'Somebody handed money to the farm.'
                      : 'The farm handed money to somebody.',
                  style: T.meta,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A figure the form worked out, shown where a box would be.
///
/// Looks like the boxes beside it and cannot be typed into, because it is
/// the sum of two that can. A total somebody can type over is a total that
/// can disagree with the halves printed right above it, and then there is
/// no telling which of the two the farm meant.
class _Added extends StatelessWidget {
  const _Added({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Kicker(label),
      const SizedBox(height: 5),
      Container(
        height: 48,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 12),
        decoration: BoxDecoration(
          color: T.n100,
          borderRadius: const BorderRadius.all(Radius.circular(T.radiusSm)),
          border: Border.all(color: T.n200, width: T.hairline),
        ),
        child: Text(value, style: T.bodyMid),
      ),
    ],
  );
}
