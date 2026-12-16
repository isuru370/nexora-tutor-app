import 'package:equatable/equatable.dart';

/// Class fees (same rules as the server):
///   monthly  -> one payment a month, from the month the student joined
///   per class -> one payment for each day the student came
///   free card -> nothing to pay

const paymentMethods = <String, String>{
  'cash': 'Cash',
  'card': 'Card',
  'bank_transfer': 'Bank transfer',
  'online': 'Online',
  'cheque': 'Cheque',
};

/// early = a later month that has not started (paid early if the parent wants)
enum FeeStatus { paid, due, early, noAttendance, free }

FeeStatus feeStatusFrom(String? v) => switch (v) {
      'paid' => FeeStatus.paid,
      'advance' => FeeStatus.early,
      'no_attendance' => FeeStatus.noAttendance,
      'free' => FeeStatus.free,
      _ => FeeStatus.due,
    };

class FeeMonth extends Equatable {
  const FeeMonth({
    required this.month,
    required this.label,
    required this.status,
    this.attendance = 0,
    this.receiptNo,
    this.tute = false,
  });

  /// 2027-01
  final String month;

  /// January 2027
  final String label;
  final FeeStatus status;

  /// Days the student came that month
  final int attendance;
  final String? receiptNo;
  final bool tute;

  /// "No attendance" months can be paid too (the app only warns)
  bool get canPay => status == FeeStatus.due || status == FeeStatus.early || status == FeeStatus.noAttendance;

  /// Marks made on this phone and not sent yet
  FeeMonth withMoreAttendance(int n) => n == 0
      ? this
      : FeeMonth(
          month: month,
          label: label,
          status: status == FeeStatus.noAttendance ? FeeStatus.due : status,
          attendance: attendance + n,
          receiptNo: receiptNo,
          tute: tute,
        );

  FeeMonth paidOnPhone(String offlineNo, {bool tute = false}) =>
      FeeMonth(month: month, label: label, status: FeeStatus.paid, attendance: attendance, receiptNo: offlineNo, tute: this.tute || tute);

  @override
  List<Object?> get props => [month, label, status, attendance, receiptNo, tute];
}

class FeeDay extends Equatable {
  const FeeDay({required this.sessionId, required this.date, required this.label, required this.status, this.receiptNo});

  final int sessionId;
  final DateTime date;
  final String label;
  final FeeStatus status;
  final String? receiptNo;

  bool get canPay => status == FeeStatus.due;

  FeeDay paidOnPhone(String offlineNo) =>
      FeeDay(sessionId: sessionId, date: date, label: label, status: FeeStatus.paid, receiptNo: offlineNo);

  @override
  List<Object?> get props => [sessionId, date, label, status, receiptNo];
}

/// One class category of the student, with its months / days
class FeeClass extends Equatable {
  const FeeClass({
    required this.enrollmentId,
    required this.className,
    required this.categoryId,
    required this.categoryName,
    required this.monthly,
    required this.freeCard,
    required this.amount,
    this.feeOptionName,
    this.months = const [],
    this.days = const [],
    this.lastPaid,
  });

  final int enrollmentId;
  final String className;
  final int categoryId;
  final String categoryName;
  final bool monthly;
  final bool freeCard;
  final String? feeOptionName;

  /// For one month / one day
  final double amount;
  final List<FeeMonth> months;
  final List<FeeDay> days;
  final String? lastPaid;

  String get name => '$className · $categoryName';

  int get due => monthly ? months.where((m) => m.status == FeeStatus.due).length : days.where((d) => d.status == FeeStatus.due).length;

  double get dueTotal => due * amount;

  FeeMonth? get lastPaidMonth => months.where((m) => m.status == FeeStatus.paid).lastOrNull;
  FeeDay? get lastPaidDay => days.where((d) => d.status == FeeStatus.paid).lastOrNull;
  List<FeeDay> get unpaidDays => days.where((d) => d.canPay).toList();

  /// "November 2026" / "8 Dec 2026" (null = never paid)
  String? get lastPaidLabel => monthly ? lastPaidMonth?.label : lastPaidDay?.label;

  /// The month to pay next: always the one right after the last paid
  /// month (November paid -> December), whatever its attendance. Never paid:
  /// the first month. null = the last month is paid.
  FeeMonth? get nextMonth {
    if (months.isEmpty) return null;
    final last = months.lastIndexWhere((m) => m.status == FeeStatus.paid);
    if (last == -1) return months.first;
    return last + 1 < months.length ? months[last + 1] : null;
  }

  /// Per class day: the first unpaid day after the last paid day
  FeeDay? get nextDay {
    final last = days.lastIndexWhere((d) => d.status == FeeStatus.paid);
    for (var i = last + 1; i < days.length; i++) {
      if (days[i].canPay) return days[i];
    }
    return null;
  }

  /// This month (2026-12) of a monthly class
  FeeMonth? monthOf(DateTime now) {
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    return months.where((m) => m.month == ym).firstOrNull;
  }

  FeeClass copyWith({List<FeeMonth>? months, List<FeeDay>? days}) => FeeClass(
        enrollmentId: enrollmentId,
        className: className,
        categoryId: categoryId,
        categoryName: categoryName,
        monthly: monthly,
        freeCard: freeCard,
        amount: amount,
        feeOptionName: feeOptionName,
        months: months ?? this.months,
        days: days ?? this.days,
        lastPaid: lastPaid,
      );

  @override
  List<Object?> get props => [enrollmentId, className, categoryId, categoryName, monthly, freeCard, amount, feeOptionName, months, days, lastPaid];
}

/// A month or a day ticked on the pay screen
class FeePick extends Equatable {
  const FeePick({required this.enrollmentId, required this.amount, required this.description, this.month, this.sessionId, this.tute = false});

  final int enrollmentId;
  final String? month;
  final int? sessionId;
  final double amount;
  final String description;
  final bool tute;

  String get key => '$enrollmentId:${month ?? 's$sessionId'}';

  FeePick withTute(bool on) =>
      FeePick(enrollmentId: enrollmentId, amount: amount, description: description, month: month, sessionId: sessionId, tute: on);

  Map<String, dynamic> toJson() => {
        'enrollment_id': enrollmentId,
        if (month != null) 'month': month,
        if (sessionId != null) 'session_id': sessionId,
        if (month != null) 'tute': tute,
      };

  @override
  List<Object?> get props => [enrollmentId, month, sessionId, amount, description, tute];
}

class StudentFees {
  const StudentFees({required this.classes, this.offline = false});

  final List<FeeClass> classes;

  /// From the copy on the phone (no internet)
  final bool offline;
}

/// The server's JSON -> the models
abstract final class FeeClassModel {
  static List<FeeClass> fromList(List list) => [
        for (final c in list)
          if (c is Map)
            FeeClass(
              enrollmentId: (c['enrollment_id'] as num).toInt(),
              className: (c['class_name'] ?? '').toString(),
              categoryId: (c['category_id'] as num).toInt(),
              categoryName: (c['category_name'] ?? '').toString(),
              monthly: c['fee_type'] == 'monthly',
              freeCard: c['free_card'] == true,
              feeOptionName: c['fee_option_name'] as String?,
              amount: (c['amount'] as num? ?? 0).toDouble(),
              lastPaid: c['last_paid'] as String?,
              months: [
                for (final m in (c['months'] as List? ?? const []))
                  if (m is Map)
                    FeeMonth(
                      month: m['month'].toString(),
                      label: (m['label'] ?? m['month']).toString(),
                      status: feeStatusFrom(m['status'] as String?),
                      attendance: (m['attendance'] as num? ?? 0).toInt(),
                      receiptNo: m['receipt_no'] as String?,
                      tute: m['tute'] == true,
                    ),
              ],
              days: [
                for (final d in (c['days'] as List? ?? const []))
                  if (d is Map)
                    FeeDay(
                      sessionId: (d['session_id'] as num).toInt(),
                      date: DateTime.tryParse(d['date'].toString()) ?? DateTime(2000),
                      label: (d['label'] ?? d['date']).toString(),
                      status: feeStatusFrom(d['status'] as String?),
                      receiptNo: d['receipt_no'] as String?,
                    ),
              ],
            ),
      ];
}
