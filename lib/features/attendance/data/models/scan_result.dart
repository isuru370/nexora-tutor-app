import 'package:equatable/equatable.dart';

import 'package:nexora_tutor/features/students/data/models/student_model.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

/// One of today's classes for the scanned student.
class ScanClass extends Equatable {
  const ScanClass({
    required this.classId,
    required this.className,
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.sessionId,
    this.hall,
    this.open = true,
    this.alreadyMarked = false,
    this.freeCard = false,
    this.feeOptionName,
    this.monthCount,
    this.feePaid,
    this.feeLabel,
    this.feeAmount,
    this.feeMonth,
    this.lastPaid,
    this.monthDays,
  });

  /// "December": the month of this fee; lastPaid "November 2026" / "12 Dec 2026"
  final String? feeMonth;
  final String? lastPaid;

  /// Class days held this month so far (server only)
  final int? monthDays;

  /// This month's / today's class fee (server only; null offline or free card)
  final bool? feePaid;
  final String? feeLabel;
  final double? feeAmount;

  /// null when worked out offline (the server finds the day)
  final int? sessionId;
  final int classId;
  final String className;
  final int categoryId;
  final String categoryName;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String? hall;

  /// Inside the attendance time
  final bool open;
  final bool alreadyMarked;
  final bool freeCard;
  final String? feeOptionName;

  /// Days present this month (server only)
  final int? monthCount;

  ScanClass copyWith({bool? alreadyMarked, int? monthCount}) => ScanClass(
        sessionId: sessionId,
        classId: classId,
        className: className,
        categoryId: categoryId,
        categoryName: categoryName,
        date: date,
        startTime: startTime,
        endTime: endTime,
        hall: hall,
        open: open,
        alreadyMarked: alreadyMarked ?? this.alreadyMarked,
        freeCard: freeCard,
        feeOptionName: feeOptionName,
        monthCount: monthCount ?? this.monthCount,
        feePaid: feePaid,
        feeLabel: feeLabel,
        feeAmount: feeAmount,
        feeMonth: feeMonth,
        lastPaid: lastPaid,
        monthDays: monthDays,
      );

  @override
  List<Object?> get props =>
      [sessionId, classId, className, categoryId, categoryName, date, startTime, endTime, hall, open, alreadyMarked, freeCard, feeOptionName, monthCount, feePaid, feeLabel, feeAmount, feeMonth, lastPaid, monthDays];
}

class ScanResult {
  const ScanResult({required this.student, required this.classes, this.offline = false, this.reactivated = false});

  /// Was inactive (60 days away / switched off): this scan made the student active again
  final bool reactivated;

  final Student student;
  final List<ScanClass> classes;

  /// Worked out on the phone (no internet)
  final bool offline;

  List<ScanClass> get openToMark => classes.where((c) => c.open && !c.alreadyMarked).toList();
}

/// Why a scan has nothing to mark. The page shows a screen for each.
enum ScanReason { notFound, inactive, notEnrolled, noClass, cancelled }

/// The next class day (shown with "No class today")
class NextClass {
  const NextClass({required this.className, required this.categoryName, required this.date, required this.startTime});

  final String className;
  final String categoryName;
  final DateTime date;
  final String startTime;
}

/// A scan that marks nothing: not in the system, not in a class, no class today ...
class ScanIssue extends Failure {
  const ScanIssue(this.reason, super.message, {required this.card, this.student, this.next}) : super(type: FailureType.validation);

  final ScanReason reason;
  final String card;
  final Student? student;
  final NextClass? next;

  @override
  List<Object?> get props => [...super.props, reason, card, student, next];
}

class MarkResult {
  const MarkResult({required this.alreadyMarked, this.monthCount, this.isSynced = true});

  final bool alreadyMarked;
  final int? monthCount;

  /// false = saved on this phone, sent later
  final bool isSynced;
}

/// The server's JSON -> the models
abstract final class ScanResultModel {
  static ScanResult fromJson(Map<String, dynamic> json) => ScanResult(
        student: StudentModel.fromJson(json['student'] as Map<String, dynamic>),
        classes: [
          for (final c in (json['classes'] as List? ?? const []))
            if (c is Map<String, dynamic>) ScanClassModel.fromJson(c),
        ],
        reactivated: json['reactivated'] == true,
      );
}

abstract final class ScanClassModel {
  static ScanClass fromJson(Map<String, dynamic> j) {
    final s = j['session'] as Map<String, dynamic>;
    final e = (j['enrollment'] as Map<String, dynamic>?) ?? const {};
    final fee = (j['fee'] as Map<String, dynamic>?) ?? const {};
    final hasFee = fee.isNotEmpty && fee['free'] != true;
    return ScanClass(
      sessionId: (s['id'] as num).toInt(),
      classId: (s['class_id'] as num).toInt(),
      className: (s['class_name'] ?? '').toString(),
      categoryId: (s['category_id'] as num).toInt(),
      categoryName: (s['category_name'] ?? '').toString(),
      date: DateTime.parse(s['date'] as String),
      startTime: (s['start_time'] ?? '').toString(),
      endTime: (s['end_time'] ?? '').toString(),
      hall: s['hall'] as String?,
      open: j['open'] == true,
      alreadyMarked: j['already_marked'] == true,
      freeCard: e['free_card'] == true,
      feeOptionName: e['fee_option_name'] as String?,
      monthCount: (j['month_count'] as num?)?.toInt(),
      feePaid: hasFee ? fee['paid'] == true : null,
      feeLabel: hasFee ? fee['label'] as String? : null,
      feeAmount: hasFee ? (fee['amount'] as num?)?.toDouble() : null,
      feeMonth: hasFee ? fee['month'] as String? : null,
      lastPaid: hasFee ? fee['last_paid'] as String? : null,
      monthDays: (j['month_days'] as num?)?.toInt(),
    );
  }
}

abstract final class ScanIssueModel {
  /// 422 with a reason -> the page shows register / add to class / no class today
  static ScanIssue? fromError(Map<String, dynamic> data, String message, String card) {
    final reason = switch (data['reason']) {
      'not_found' => ScanReason.notFound,
      'inactive' => ScanReason.inactive,
      'not_enrolled' => ScanReason.notEnrolled,
      'no_class' => ScanReason.noClass,
      'cancelled' => ScanReason.cancelled,
      _ => null,
    };
    if (reason == null) return null;
    final s = data['student'];
    final n = data['next_class'];
    return ScanIssue(
      reason,
      message,
      card: card,
      student: s is Map<String, dynamic> ? StudentModel.fromJson(s) : null,
      next: n is Map<String, dynamic>
          ? NextClass(
              className: (n['class_name'] ?? '').toString(),
              categoryName: (n['category_name'] ?? '').toString(),
              date: DateTime.parse(n['date'] as String),
              startTime: (n['start_time'] ?? '').toString(),
            )
          : null,
    );
  }
}
