import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/repositories/class_repository.dart';

class GetClasses {
  const GetClasses(this._repository);

  final ClassRepository _repository;

  Future<ClassList> call() => _repository.getClasses();
}

class SyncPendingClasses {
  const SyncPendingClasses(this._repository);

  final ClassRepository _repository;

  Future<int> call() => _repository.syncPending();
}

/// Checks the whole class on the phone (same rules as the server), then saves.
/// Same checks as a new class, then saved on the server
class UpdateClass {
  const UpdateClass(this._repository);

  final ClassRepository _repository;

  Future<TutorClass> call(TutorClass edited) async {
    if (edited.id == null) {
      throw const Failure('This class is not on the server yet. Connect to the internet first.', type: FailureType.validation);
    }
    final problem = CreateClass.validate(edited);
    if (problem != null) {
      throw Failure(problem, type: FailureType.validation);
    }
    return _repository.updateClass(edited);
  }
}

class CreateClass {
  const CreateClass(this._repository);

  static const maxMonths = 24;

  final ClassRepository _repository;

  Future<TutorClass> call(TutorClass draft) async {
    final problem = validate(draft);
    if (problem != null) {
      throw Failure(problem, type: FailureType.validation);
    }
    return _repository.createClass(draft);
  }

  /// null when everything is fine, else the first problem to show
  static String? validate(TutorClass draft) {
    if (draft.name.trim().isEmpty) return 'Enter the class name.';
    if (draft.categories.isEmpty) return 'Add at least one category.';
    if (draft.tutorPercent < 1 || draft.tutorPercent > 100) {
      return 'Your share must be between 1% and 100%.';
    }

    for (final c in draft.categories) {
      final label = c.name.trim().isEmpty ? 'A category' : c.name.trim();

      if (c.name.trim().isEmpty) return 'Enter a name for every category.';
      if (c.schedules.isEmpty) return '$label: add at least one day.';

      for (var i = 0; i < c.schedules.length; i++) {
        final s = c.schedules[i];
        if (s.endTime.compareTo(s.startTime) <= 0) {
          return '$label, ${s.dayName}: the end time must be after the start time.';
        }
        // Same day twice is fine (morning + evening), but not at the same time
        for (final other in c.schedules.take(i)) {
          final overlaps = other.dayOfWeek == s.dayOfWeek &&
              s.startTime.compareTo(other.endTime) < 0 &&
              other.startTime.compareTo(s.endTime) < 0;
          if (overlaps) return '$label: two times on ${s.dayName} overlap.';
        }
      }

      final months = (c.endMonth.year - c.startMonth.year) * 12 + c.endMonth.month - c.startMonth.month;
      if (months < 0) return '$label: the end month must be the same as or after the start month.';
      if (months >= maxMonths) return '$label: a class can run for up to $maxMonths months.';

      if (c.feeOptions.isEmpty) return '$label: add at least one fee option.';
      for (final o in c.feeOptions) {
        if (o.name.trim().isEmpty) return '$label: enter a name for every fee option.';
        if (o.amount < 0) return '$label: a fee cannot be less than 0.';
      }
    }
    return null;
  }
}

class GetCategoryTypes {
  const GetCategoryTypes(this._repository);

  final ClassRepository _repository;

  Future<List<CategoryType>> call() => _repository.getCategoryTypes();
}

class AddCategoryType {
  const AddCategoryType(this._repository);

  final ClassRepository _repository;

  Future<CategoryType> call(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) throw const Failure('Enter a category name.', type: FailureType.validation);
    if (clean.length > 100) throw const Failure('The name is too long.', type: FailureType.validation);
    return _repository.addCategoryType(clean);
  }
}

class RemoveCategoryType {
  const RemoveCategoryType(this._repository);

  final ClassRepository _repository;

  Future<void> call(CategoryType type) => _repository.removeCategoryType(type);
}
