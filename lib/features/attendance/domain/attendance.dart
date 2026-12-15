import 'package:equatable/equatable.dart';

import '../../../core/error/failure.dart';
import '../../../core/utils/card_number.dart';
import '../../auth/domain/entities/session.dart';
import '../../classes/domain/entities/tutor_class.dart';
import '../../students/domain/entities/student.dart';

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

abstract class AttendanceRepository {
  Future<ScanResult> scan(String card);
  Future<MarkResult> mark(Student student, ScanClass klass);
  Future<int> syncPending();

  /// Keep a copy of who is in which class (offline scans)
  Future<void> refreshOfflineCopy();
}

/// Is attendance open at [now] for a class from [start] to [end] on [day]?
bool attendanceOpen(TutorSettings s, DateTime day, String start, String end, DateTime now) {
  if (s.attendanceNoTimeLimit) return true;
  DateTime at(String hhmm) {
    final p = hhmm.split(':');
    return DateTime(day.year, day.month, day.day, int.tryParse(p.first) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  final from = at(start).subtract(Duration(minutes: s.attendanceBeforeMinutes));
  final to = at(end).add(Duration(minutes: s.attendanceAfterMinutes));
  return !now.isBefore(from) && !now.isAfter(to);
}

/// Offline: today's classes of a student from the phone's copies
List<ScanClass> offlineClasses({
  required List<TutorClass> classes,
  required Set<int> categoryIds,
  required Map<int, bool> freeCards,
  required TutorSettings settings,
  required DateTime now,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final month = DateTime(now.year, now.month);
  final out = <ScanClass>[];

  for (final c in classes) {
    if (c.id == null) continue;
    for (final cat in c.categories) {
      if (cat.id == null || !categoryIds.contains(cat.id)) continue;
      final inMonths = !month.isBefore(DateTime(cat.startMonth.year, cat.startMonth.month)) &&
          !month.isAfter(DateTime(cat.endMonth.year, cat.endMonth.month));
      if (!inMonths) continue;
      for (final s in cat.schedules) {
        if (s.dayOfWeek != now.weekday) continue;
        out.add(ScanClass(
          classId: c.id!,
          className: c.name,
          categoryId: cat.id!,
          categoryName: cat.name,
          date: today,
          startTime: s.startTime,
          endTime: s.endTime,
          hall: s.hall,
          open: attendanceOpen(settings, today, s.startTime, s.endTime, now),
          freeCard: freeCards[cat.id] ?? false,
        ));
      }
    }
  }
  out.sort((a, b) => a.startTime.compareTo(b.startTime));
  return out;
}

class ScanCard {
  const ScanCard(this._repository);

  final AttendanceRepository _repository;

  Future<ScanResult> call(String typedOrScanned) {
    final card = CardNumber.normalize(typedOrScanned);
    if (card == null) throw const Failure('Scan or type the card.', type: FailureType.validation);
    return _repository.scan(card);
  }
}

class MarkAttendance {
  const MarkAttendance(this._repository);

  final AttendanceRepository _repository;

  Future<MarkResult> call(Student student, ScanClass klass) {
    if (klass.alreadyMarked) return Future.value(const MarkResult(alreadyMarked: true));
    if (!klass.open) {
      throw const Failure('Attendance is not open for this class now.', type: FailureType.validation);
    }
    return _repository.mark(student, klass);
  }
}

class SyncPendingAttendance {
  const SyncPendingAttendance(this._repository);

  final AttendanceRepository _repository;

  Future<int> call() async {
    await _repository.refreshOfflineCopy();
    return _repository.syncPending();
  }
}
