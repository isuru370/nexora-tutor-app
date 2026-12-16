import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/payments/domain/repositories/payment_repository.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_local_data_source.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_remote_data_source.dart';

/// Online first; without internet the admissions come from the phone and
/// a receipt gets an OFF number until the server gives it an RCE number.
class PaymentRepositoryImpl implements PaymentRepository {
  const PaymentRepositoryImpl({required this.remote, required this.local, this.tutorName});

  final PaymentRemoteDataSource remote;
  final PaymentLocalDataSource local;

  /// For receipts made offline
  final String? Function()? tutorName;

  @override
  Future<List<Admission>> getAdmissions() async {
    try {
      final list = await remote.admissions();
      await local.saveAdmissions(list);
      return list;
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);
      return local.getAdmissions();
    }
  }

  @override
  Future<Admission> saveAdmission(Admission admission) async {
    try {
      final saved = await remote.saveAdmission(admission);
      final list = await local.getAdmissions();
      await local.saveAdmissions([
        for (final a in list)
          if (a.id != saved.id) a,
        saved,
      ]);
      return saved;
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to change admissions.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  @override
  Future<List<UnpaidAdmissions>> unpaid({String search = ''}) async {
    try {
      return await remote.unpaid(search: search);
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to see unpaid admissions.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  @override
  Future<List<Admission>> admissionsFor(Student student) async {
    if (student.id != null) {
      try {
        return await remote.studentAdmissions(student.id!);
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    // Offline (or a student not sent yet): the active ones on the phone,
    // minus what this phone already took offline for the student
    final pending = await local.getPending();
    final paidHere = {
      for (final r in pending)
        if (r.studentClientUuid == student.clientUuid || (student.id != null && r.studentId == student.id))
          for (final i in r.items) i.admissionId,
    };

    return [
      for (final a in await local.getAdmissions())
        if (a.isActive && a.type == AdmissionType.newStudent && !paidHere.contains(a.id)) a,
    ];
  }

  @override
  Future<Receipt> payAdmissions(Student student, List<Admission> paid) async {
    final draft = Receipt(
      clientUuid: newUuid(),
      total: paid.fold(0, (t, a) => t + a.amount),
      paidAt: DateTime.now(),
      studentId: student.id,
      studentClientUuid: student.clientUuid,
      studentName: student.initialName,
      cardNumber: student.cardNumber,
      tutorName: tutorName?.call(),
      items: [
        for (final a in paid) ReceiptLine(description: a.name, amount: a.amount, admissionId: a.id),
      ],
    );

    // A student added offline must reach the server first
    if (student.id != null) {
      try {
        return await remote.payAdmissions(draft);
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    final offline = Receipt(
      clientUuid: draft.clientUuid,
      offlineReceiptNo: await local.nextOfflineNo(),
      total: draft.total,
      paidAt: draft.paidAt,
      studentId: draft.studentId,
      studentClientUuid: draft.studentClientUuid,
      studentName: draft.studentName,
      cardNumber: draft.cardNumber,
      tutorName: draft.tutorName,
      items: draft.items,
      isSynced: false,
    );
    await local.addPending(offline);
    return offline;
  }

  @override
  Future<int> syncPending() async {
    var sent = 0;

    for (final receipt in await local.getPending()) {
      try {
        await remote.payAdmissions(receipt);
        await local.removePending(receipt.clientUuid);
        sent++;
      } on ApiException catch (e) {
        if (_isNetwork(e)) break;
        // 404: the student is still on the phone too; try again later
        if (e.statusCode == 404) continue;
        throw _failure(e);
      }
    }

    return sent;
  }

  static bool _isNetwork(ApiException e) =>
      e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504;

  static Failure _failure(ApiException e) {
    final type = switch (e.statusCode) {
      401 => FailureType.unauthorized,
      403 => FailureType.forbidden,
      422 => FailureType.validation,
      429 => FailureType.tooManyRequests,
      _ => FailureType.server,
    };
    return Failure(e.message, type: type);
  }
}
