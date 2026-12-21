import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/data/models/student_edit.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

class StudentList {
  const StudentList({required this.students, required this.isOffline});

  /// Waiting-for-internet students first, then by name
  final List<Student> students;

  /// Shown from the copy on the phone (no internet)
  final bool isOffline;
}

/// Every method throws a Failure (core/error/failure.dart) on error.
abstract class StudentRepository {
  /// From the server when online, else from the phone.
  Future<StudentList> getStudents();

  /// Saves on the server, or on the phone when offline (isSynced = false).
  /// The photo (draft.localPhoto) goes with it.
  Future<Student> addStudent(Student draft);

  /// Sends students saved offline. Returns how many were sent.
  Future<int> syncPending();

  /// Lost card: give the student a new card (needs internet).
  /// The old card never works again.
  Future<Student> replaceCard(Student student, String newCardNumber);

  /// Make active / inactive (needs internet). Never deleted.
  Future<Student> setActive(Student student, bool active);

  /// The month's attendance per class and payments (needs internet)
  Future<StudentHistory> history(Student student, String month);

  /// Edit the details on the server (needs internet)
  Future<Student> updateStudent(Student student, StudentEdit edit);
}
