import 'package:equatable/equatable.dart';

double _d(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
int _i(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double? _pct(Object? v) => v is num ? v.toDouble() : null;
List<Map<String, dynamic>> _maps(Object? v) => [for (final x in (v as List? ?? const [])) if (x is Map<String, dynamic>) x];

/// A student in a report list
class ReportStudent extends Equatable {
  const ReportStudent({required this.id, required this.name, required this.cardNumber, this.time});

  final int? id;
  final String name;
  final String cardNumber;

  /// When attendance was marked ("08:15")
  final String? time;

  factory ReportStudent.fromJson(Map<String, dynamic> j) => ReportStudent(
        id: (j['id'] as num?)?.toInt(),
        name: '${j['name'] ?? ''}',
        cardNumber: '${j['card_number'] ?? ''}',
        time: j['time'] as String?,
      );

  @override
  List<Object?> get props => [id, name, cardNumber, time];
}

/// Daily attendance: one day, each class held (GET /reports/day-attendance)
class DayAttendance extends Equatable {
  const DayAttendance({required this.date, required this.dateLabel, required this.classes});

  final String date;
  final String dateLabel;
  final List<DayClass> classes;

  int get total => classes.fold(0, (n, c) => n + c.total);
  int get present => classes.fold(0, (n, c) => n + c.present);
  int get absent => classes.fold(0, (n, c) => n + c.absent);

  factory DayAttendance.fromJson(Map<String, dynamic> j) => DayAttendance(
        date: '${j['date']}',
        dateLabel: '${j['date_label'] ?? j['date']}',
        classes: _maps(j['classes']).map(DayClass.fromJson).toList(),
      );

  @override
  List<Object?> get props => [date, classes];
}

class DayClass extends Equatable {
  const DayClass({
    required this.className,
    required this.categoryName,
    required this.startTime,
    required this.endTime,
    required this.presentStudents,
    required this.absentStudents,
    this.hall,
  });

  final String className;
  final String categoryName;
  final String startTime;
  final String endTime;
  final String? hall;
  final List<ReportStudent> presentStudents;
  final List<ReportStudent> absentStudents;

  int get present => presentStudents.length;
  int get absent => absentStudents.length;
  int get total => present + absent;
  double? get percent => total == 0 ? null : present * 100 / total;

  factory DayClass.fromJson(Map<String, dynamic> j) => DayClass(
        className: '${j['class_name'] ?? 'Class'}',
        categoryName: '${j['category_name'] ?? ''}',
        startTime: '${j['start_time'] ?? ''}',
        endTime: '${j['end_time'] ?? ''}',
        hall: j['hall'] as String?,
        presentStudents: _maps(j['present_students']).map(ReportStudent.fromJson).toList(),
        absentStudents: _maps(j['absent_students']).map(ReportStudent.fromJson).toList(),
      );

  @override
  List<Object?> get props => [className, categoryName, startTime, endTime, hall, presentStudents, absentStudents];
}

/// Class attendance in a date range, most present first (GET /reports/class-attendance)
class ClassAttendance extends Equatable {
  const ClassAttendance({
    required this.className,
    required this.categoryName,
    required this.from,
    required this.to,
    required this.days,
    required this.rows,
    this.average,
  });

  final String className;
  final String categoryName;
  final DateTime from;
  final DateTime to;

  /// Class days held in the range
  final int days;
  final double? average;
  final List<AttendanceRow> rows;

  factory ClassAttendance.fromJson(Map<String, dynamic> j) => ClassAttendance(
        className: '${j['class_name'] ?? 'Class'}',
        categoryName: '${j['category_name'] ?? ''}',
        from: DateTime.tryParse('${j['from']}') ?? DateTime(2000),
        to: DateTime.tryParse('${j['to']}') ?? DateTime(2000),
        days: _i(j['days']),
        average: _pct(j['average']),
        rows: _maps(j['students']).map(AttendanceRow.fromJson).toList(),
      );

  @override
  List<Object?> get props => [className, categoryName, from, to, days, average, rows];
}

class AttendanceRow extends Equatable {
  const AttendanceRow({required this.student, required this.held, required this.present, this.percent});

  final ReportStudent student;
  final int held;
  final int present;
  final double? percent;

  int get absent => held - present < 0 ? 0 : held - present;

  factory AttendanceRow.fromJson(Map<String, dynamic> j) => AttendanceRow(
        student: ReportStudent.fromJson(j),
        held: _i(j['held']),
        present: _i(j['present']),
        percent: _pct(j['percent']),
      );

  @override
  List<Object?> get props => [student, held, present, percent];
}

/// Daily collection: the money and receipts of one day (GET /reports/day-collection)
class DayCollection extends Equatable {
  const DayCollection({
    required this.date,
    required this.dateLabel,
    required this.total,
    required this.count,
    required this.classFees,
    required this.admissions,
    required this.cards,
    required this.institute,
    required this.byMethod,
    required this.receipts,
  });

  final String date;
  final String dateLabel;
  final double total;
  final int count;
  final double classFees;
  final double admissions;
  final double cards;

  /// Kept by the institute (classes at an institute)
  final double institute;

  /// cash -> 12000, bank_transfer -> 3000
  final Map<String, double> byMethod;
  final List<CollectionReceipt> receipts;

  factory DayCollection.fromJson(Map<String, dynamic> j) => DayCollection(
        date: '${j['date']}',
        dateLabel: '${j['date_label'] ?? j['date']}',
        total: _d(j['total']),
        count: _i(j['count']),
        classFees: _d(j['class_fees']),
        admissions: _d(j['admissions']),
        cards: _d(j['cards']),
        institute: _d(j['institute']),
        byMethod: {
          for (final e in ((j['by_method'] is Map ? j['by_method'] as Map : const {})).entries) '${e.key}': _d(e.value),
        },
        receipts: _maps(j['receipts']).map(CollectionReceipt.fromJson).toList(),
      );

  @override
  List<Object?> get props => [date, total, count, classFees, admissions, cards, institute, byMethod, receipts];
}

class CollectionReceipt extends Equatable {
  const CollectionReceipt({
    required this.receiptNo,
    required this.time,
    required this.student,
    required this.total,
    required this.method,
    required this.items,
    this.cancelled = false,
  });

  final String receiptNo;
  final String time;
  final ReportStudent? student;
  final double total;
  final String method;
  final bool cancelled;
  final List<String> items;

  factory CollectionReceipt.fromJson(Map<String, dynamic> j) => CollectionReceipt(
        receiptNo: '${j['receipt_no'] ?? ''}',
        time: '${j['time'] ?? ''}',
        student: j['student'] is Map<String, dynamic> ? ReportStudent.fromJson(j['student'] as Map<String, dynamic>) : null,
        total: _d(j['total']),
        method: '${j['payment_method'] ?? 'cash'}',
        cancelled: j['cancelled'] == true,
        items: [for (final i in _maps(j['items'])) '${i['description'] ?? ''}'],
      );

  @override
  List<Object?> get props => [receiptNo, time, student, total, method, cancelled, items];
}
