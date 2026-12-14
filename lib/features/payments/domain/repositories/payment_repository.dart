import '../../../students/domain/entities/student.dart';
import '../entities/admission.dart';
import '../entities/receipt.dart';

abstract class PaymentRepository {
  /// All admission items (offline: the last copy)
  Future<List<Admission>> getAdmissions();

  /// Add (id null) or change one. Needs internet.
  Future<Admission> saveAdmission(Admission admission);

  /// Students who still owe admissions (needs internet)
  Future<List<UnpaidAdmissions>> unpaid({String search = ''});

  /// Active admissions for this student, with paid ones marked
  Future<List<Admission>> admissionsFor(Student student);

  /// Pay the ticked admissions. Offline: a receipt with an OFF number.
  Future<Receipt> payAdmissions(Student student, List<Admission> paid);

  /// Send receipts made offline. Returns how many were sent.
  Future<int> syncPending();
}
