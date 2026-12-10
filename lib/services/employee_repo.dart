import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../util/money.dart';
import 'accounting.dart';
import 'db.dart';
import 'log_service.dart';

/// The wage list: who the farm pays, what it pays them, and since when.
///
/// Every change here is written to the activity log with a name against it,
/// the same as a figure on a co-founder's card. A wage is the one cost the
/// farm pays every month without an invoice to check it against, so the only
/// thing standing behind it is a record somebody wrote down and three other
/// people can read.
class EmployeeRepo {
  EmployeeRepo._();

  static Future<String> add(
    Actor actor, {
    required String name,
    required num basic,
    num allowance = 0,
    String allowanceFor = '',
    String cnic = '',
    String mobile = '',
    DateTime? joinedOn,

    /// Where somebody is written down after he has already gone — the farm
    /// catching up on a man it paid last month and never recorded.
    DateTime? leftOn,
    String note = '',
  }) async {
    final to = name.trim();
    if (to.isEmpty) throw StateError('Who is this?');
    if (basic < 0) throw StateError('A wage cannot be less than nothing.');
    if (allowance < 0) throw StateError('An allowance cannot be negative.');

    final badCnic = cnicWrong(cnic);
    if (badCnic != null) throw StateError(badCnic);
    final badMobile = mobileWrong(mobile);
    if (badMobile != null) throw StateError(badMobile);

    final doc = await Db.employees.add({
      'name': to,
      'cnic': cnicDigits(cnic),
      'mobile': mobileDigits(mobile),
      'basic': basic,
      'allowance': allowance,
      'allowanceFor': allowanceFor.trim(),
      'loanMonthly': 0,
      'joinedOn': Timestamp.fromDate(joinedOn ?? DateTime.now()),
      'leftOn': leftOn == null ? null : Timestamp.fromDate(leftOn),
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await Log.write(
      actor,
      LogKind.settings,
      'put $to on the wage list at ${rs(basic + allowance)} a month',
      refType: 'employee',
      refId: doc.id,
    );
    return doc.id;
  }

  /// Correcting the record, and raising a wage.
  ///
  /// A raise is the same act as a correction as far as the books go, and
  /// both go in the log with what the figure was before — which is the half
  /// of it the farm will want in six months, when somebody asks what he was
  /// on last year.
  static Future<void> edit(
    Actor actor,
    Employee who, {
    String? name,
    num? basic,
    num? allowance,
    String? allowanceFor,
    num? loanMonthly,
    String? cnic,
    String? mobile,
    DateTime? joinedOn,
    String? note,

    /// His last day, and whether to take it off again.
    ///
    /// The day a man leaves gets typed from memory a week later and it gets
    /// typed wrong, and it is the one date his last wage is worked out from.
    /// It has to be correctable like any other figure here.
    DateTime? leftOn,
    bool stillHere = false,
  }) async {
    final to = (name ?? who.name).trim();
    if (to.isEmpty) throw StateError('Who is this?');
    if ((basic ?? who.basic) < 0) {
      throw StateError('A wage cannot be less than nothing.');
    }
    if ((allowance ?? who.allowance) < 0) {
      throw StateError('An allowance cannot be negative.');
    }
    if (cnic != null) {
      final bad = cnicWrong(cnic);
      if (bad != null) throw StateError(bad);
    }
    if (mobile != null) {
      final bad = mobileWrong(mobile);
      if (bad != null) throw StateError(bad);
    }

    // A man cannot leave before he arrives, and a last month worked out
    // from those two dates would come to nothing while looking fine.
    final starts = joinedOn ?? who.joinedOn;
    if (!stillHere && leftOn != null && leftOn.isBefore(starts)) {
      throw StateError('He cannot have left before he started.');
    }

    final was = who.monthly;
    await Db.employees.doc(who.id).update({
      'name': to,
      if (cnic != null) 'cnic': cnicDigits(cnic),
      if (mobile != null) 'mobile': mobileDigits(mobile),
      'basic': ?basic,
      'allowance': ?allowance,
      'allowanceFor': ?allowanceFor?.trim(),
      'loanMonthly': ?loanMonthly,
      if (joinedOn != null) 'joinedOn': Timestamp.fromDate(joinedOn),
      if (note != null) 'note': note.trim(),
      if (stillHere)
        'leftOn': null
      else if (leftOn != null)
        'leftOn': Timestamp.fromDate(leftOn),
    });

    final now = (basic ?? who.basic) + (allowance ?? who.allowance);
    final leftChanged =
        stillHere ||
        (leftOn != null &&
            (who.leftOn == null || !_sameDay(leftOn, who.leftOn!)));

    await Log.write(
      actor,
      LogKind.settings,
      leftChanged
          ? (stillHere
                ? '$to is back on the wage list'
                : 'set $to\'s last day to ${fmtDate(leftOn!)}')
          : now == was
          ? 'changed the record for $to on the wage list'
          : 'changed $to from ${rs(was)} a month to ${rs(now)}',
      refType: 'employee',
      refId: who.id,
    );
  }

  /// He has left.
  ///
  /// The record stays. He was paid for the months he worked and those
  /// payments sit in months that are closed; taking the record away would
  /// leave those figures pointing at nobody.
  /// His pay changed, from a day.
  ///
  /// Written beside the old figure rather than over it. The wage on the
  /// record is what every past month is worked out at, so typing a raise
  /// straight into it raises every month he already worked and settled —
  /// months both sides shook hands on turn into arrears nobody agreed. It
  /// happened here: Rafiq's first cycle was closed at 28,470 and paid in
  /// full, his wage went to 30,000, and the app made the farm 1,530 short
  /// on a month that was finished.
  ///
  /// [from] is the first day the new wage covers. Given the day a cycle of
  /// his begins — which is how a farm gives a raise — the whole of that
  /// cycle is on the new wage and every cycle behind it is untouched.
  static Future<void> wageChanged(
    Actor actor,
    Employee who, {
    required DateTime from,
    required num basic,
    num allowance = 0,
    String why = '',
  }) async {
    if (basic < 0 || allowance < 0) {
      throw StateError('A wage cannot be less than nothing.');
    }
    if (basic + allowance <= 0) {
      throw StateError('A wage of nothing is not a wage.');
    }
    if (from.isBefore(who.joinedOn)) {
      throw StateError('He was not here then.');
    }

    // One change a day. Two dated the same morning would leave the books
    // unable to say which of them the day was earned at, and the answer
    // would come down to the order they happened to be written in.
    final clash = who.wageChanges.any((w) => _sameDay(w.from, from));
    if (clash) {
      throw StateError('His wage already changes on that day.');
    }

    final next = [
      ...who.wageChanges,
      WageFrom(from: from, basic: basic, allowance: allowance, why: why),
    ]..sort((a, b) => a.from.compareTo(b.from));

    await Db.employees.doc(who.id).update({
      'wageChanges': [for (final w in next) w.toMap()],
    });
    await Log.write(
      actor,
      LogKind.settings,
      '${who.name}: wage ${who.monthlyOn(from).round()} -> '
      '${(basic + allowance).round()} from ${from.toIso8601String()}'
      '${why.isEmpty ? '' : ' — $why'}',
      refType: 'employee',
      refId: who.id,
    );
  }

  /// Takes a wage change back off, by the day it was dated from.
  ///
  /// Typed wrong, it is a figure that moves a settled month, so it has to
  /// come off as cleanly as it went on.
  static Future<void> wageChangeOff(
    Actor actor,
    Employee who, {
    required DateTime from,
  }) async {
    final left = [
      for (final w in who.wageChanges)
        if (!_sameDay(w.from, from)) w,
    ];
    if (left.length == who.wageChanges.length) return;
    await Db.employees.doc(who.id).update({
      'wageChanges': [for (final w in left) w.toMap()],
    });
    await Log.write(
      actor,
      LogKind.settings,
      '${who.name}: wage change of ${from.toIso8601String()} taken off',
      refType: 'employee',
      refId: who.id,
    );
  }

  static Future<void> left(Actor actor, Employee who, {DateTime? on}) async {
    final day = on ?? DateTime.now();
    await Db.employees.doc(who.id).update({'leftOn': Timestamp.fromDate(day)});
    await Log.write(
      actor,
      LogKind.settings,
      '${who.name} left the farm on ${fmtDate(day)}',
      refType: 'employee',
      refId: who.id,
    );
  }

  /// He is back, or he never left and somebody tapped the wrong row.
  static Future<void> backOn(Actor actor, Employee who) async {
    await Db.employees.doc(who.id).update({'leftOn': null});
    await Log.write(
      actor,
      LogKind.settings,
      '${who.name} is back on the wage list',
      refType: 'employee',
      refId: who.id,
    );
  }

  /// Master only, and only for a record nothing has ever been paid against.
  ///
  /// A duplicate typed in twice on the same morning is worth removing. One
  /// with a wage behind it is not — see [left]. That was said here and not
  /// enforced anywhere, so a man could be taken off the list owing an
  /// advance: the debt stayed in what the farm was worth, correctly, with
  /// no card left anywhere to show whose it was.
  ///
  /// [ledger] is the farm's rows, so this can see what stands against him.
  static Future<void> remove(
    Actor actor,
    Employee who, {
    List<Txn> ledger = const [],
  }) async {
    final his = ledger.where(
      (t) => !t.isDeleted && partyKey(t.party) == partyKey(who.name),
    );
    final wages = his.where((t) => t.category == salariesCategory).length;
    final owed = advanceOwed(ledger, who: who.name);

    if (owed > 0) {
      throw StateError(
        '${who.name} still owes ${rs(owed)} against advances. Give up on it '
        'or take it off his next wage, then he can come off the list.',
      );
    }
    if (wages > 0) {
      throw StateError(
        '$wages wage${wages == 1 ? '' : 's'} have been paid to ${who.name}, '
        'and those figures are in months the co-founders have been paid '
        'out of. Mark him as having left instead — the record stays and '
        'the list stops offering him.',
      );
    }

    await Db.employees.doc(who.id).delete();
    await Log.write(
      actor,
      LogKind.settings,
      'took ${who.name} off the wage list',
      refType: 'employee',
      refId: who.id,
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static Stream<List<Employee>> watch() => Db.employees.snapshots().map(
    (s) => onTheBooks([for (final d in s.docs) Employee.fromDoc(d)]),
  );
}
