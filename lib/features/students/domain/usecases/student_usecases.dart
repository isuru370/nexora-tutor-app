import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/data/models/student_edit.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/repositories/student_repository.dart';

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

class ReplaceCard {
  const ReplaceCard(this._repository);

  final StudentRepository _repository;

  Future<Student> call(Student student, String newCardNumber) async {
    final card = CardNumber.normalize(newCardNumber);

    if (card == null) throw const Failure('Scan the new card.', type: FailureType.validation);
    if (card == student.cardNumber) {
      throw const Failure('This is the card the student already has.', type: FailureType.validation);
    }
    if (student.id == null) {
      throw const Failure('This student is still waiting for internet. Try again when it is sent.',
          type: FailureType.validation);
    }

    return _repository.replaceCard(student, card);
  }
}

/// Make a student active / inactive (never deleted)
/// Checks the edit on the phone, then saves it on the server
class UpdateStudent {
  const UpdateStudent(this._repository);

  final StudentRepository _repository;

  Future<Student> call(Student student, StudentEdit edit) async {
    if (edit.initialName.trim().isEmpty) {
      throw const Failure('Enter the name with initials.', type: FailureType.validation);
    }
    final mobile = Phone.normalize(edit.guardianMobile);
    if (mobile == null) {
      throw const Failure('Enter a valid parent mobile number, like 0771234567.', type: FailureType.validation);
    }
    final whatsapp = (edit.whatsappMobile ?? '').trim();
    final wa = whatsapp.isEmpty ? null : Phone.normalize(whatsapp);
    if (whatsapp.isNotEmpty && wa == null) {
      throw const Failure('Enter a valid WhatsApp number, or leave it empty.', type: FailureType.validation);
    }
    return _repository.updateStudent(
      student,
      StudentEdit(
        initialName: edit.initialName,
        gender: edit.gender,
        guardianMobile: mobile,
        fullName: edit.fullName,
        grade: edit.grade,
        school: edit.school,
        whatsappMobile: wa,
        birthday: edit.birthday,
        address: edit.address,
        photo: edit.photo,
        removePhoto: edit.removePhoto,
      ),
    );
  }
}

/// The month's attendance and payments for the student page
class GetStudentHistory {
  const GetStudentHistory(this._repository);

  final StudentRepository _repository;

  /// [month] any day in the month
  Future<StudentHistory> call(Student student, DateTime month) async =>
      _repository.history(student, '${month.year}-${month.month.toString().padLeft(2, '0')}');
}

class SetStudentActive {
  const SetStudentActive(this._repository);

  final StudentRepository _repository;

  Future<Student> call(Student student, bool active) => _repository.setActive(student, active);
}
