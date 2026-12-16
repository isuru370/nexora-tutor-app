import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';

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
