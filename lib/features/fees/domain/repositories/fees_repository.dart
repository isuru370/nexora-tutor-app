import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

abstract class FeesRepository {
  Future<StudentFees> forStudent(Student student);
  Future<Receipt> pay(Student student, List<FeePick> picks, String method, String? reference);
  Future<int> syncPending();
  Future<void> refreshOfflineCopy();
}
