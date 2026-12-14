import '../../../students/domain/entities/student.dart';
import '../entities/enrollment.dart';

abstract class EnrollmentRepository {
  /// Save it (offline: on the phone, sent later)
  Future<Enrollment> enroll(Enrollment enrollment);

  /// The student's categories (server + waiting on the phone)
  Future<List<Enrollment>> forStudent(Student student);

  /// Send the offline ones. Returns how many were sent.
  Future<int> syncPending();
}
