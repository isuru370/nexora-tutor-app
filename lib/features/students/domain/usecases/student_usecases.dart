import '../../../../core/error/failure.dart';
import '../../../../core/utils/card_number.dart';
import '../../../../core/utils/phone.dart';
import '../entities/student.dart';
import '../repositories/student_repository.dart';

class GetStudents {
  const GetStudents(this._repository);

  final StudentRepository _repository;

  Future<StudentList> call() => _repository.getStudents();
}

class SyncPendingStudents {
  const SyncPendingStudents(this._repository);

  final StudentRepository _repository;

  Future<int> call() => _repository.syncPending();
}

/// Checks the quick form on the phone (same rules as the server), then saves.
class AddStudent {
  const AddStudent(this._repository);

  final StudentRepository _repository;

  Future<Student> call(Student draft, {List<Student> existing = const []}) async {
    final card = CardNumber.normalize(draft.cardNumber);
    final mobile = Phone.normalize(draft.guardianMobile);

    if (card == null) throw const Failure('Scan or type the ID card number.', type: FailureType.validation);
    if (draft.initialName.trim().isEmpty) {
      throw const Failure('Enter the name with initials.', type: FailureType.validation);
    }
    if (mobile == null) {
      throw const Failure('Enter a valid parent mobile number, like 0771234567.', type: FailureType.validation);
    }
    // Checked here too, so an offline save does not fail later
    if (existing.any((s) => s.cardNumber == card)) {
      throw const Failure('This card number is already given to another student.', type: FailureType.validation);
    }

    return _repository.addStudent(Student(
      clientUuid: draft.clientUuid,
      cardNumber: card,
      initialName: draft.initialName.trim(),
      gender: draft.gender,
      grade: (draft.grade ?? '').trim().isEmpty ? null : draft.grade!.trim(),
      guardianMobile: mobile,
      localPhoto: draft.localPhoto,
    ));
  }
}
