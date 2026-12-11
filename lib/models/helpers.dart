import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore values arrive loosely typed; these keep the models tidy.
DateTime? dt(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  return null;
}

DateTime dtOr(Object? v, [DateTime? fallback]) =>
    dt(v) ?? fallback ?? DateTime.now();

num n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
int i(Object? v) => n(v).round();
double d(Object? v) => n(v).toDouble();
String s(Object? v) => v is String ? v : '';
bool b(Object? v) => v == true;

/// `YYYY-MM` id for a date, in the farm's own calendar.
String monthIdOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

/// `YYYY-MM-DD` for one day, which is how a day is written down and matched.
String dayKeyOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// A `YYYY-MM-DD` back into a date, for showing it.
DateTime? dayFromKey(String key) => DateTime.tryParse(key);

/// A Firestore list field as strings, however it comes back.
List<String> strings(Object? v) => v is List
    ? v.map((e) => '$e').where((e) => e.isNotEmpty).toList()
    : const [];

/// Two names for the same person, reduced to one thing to file them under.
///
/// `Ali`, `ali`, `ALI` and `ALi` are one man; `Ali Khan` and `Ali Ahmed` are
/// two. So case is folded away and runs of spaces are squeezed to one, and
/// nothing else is touched — a letter that differs is a person who differs,
/// and the app has no business deciding otherwise.
///
/// Everything that groups by a party has to go through this. Miss one place
/// and a customer's account quietly splits in half, with neither half adding
/// up to what he owes.
String partyKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// How many days this date's month has — 28, 29, 30 or 31. Day zero of next
/// month is the last day of this one.
int daysInMonth(DateTime date) => DateTime(date.year, date.month + 1, 0).day;

/// True on the 30th of September, the 31st of October, the 28th of February —
/// whichever day happens to end that month. Bills fall due on it.
bool isLastDayOfMonth(DateTime date) => date.day == daysInMonth(date);

/// Which third of its month a day falls in: 1, 2 or 3.
///
/// The farm settles in tens — the 1st to the 10th, the 11th to the 20th,
/// the 21st to whatever the month ends on. Everything that breaks a list
/// into runs breaks it here, so the break is written once.
int runPartOf(int day) => day <= 10 ? 1 : (day <= 20 ? 2 : 3);

/// A day's run, as '2026-12-1' — padded, so sorting the string sorts the
/// dates, and a year boundary sorts the right way round.
String runIdOf(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${runPartOf(d.day)}';

/// The first day a run covers.
DateTime runFrom(String id) {
  final p = id.split('-');
  final part = int.parse(p[2]);
  return DateTime(
    int.parse(p[0]),
    int.parse(p[1]),
    part == 1 ? 1 : (part == 2 ? 11 : 21),
  );
}

/// The last day it covers — the 10th, the 20th, or whatever the month ends
/// on, which is not always the 30th and in February is not always the 28th.
DateTime runTo(String id) {
  final p = id.split('-');
  final y = int.parse(p[0]);
  final m = int.parse(p[1]);
  return switch (int.parse(p[2])) {
    1 => DateTime(y, m, 10),
    2 => DateTime(y, m, 20),
    _ => DateTime(y, m + 1, 0),
  };
}
