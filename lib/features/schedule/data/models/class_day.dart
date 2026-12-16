import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// One class day on the schedule.
class ClassDay extends Equatable {
  const ClassDay({
    required this.id,
    required this.classId,
    required this.className,
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.hall,
    this.note,
    this.status = 'scheduled',
    this.isExtra = false,
    this.editable = true,
    this.autoCancelled = false,
  });

  final int id;
  final int classId;
  final String className;
  final int categoryId;
  final String categoryName;

  /// The day (no time)
  final DateTime date;

  /// "08:00"
  final String startTime;
  final String endTime;
  final String? hall;
  final String? note;

  /// scheduled | cancelled | completed (closed by itself 2 hours after the class)
  final String status;

  /// Added by hand (not from the weekly schedule)
  final bool isExtra;

  /// Today or later: can be changed (the server decides)
  final bool editable;

  /// Closed by itself: nobody was marked
  final bool autoCancelled;

  bool get isCancelled => status == 'cancelled';
  bool get isCompleted => status == 'completed';

  @override
  List<Object?> get props =>
      [id, classId, className, categoryId, categoryName, date, startTime, endTime, hall, note, status, isExtra, editable, autoCancelled];
}

/// What the tutor sets when changing / adding a day
class ClassDayInput {
  const ClassDayInput({required this.date, required this.startTime, required this.endTime, this.hall, this.note});

  final DateTime date;
  final String startTime;
  final String endTime;
  final String? hall;
  final String? note;
}

final _ymd = DateFormat('yyyy-MM-dd');

/// The server's JSON <-> the models
abstract final class ClassDayModel {
  static ClassDay fromJson(Map<String, dynamic> j) => ClassDay(
        id: j['id'] as int,
        classId: j['class_id'] as int,
        className: (j['class_name'] ?? '').toString(),
        categoryId: j['category_id'] as int,
        categoryName: (j['category_name'] ?? '').toString(),
        date: DateTime.parse(j['date'] as String),
        startTime: (j['start_time'] ?? '').toString(),
        endTime: (j['end_time'] ?? '').toString(),
        hall: j['hall'] as String?,
        note: j['note'] as String?,
        status: (j['status'] ?? 'scheduled').toString(),
        isExtra: j['is_extra'] == true,
        autoCancelled: j['auto_cancelled'] == true,
        editable: j['editable'] == true,
      );

  static Map<String, dynamic> toBody(ClassDayInput i) => {
        'date': _ymd.format(i.date),
        'start_time': i.startTime,
        'end_time': i.endTime,
        'hall': (i.hall ?? '').trim().isEmpty ? null : i.hall!.trim(),
        if ((i.note ?? '').trim().isNotEmpty) 'note': i.note!.trim(),
      };
}
