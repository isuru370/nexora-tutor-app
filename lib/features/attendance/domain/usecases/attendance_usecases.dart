import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

class ScanCard {
  const ScanCard(this._repository);

  final AttendanceRepository _repository;

  Future<ScanResult> call(String typedOrScanned) {
    final card = CardNumber.normalize(typedOrScanned);
    if (card == null) throw const Failure('Scan or type the card.', type: FailureType.validation);
    return _repository.scan(card);
  }
}

class MarkAttendance {
  const MarkAttendance(this._repository);

  final AttendanceRepository _repository;

  Future<MarkResult> call(Student student, ScanClass klass) {
    if (klass.alreadyMarked) return Future.value(const MarkResult(alreadyMarked: true));
    if (!klass.open) {
      throw const Failure('Attendance is not open for this class now.', type: FailureType.validation);
    }
    return _repository.mark(student, klass);
  }
}

class SyncPendingAttendance {
  const SyncPendingAttendance(this._repository);

  final AttendanceRepository _repository;

  Future<int> call() async {
    await _repository.refreshOfflineCopy();
    return _repository.syncPending();
  }
}
