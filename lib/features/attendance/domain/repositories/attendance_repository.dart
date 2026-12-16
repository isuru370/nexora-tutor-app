import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

abstract class AttendanceRepository {
  Future<ScanResult> scan(String card);
  Future<MarkResult> mark(Student student, ScanClass klass);
  Future<int> syncPending();

  /// Keep a copy of who is in which class (offline scans)
  Future<void> refreshOfflineCopy();
}
