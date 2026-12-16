import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/fees/domain/repositories/fees_repository.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

class GetStudentFees {
  const GetStudentFees(this._repository);

  final FeesRepository _repository;

  Future<StudentFees> call(Student student) => _repository.forStudent(student);
}

class PayClassFees {
  const PayClassFees(this._repository);

  final FeesRepository _repository;

  Future<Receipt> call(Student student, List<FeePick> picks, {String method = 'cash', String? reference}) {
    if (picks.isEmpty) throw const Failure('Tick at least one month or day.', type: FailureType.validation);
    if (!paymentMethods.containsKey(method)) throw const Failure('Choose how it was paid.', type: FailureType.validation);
    return _repository.pay(student, picks, method, method == 'cash' || (reference ?? '').trim().isEmpty ? null : reference!.trim());
  }
}

class SyncPendingFees {
  const SyncPendingFees(this._repository);

  final FeesRepository _repository;

  /// Sends payments made offline, then takes a new copy for offline use
  Future<int> call() async {
    final sent = await _repository.syncPending();
    await _repository.refreshOfflineCopy();
    return sent;
  }
}
