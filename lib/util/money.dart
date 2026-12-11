import 'package:intl/intl.dart';

import '../models/models.dart';

/// Pakistani grouping: the last three digits, then pairs — `Rs 1,23,456`.
String groupPk(num value) {
  final neg = value < 0;
  final whole = value.abs().round().toString();
  if (whole.length <= 3) return neg ? '-$whole' : whole;

  final tail = whole.substring(whole.length - 3);
  var head = whole.substring(0, whole.length - 3);
  final parts = <String>[];
  while (head.length > 2) {
    parts.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) parts.insert(0, head);

  final out = '${parts.join(',')},$tail';
  return neg ? '-$out' : out;
}

/// `Rs 1,23,456`
String rs(num value) => 'Rs ${groupPk(value)}';

/// `92k`, `1.7L`, `−19k` — a figure small enough to sit under a chart column.
///
/// Six of these share a phone's width, so `Rs 1,23,456` is out of the
/// question. Thousands and lakhs, because that is how the farm says figures
/// out loud; anything under a thousand is written whole, since rounding a
/// hundred and twenty rupees to `0k` would be worse than saying nothing.
String shortRs(num value, {bool signed = false}) {
  final sign = value < 0 ? '−' : (signed ? '+' : '');
  final v = value.abs();
  if (v >= 100000) {
    final l = v / 100000;
    return '$sign${l >= 10 ? l.round() : l.toStringAsFixed(1)}L';
  }
  if (v >= 1000) {
    final k = v / 1000;
    return '$sign${k >= 10 ? k.round() : k.toStringAsFixed(1)}k';
  }
  return '$sign${v.round()}';
}

/// `+ Rs 1,23,456` / `− Rs 1,23,456` for the accounts table.
String signedRs(num value, {required bool incoming}) =>
    '${incoming ? '+' : '−'} ${rs(value.abs())}';

/// Quantities drop a trailing `.0`.
String qty(num value) =>
    value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);

/// Nought to ninety-nine, the way it is said out loud. Urdu has its own word
/// for every one of them — none of it is built out of tens and units — so
/// there is no shorter way to hold this than to list it.
const _spoken = [
  'sifar',
  'ek',
  'do',
  'teen',
  'chaar',
  'paanch',
  'chhe',
  'saat',
  'aath',
  'nau',
  'das',
  'gyarah',
  'barah',
  'terah',
  'chaudah',
  'pandrah',
  'solah',
  'satrah',
  'atharah',
  'unnees',
  'bees',
  'ikkees',
  'bais',
  'teis',
  'chaubees',
  'pachees',
  'chhabees',
  'sattais',
  'atthais',
  'untees',
  'tees',
  'ikattees',
  'battees',
  'taintees',
  'chauntees',
  'paintees',
  'chhattees',
  'saintees',
  'adhtees',
  'untaalees',
  'chalees',
  'iktalees',
  'bayalees',
  'tentalees',
  'chawalees',
  'paintalees',
  'chhiyalees',
  'saintalees',
  'adhtalees',
  'unchaas',
  'pachaas',
  'ikyawan',
  'bawan',
  'tirpan',
  'chauwan',
  'pachpan',
  'chhappan',
  'sattawan',
  'atthawan',
  'unsath',
  'saath',
  'iksath',
  'basath',
  'tirsath',
  'chausath',
  'painsath',
  'chhiyasath',
  'sarsath',
  'arsath',
  'unhattar',
  'sattar',
  'ikhattar',
  'bahattar',
  'tihattar',
  'chauhattar',
  'pachhattar',
  'chhihattar',
  'sathattar',
  'athhattar',
  'unasi',
  'assi',
  'ikyasi',
  'bayasi',
  'tirasi',
  'chaurasi',
  'pachasi',
  'chhiyasi',
  'satasi',
  'athasi',
  'nawasi',
  'nawway',
  'ikyanway',
  'banway',
  'tiranway',
  'chauranway',
  'pachanway',
  'chhiyanway',
  'satanway',
  'athanway',
  'ninyanway',
];

/// An amount written out the way it would be said, or put on a receipt:
/// `Rs 1,20,000` reads back as "Ek lakh bees hazaar rupay".
///
/// Crore, lakh, hazaar, sau — the Pakistani scale, not the western one, so a
/// hundred thousand is a lakh and not "one hundred thousand". Money is counted
/// out loud here before it is written down, and a figure the farm can say is a
/// figure it can check.
String rsInWords(num value) {
  var left = value.abs().round();
  if (left == 0) return 'sifar rupay';

  final parts = <String>[];
  void take(int size, String name) {
    final count = left ~/ size;
    if (count == 0) return;
    parts.add('${_spoken[count]} $name');
    left -= count * size;
  }

  take(10000000, 'crore');
  take(100000, 'lakh');
  take(1000, 'hazaar');
  take(100, 'sau');
  if (left > 0) parts.add(_spoken[left]);

  final said = '${parts.join(' ')} rupay';
  final sentence = said[0].toUpperCase() + said.substring(1);
  return value < 0 ? 'Manfi $said' : sentence;
}

final _dayMonth = DateFormat('d MMM');
final _dayMonthYear = DateFormat('d MMM yyyy');
final _monthName = DateFormat('MMMM yyyy');
final _monthShort = DateFormat('MMM yyyy');
final _monthOnly = DateFormat('MMM');
final _timeStamp = DateFormat('d MMM, h:mm a');
final _clock = DateFormat('h:mm a');

String fmtDate(DateTime d) => d.year == DateTime.now().year
    ? _dayMonth.format(d)
    : _dayMonthYear.format(d);

String fmtDateFull(DateTime d) => _dayMonthYear.format(d);

/// The days of one stretch inside a single month: `1–10 Nov`, and
/// `1–10 Nov 2025` once the year is no longer this one.
String daySpan(DateTime from, DateTime to) {
  final month = from.year == DateTime.now().year
      ? _monthOnly.format(from)
      : _monthShort.format(from);
  return '${from.day}–${to.day} $month';
}

String fmtStamp(DateTime d) => _timeStamp.format(d);

/// The time of day on its own — for a chat line, where the date is already
/// written once above the run of messages it belongs to.
String fmtClock(DateTime d) => _clock.format(d);

/// `2026-09` -> `September 2026`
String monthName(String monthId) {
  final d = _parseMonthId(monthId);
  return d == null ? monthId : _monthName.format(d);
}

/// `2026-09` -> `Sep 2026`
String monthShort(String monthId) {
  final d = _parseMonthId(monthId);
  return d == null ? monthId : _monthShort.format(d);
}

DateTime? _parseMonthId(String monthId) {
  final parts = monthId.split('-');
  if (parts.length < 2) return null;
  // A second period inside one month is `2026-09b`, so the month part can
  // carry a letter. Read the digits and ignore the rest.
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
  if (y == null || m == null) return null;
  return DateTime(y, m);
}

/// The month after `monthId`, as an id.
String nextMonthId(String monthId) {
  final d = _parseMonthId(monthId) ?? DateTime.now();
  final next = DateTime(d.year, d.month + 1);
  return '${next.year.toString().padLeft(4, '0')}-'
      '${next.month.toString().padLeft(2, '0')}';
}

/// The id for the period that opens when `monthId` is sealed on `sealedOn`.
///
/// Settle on the last day of the month and the next period is next month, as
/// it always was. Settle in the middle and the rest of the month is a period
/// of its own, so September gets `2026-09b`, then `2026-09c`. The letters sort
/// after the bare id and before the next month, which is what the "oldest open
/// period" lookup relies on.
String nextPeriodId(String monthId, DateTime sealedOn) {
  if (isLastDayOfMonth(sealedOn)) return nextMonthId(monthId);

  final parts = monthId.split('-');
  if (parts.length < 2) return nextMonthId(monthId);
  final stem = '${parts[0]}-${parts[1].replaceAll(RegExp(r'[^0-9]'), '')}';
  final suffix = parts[1].replaceAll(RegExp(r'[^a-z]'), '');
  // '' -> 'b', 'b' -> 'c'. Twenty-five settlements in one month is not a
  // thing, but wrapping to the next month beats writing '{'.
  if (suffix.isEmpty) return '${stem}b';
  final next = suffix.codeUnitAt(suffix.length - 1) + 1;
  if (next > 'z'.codeUnitAt(0)) return nextMonthId(monthId);
  return stem + String.fromCharCode(next);
}

/// The days a period actually covered, written out in full.
///
/// The name alone is not enough on the line that marks where a period ended:
/// "September 2026" does not say whether that ran to the 30th or to the 14th,
/// and that is exactly what somebody reading down the ledger wants to know.
String periodDates(FarmMonth period) {
  final from = period.from;
  if (from == null) return '';
  final to = period.to;
  if (to == null) return fmtDateFull(from);
  return '${fmtDateFull(from)} — ${fmtDateFull(to)}';
}

/// The first day a period will take an entry for.
///
/// The floor on how far back an ordinary entry may be dated. A period that
/// says when it began is taken at its word; one that does not is read off
/// its own name, so `2026-10` opens on the first of October. The last
/// fallback is the far past, which lets the entry through rather than
/// refusing one because a period document is missing.
DateTime periodFirstDay(FarmMonth period) {
  final from = period.from;
  if (from != null) return DateTime(from.year, from.month, from.day);
  final named = _parseMonthId(period.id);
  return named ?? DateTime(2000);
}

/// What to call a period on screen.
///
/// A whole calendar month is just its name. Anything shorter is named by the
/// days it covers, because "September" would be a lie on a period that ran to
/// the 14th.
String periodLabel(FarmMonth period, {bool short = false}) {
  final from = period.from;
  final to = period.to ?? (period.isOpen ? DateTime.now() : null);
  final name = short ? monthShort(period.id) : monthName(period.id);

  if (from == null) return name;
  final wholeMonth =
      from.day == 1 &&
      (to == null || (isLastDayOfMonth(to) && to.month == from.month));
  if (wholeMonth) return name;

  // Inside one month the month is said once, at the end: "1–14 Sep 2026".
  // Across two it goes on both days: "28 Sep–3 Oct".
  final sameMonth =
      to != null && to.month == from.month && to.year == from.year;
  final start = sameMonth ? '${from.day}' : _dayMonth.format(from);
  final end = to == null
      ? 'now'
      : sameMonth
      ? '${to.day}'
      : _dayMonth.format(to);
  return '$start–$end${sameMonth ? ' ${_monthShort.format(from)}' : ''}';
}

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

/// A run's name: '1–10 December'. Two numbers, a dash and a month name,
/// so nothing in it goes through the words table.
String runLabel(String id, {bool short = false}) {
  final from = runFrom(id);
  final to = runTo(id);
  final month = monthName(
    '${from.year}-${from.month.toString().padLeft(2, '0')}',
  );
  return short
      ? '${from.day}–${to.day} ${month.split(' ').first}'
      : '${from.day}–${to.day} $month';
}
