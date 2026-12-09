import 'package:cloud_firestore/cloud_firestore.dart';
import 'helpers.dart';

/// One customer's khaata bill for one month.
///
/// A bill carries whatever was left unpaid from last month, so a customer who
/// pays Rs 6,000 against Rs 6,600 sees the Rs 600 again on the next bill rather
/// than it quietly disappearing. The document id is `customerId_YYYY-MM`, which
/// makes raising the same month twice harmless.
class Bill {
  Bill({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.monthId,
    required this.litres,
    required this.thisMonth,
    this.otherLitres = 0,
    this.otherAmount = 0,
    required this.previousBalance,
    required this.paid,
    required this.createdAt,
    this.txnId,
    this.settledAt,
  });

  final String id;
  final String customerId;
  final String customerName;
  final String monthId;

  /// Milk delivered this month, all of it — what the buyer is being billed
  /// for, whichever farm's cattle it came from.
  final num litres;

  /// What this month's milk came to.
  final num thisMonth;

  /// How much of [litres] and [thisMonth] is the other farm's.
  ///
  /// Inside the totals, not added to them, the same way round as on each
  /// day — see [Delivery.otherLitres]. A bill raised before any of this
  /// says nothing here, so it reads as entirely the farm's own, which is
  /// what it was.
  ///
  /// Carried on the bill rather than worked out from the days each time it
  /// is drawn, because the days behind a bill get billed and move on, and
  /// the bill the buyer was handed has to keep saying what it said.
  final num otherLitres;
  final num otherAmount;

  /// Left over from the month before.
  final num previousBalance;

  /// Paid against this bill so far — part payments are normal.
  final num paid;

  final DateTime createdAt;
  final DateTime? settledAt;

  /// The sale this bill wrote onto the farm's own ledger.
  ///
  /// Kept so taking the bill back can take that row with it. A bill
  /// raised before this was written carries none, and undoing one of
  /// those leaves the sale to be taken off by hand — which the page
  /// says rather than pretending otherwise.
  final String? txnId;

  num get total => thisMonth + previousBalance;

  /// This month's milk split between the two farms.
  ///
  /// Only this month's — what was carried over is money, not milk, and
  /// splitting it would be inventing a figure. The buyer still owes
  /// [total] either way: the split is for the two farms to read, not a
  /// second bill to hand him.
  num get ourLitres {
    final ours = litres - otherLitres;
    return ours > 0 ? ours : 0;
  }

  num get ourAmount {
    final ours = thisMonth - otherAmount;
    return ours > 0 ? ours : 0;
  }

  /// Whether this bill has any of the other farm's milk on it, and so has
  /// three figures to show rather than one.
  bool get shared => otherLitres > 0 || otherAmount > 0;
  num get balance => total - paid;
  bool get isSettled => balance <= 0;
  bool get isPartPaid => paid > 0 && !isSettled;

  String get statusLabel {
    if (isSettled) return 'Paid';
    if (isPartPaid) return 'Part paid';
    return 'Unpaid';
  }

  /// `customerId_YYYY-MM`
  static String idFor(String customerId, String monthId) =>
      '${customerId}_$monthId';

  factory Bill.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const {};
    return Bill(
      id: doc.id,
      customerId: s(m['customerId']),
      customerName: s(m['customerName']),
      monthId: s(m['monthId']),
      litres: n(m['litres']),
      thisMonth: n(m['thisMonth']),
      otherLitres: n(m['otherLitres']),
      otherAmount: n(m['otherAmount']),
      previousBalance: n(m['previousBalance']),
      paid: n(m['paid']),
      createdAt: dtOr(m['createdAt']),
      settledAt: dt(m['settledAt']),
      txnId: m['txnId'] == null ? null : s(m['txnId']),
    );
  }
}
