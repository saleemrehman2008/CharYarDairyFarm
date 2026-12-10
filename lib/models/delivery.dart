import 'package:cloud_firestore/cloud_firestore.dart';
import 'helpers.dart';

/// One milking's milk to one khaata customer.
///
/// The document id is `customerId_YYYY-MM-DD_milking`, so marking the same
/// milking twice overwrites rather than doubles — which matters when two
/// co-founders are both out on the round with the app open. Morning and
/// evening are two ids and never collide, because they are two lots of milk.
///
/// Days written before the round knew about milkings have an id with no
/// milking on the end and nothing in [shift]. They are read, billed and
/// corrected exactly as they always were, and they count as the whole of
/// that day.
class Delivery {
  Delivery({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.date,
    required this.monthId,
    required this.litres,
    required this.rate,
    this.otherLitres = 0,
    required this.slot,
    this.shift,
    required this.deliveredByName,
    this.billId,
    this.billed = false,
    required this.createdAt,
  });

  final String id;
  final String customerId;
  final String customerName;
  final DateTime date;
  final String monthId;
  final num litres;
  final num rate;

  /// How many of [litres] are the other farm's.
  ///
  /// Inside the day's litres, not on top of them: the buyer took eighty
  /// litres and thirty-six of them were his. Said this way round, every
  /// figure the app already draws — what the buyer owes, the bill total,
  /// the month's milk — stays exactly the figure it is today, because a day
  /// written before any of this says nothing here and nothing minus nothing
  /// is the whole day.
  final num otherLitres;

  /// Which round the customer is on — morning or evening. His standing
  /// arrangement, not what this record is about.
  final String slot;

  /// Which milking this milk came from. Null on a day written before the
  /// round counted them separately, which means "the whole of that day".
  final String? shift;
  final String deliveredByName;

  /// Set once the month's bill has been raised, so a delivery is never billed
  /// twice.
  final String? billId;

  /// The same fact as [billId], as a flag Firestore can be asked about — a
  /// missing field cannot be queried for, and the app needs to find days that
  /// have not been billed yet.
  final bool billed;

  final DateTime createdAt;

  /// What this day is worth, which is nothing until a rate is agreed.
  ///
  /// The whole day, which is what the buyer owes for it. He took the milk
  /// and he pays for all of it; whose cattle it came from is between the
  /// two farms and no business of his.
  num get amount => litres * rate;

  /// The farm's own milk on this day, and what it earned.
  ///
  /// Clamped at nothing, because a day claiming more of the other farm's
  /// milk than it has litres is a mistake, and a mistake should read as
  /// nothing earned rather than as money owed back.
  num get ourLitres {
    final ours = litres - otherLitres;
    return ours > 0 ? ours : 0;
  }

  num get ourAmount => ourLitres * rate;

  /// The other farm's milk on this day, and what the farm owes him for it.
  num get otherAmount => otherLitres * rate;

  /// Whether any of this day belongs to the other farm.
  bool get shared => otherLitres > 0;

  /// Whether anybody has said what a litre was worth on this day.
  ///
  /// Milk goes out first and the rate is settled every ten days, so a
  /// day sits here with litres and no price on it. Nothing may be billed
  /// until this is true — a bill for milk at no rate is a bill for
  /// nothing, handed to somebody who took real milk.
  bool get rateAgreed => rate > 0;

  bool get isBilled => billed || billId != null;

  /// `customerId_YYYY-MM-DD_milking`, and without the milking for a day
  /// written before the round counted them.
  static String idFor(String customerId, DateTime date, [String? shift]) =>
      shift == null || shift.isEmpty
      ? '${customerId}_${dayKey(date)}'
      : '${customerId}_${dayKey(date)}_$shift';

  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  factory Delivery.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    final date = dtOr(m['date']);
    return Delivery(
      id: doc.id,
      customerId: s(m['customerId']),
      customerName: s(m['customerName']),
      date: date,
      monthId: s(m['monthId']).isEmpty ? monthIdOf(date) : s(m['monthId']),
      litres: n(m['litres']),
      rate: n(m['rate']),
      otherLitres: n(m['otherLitres']),
      slot: s(m['slot']).isEmpty ? 'morning' : s(m['slot']),
      shift: s(m['shift']).isEmpty ? null : s(m['shift']),
      deliveredByName: s(m['deliveredByName']),
      billId: m['billId'] == null ? null : s(m['billId']),
      billed: b(m['billed']),
      createdAt: dtOr(m['createdAt'], date),
    );
  }
}

/// What the other farm's part of a stretch of days comes to, at a rate.
///
/// Khaata milk is worth nothing until the two of them settle, and both
/// farms' milk goes to the same buyer on the same round. So the moment a
/// rate is agreed is also the moment the other farm's share of those days
/// becomes a figure — and the farm should see that figure before it says
/// yes, not find it on his account afterwards.
///
/// Days already on a bill are left out, exactly as the re-rating leaves
/// them out: a day the buyer has been asked for is not re-priced, so
/// nothing of it moves on anybody's account either.
({int days, num litres, num amount}) otherFarmOver(
  List<Delivery> days,
  num rate,
) {
  if (rate <= 0) return (days: 0, litres: 0, amount: 0);
  var count = 0;
  num litres = 0;
  for (final d in days) {
    if (d.isBilled) continue;
    final his = d.otherLitres > d.litres ? d.litres : d.otherLitres;
    if (his <= 0) continue;
    count++;
    litres += his;
  }
  return (days: count, litres: litres, amount: (litres * rate).round());
}
