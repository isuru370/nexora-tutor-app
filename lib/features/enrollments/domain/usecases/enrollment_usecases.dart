import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/repositories/enrollment_repository.dart';

/// Add a student to one category of a class.
/// Free card: no fee option. Otherwise a fee option of that category.
class EnrollStudent {
  const EnrollStudent(this._repository);

  final EnrollmentRepository _repository;

  Future<Enrollment> call({
    required Student student,
    required TutorClass? tutorClass,
    required ClassCategory? category,
    required FeeOption? feeOption,
    required bool freeCard,
    List<Enrollment> already = const [],
  }) {
    if (tutorClass == null || tutorClass.id == null) {
      throw const Failure('Choose the class.', type: FailureType.validation);
    }
    if (category == null || category.id == null) {
      throw const Failure('Choose the category.', type: FailureType.validation);
    }
    if (!freeCard && (feeOption == null || feeOption.id == null)) {
      throw const Failure('Choose the fee option (or turn on Free card).', type: FailureType.validation);
    }
    if (already.any((e) => e.categoryId == category.id)) {
      throw Failure('${student.initialName} is already in ${category.name} of this class.', type: FailureType.validation);
    }

    return _repository.enroll(Enrollment(
      clientUuid: newUuid(),
      studentId: student.id,
      studentClientUuid: student.clientUuid,
      classId: tutorClass.id!,
      className: tutorClass.name,
      categoryId: category.id!,
      categoryName: category.name,
      feeOptionId: freeCard ? null : feeOption!.id,
      feeOptionName: freeCard ? null : feeOption!.name,
      amount: freeCard ? 0 : feeOption!.amount,
      freeCard: freeCard,
    ));
  }
}

class GetStudentEnrollments {
  const GetStudentEnrollments(this._repository);

  final EnrollmentRepository _repository;

  Future<List<Enrollment>> call(Student student) => _repository.forStudent(student);
}

class SyncPendingEnrollments {
  const SyncPendingEnrollments(this._repository);

  final EnrollmentRepository _repository;

  Future<int> call() => _repository.syncPending();
}
