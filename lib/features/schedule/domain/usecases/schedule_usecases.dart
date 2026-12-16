import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_rules.dart';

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
