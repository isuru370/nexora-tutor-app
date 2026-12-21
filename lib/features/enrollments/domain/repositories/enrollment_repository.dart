import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';

abstract class EnrollmentRepository {
  /// Save it (offline: on the phone, sent later)
  Future<Enrollment> enroll(Enrollment enrollment);

  /// The student's categories (server + waiting on the phone)
  Future<List<Enrollment>> forStudent(Student student);

  /// Send the offline ones. Returns how many were sent.
  Future<int> syncPending();

  /// Change the fee from today (needs internet)
  Future<Enrollment> changeFee(Enrollment enrollment, {int? feeOptionId, required bool freeCard});
}
