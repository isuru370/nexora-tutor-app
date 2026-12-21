import 'package:equatable/equatable.dart';

/// One student's month: attendance per class and the receipts paid
/// (GET /students/{id}/history?month=YYYY-MM).
class StudentHistory extends Equatable {
  const StudentHistory({
    required this.month,
    required this.monthLabel,
    required this.classes,
    required this.payments,
    required this.paid,
  });

  /// "2026-12"
  final String month;

  /// "December 2026"
  final String monthLabel;
  final List<HistoryClass> classes;
  final List<HistoryPayment> payments;

  /// Paid this month (cancelled receipts not counted)
  final double paid;

  int get held => classes.fold(0, (n, c) => n + c.held);
  int get present => classes.fold(0, (n, c) => n + c.present);

  /// null = no class day this month
  double? get percent => held == 0 ? null : present * 100 / held;

  factory StudentHistory.fromJson(Map<String, dynamic> j) => StudentHistory(
        month: '${j['month'] ?? ''}',
        monthLabel: '${j['month_label'] ?? j['month'] ?? ''}',
        classes: [
          for (final c in (j['classes'] as List? ?? const []))
            if (c is Map<String, dynamic>) HistoryClass.fromJson(c),
        ],
        payments: [
          for (final p in (j['payments'] as List? ?? const []))
            if (p is Map<String, dynamic>) HistoryPayment.fromJson(p),
        ],
        paid: (j['paid'] as num?)?.toDouble() ?? 0,
      );

  @override
  List<Object?> get props => [month, classes, payments, paid];
}

/// One class (category) of the month
class HistoryClass extends Equatable {
  const HistoryClass({
    required this.className,
    required this.categoryName,
    required this.held,
    required this.present,
    required this.days,
    this.freeCard = false,
  });

  final String className;
  final String categoryName;
  final int held;
  final int present;
  final bool freeCard;

  /// Each class day held: came (true) or not (false)
  final List<HistoryDay> days;

  int get absent => held - present;
  double? get percent => held == 0 ? null : present * 100 / held;

  factory HistoryClass.fromJson(Map<String, dynamic> j) => HistoryClass(
        className: '${j['class_name'] ?? 'Class'}',
        categoryName: '${j['category_name'] ?? ''}',
        held: (j['held'] as num?)?.toInt() ?? 0,
        present: (j['present'] as num?)?.toInt() ?? 0,
        freeCard: j['free_card'] == true,
        days: [
          for (final d in (j['days'] as List? ?? const []))
            if (d is Map<String, dynamic>)
              HistoryDay(DateTime.tryParse('${d['date']}') ?? DateTime(2000), d['present'] == true),
        ],
      );

  @override
  List<Object?> get props => [className, categoryName, held, present, freeCard, days];
}

class HistoryDay extends Equatable {
  const HistoryDay(this.date, this.present);

  final DateTime date;
  final bool present;

  @override
  List<Object?> get props => [date, present];
}

/// A receipt paid this month
class HistoryPayment extends Equatable {
  const HistoryPayment({
    required this.id,
    required this.receiptNo,
    required this.paidAt,
    required this.total,
    required this.method,
    required this.items,
    this.cancelled = false,
  });

  final int id;
  final String receiptNo;
  final DateTime? paidAt;
  final double total;
  final String method;
  final bool cancelled;

  /// "Grade 9 Maths · Dec 2026" and its amount
  final List<(String, double)> items;

  factory HistoryPayment.fromJson(Map<String, dynamic> j) => HistoryPayment(
        id: (j['id'] as num?)?.toInt() ?? 0,
        receiptNo: '${j['receipt_no'] ?? ''}',
        paidAt: DateTime.tryParse('${j['paid_at']}')?.toLocal(),
        total: (j['total'] as num?)?.toDouble() ?? 0,
        method: '${j['payment_method'] ?? 'cash'}',
        cancelled: j['cancelled'] == true,
        items: [
          for (final i in (j['items'] as List? ?? const []))
            if (i is Map<String, dynamic>) ('${i['description'] ?? ''}', (i['amount'] as num?)?.toDouble() ?? 0),
        ],
      );

  @override
  List<Object?> get props => [id, receiptNo, paidAt, total, method, cancelled, items];
}
