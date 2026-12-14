import 'package:equatable/equatable.dart';

import '../../../core/error/failure.dart';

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

abstract class ScheduleRepository {
  Future<List<ClassDay>> days(DateTime from, DateTime to);
  Future<ClassDay> change(ClassDay day, ClassDayInput input);
  Future<ClassDay> cancel(ClassDay day, String? reason);
  Future<ClassDay> restore(ClassDay day);
  Future<ClassDay> addExtra(int categoryId, ClassDayInput input);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Days before today cannot be changed. End must be after start.
void checkDayInput(ClassDayInput input, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  if (dateOnly(input.date).isBefore(today)) {
    throw const Failure('Choose today or a later day.', type: FailureType.validation);
  }
  if (input.endTime.compareTo(input.startTime) <= 0) {
    throw const Failure('The class must end after it starts.', type: FailureType.validation);
  }
}

class GetClassDays {
  const GetClassDays(this._repository);

  final ScheduleRepository _repository;

  Future<List<ClassDay>> call(DateTime from, DateTime to) => _repository.days(dateOnly(from), dateOnly(to));
}

class ChangeClassDay {
  const ChangeClassDay(this._repository);

  final ScheduleRepository _repository;

  Future<ClassDay> call(ClassDay day, ClassDayInput input) {
    if (!day.editable) throw const Failure('Past class days cannot be changed.', type: FailureType.validation);
    checkDayInput(input);
    return _repository.change(day, input);
  }
}

class CancelClassDay {
  const CancelClassDay(this._repository);

  final ScheduleRepository _repository;

  Future<ClassDay> call(ClassDay day, String? reason) {
    if (!day.editable) throw const Failure('Past class days cannot be changed.', type: FailureType.validation);
    return _repository.cancel(day, (reason ?? '').trim().isEmpty ? null : reason!.trim());
  }
}

class RestoreClassDay {
  const RestoreClassDay(this._repository);

  final ScheduleRepository _repository;

  Future<ClassDay> call(ClassDay day) {
    if (!day.editable) throw const Failure('Past class days cannot be changed.', type: FailureType.validation);
    return _repository.restore(day);
  }
}

class AddClassDay {
  const AddClassDay(this._repository);

  final ScheduleRepository _repository;

  Future<ClassDay> call(int? categoryId, ClassDayInput input) {
    if (categoryId == null) throw const Failure('Choose the class and category.', type: FailureType.validation);
    checkDayInput(input);
    return _repository.addExtra(categoryId, input);
  }
}
