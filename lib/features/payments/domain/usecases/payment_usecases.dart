import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/payments/domain/repositories/payment_repository.dart';

class GetAdmissions {
  const GetAdmissions(this._repository);

  final PaymentRepository _repository;

  Future<List<Admission>> call() => _repository.getAdmissions();
}

/// Checks the name and amount on the phone first
class SaveAdmission {
  const SaveAdmission(this._repository);

  final PaymentRepository _repository;

  Future<Admission> call(Admission admission) {
    final name = admission.name.trim();
    if (name.isEmpty) throw const Failure('Enter the admission name.', type: FailureType.validation);
    if (admission.amount < 0) throw const Failure('Enter the amount.', type: FailureType.validation);

    return _repository.saveAdmission(admission.copyWith(name: name));
  }
}

class GetUnpaidAdmissions {
  const GetUnpaidAdmissions(this._repository);

  final PaymentRepository _repository;

  Future<List<UnpaidAdmissions>> call({String search = ''}) => _repository.unpaid(search: search);
}

class GetStudentAdmissions {
  const GetStudentAdmissions(this._repository);

  final PaymentRepository _repository;

  Future<List<Admission>> call(Student student) => _repository.admissionsFor(student);
}

/// Nothing ticked: no receipt (returns null)
class PayAdmissions {
  const PayAdmissions(this._repository);

  final PaymentRepository _repository;

  Future<Receipt?> call(Student student, List<Admission> ticked) async {
    if (ticked.isEmpty) return null;
    return _repository.payAdmissions(student, ticked);
  }
}

class SyncPendingReceipts {
  const SyncPendingReceipts(this._repository);

  final PaymentRepository _repository;

  Future<int> call() => _repository.syncPending();
}
