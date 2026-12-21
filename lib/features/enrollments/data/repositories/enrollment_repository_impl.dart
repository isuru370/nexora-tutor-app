import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/repositories/enrollment_repository.dart';
import 'package:nexora_tutor/features/enrollments/data/datasources/enrollment_data_sources.dart';

/// Online first; without internet it waits on the phone.
class EnrollmentRepositoryImpl implements EnrollmentRepository {
  const EnrollmentRepositoryImpl({required this.remote, required this.local});

  final EnrollmentRemoteDataSource remote;
  final EnrollmentLocalDataSource local;

  @override
  Future<Enrollment> enroll(Enrollment enrollment) async {
    // A student added offline must reach the server first
    if (enrollment.studentId != null) {
      try {
        return await remote.enroll(enrollment);
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    final offline = Enrollment(
      clientUuid: enrollment.clientUuid,
      studentId: enrollment.studentId,
      studentClientUuid: enrollment.studentClientUuid,
      classId: enrollment.classId,
      className: enrollment.className,
      categoryId: enrollment.categoryId,
      categoryName: enrollment.categoryName,
      feeOptionId: enrollment.feeOptionId,
      feeOptionName: enrollment.feeOptionName,
      amount: enrollment.amount,
      freeCard: enrollment.freeCard,
      isSynced: false,
    );
    await local.addPending(offline);
    return offline;
  }

  @override
  Future<List<Enrollment>> forStudent(Student student) async {
    final pending = (await local.getPending())
        .where((e) => e.studentClientUuid == student.clientUuid || (student.id != null && e.studentId == student.id))
        .toList();

    if (student.id == null) return pending;

    try {
      return [...pending, ...await remote.forStudent(student.id!)];
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);
      return pending;
    }
  }

  @override
  Future<int> syncPending() async {
    var sent = 0;

    for (final e in await local.getPending()) {
      try {
        await remote.enroll(e);
        await local.removePending(e.clientUuid);
        sent++;
      } on ApiException catch (err) {
        if (_isNetwork(err)) break;
        // 404: the student is still on the phone too; try again later
        if (err.statusCode == 404) continue;
        // e.g. already in that category (added on another phone): nothing to send
        if (err.statusCode == 422) {
          await local.removePending(e.clientUuid);
          continue;
        }
        throw _failure(err);
      }
    }

    return sent;
  }

  @override
  Future<Enrollment> changeFee(Enrollment enrollment, {int? feeOptionId, required bool freeCard}) async {
    if (enrollment.id == null) {
      throw const Failure('This is not sent to the server yet. Connect to the internet first.', type: FailureType.network);
    }
    try {
      return await remote.changeFee(enrollment.id!, feeOptionId: feeOptionId, freeCard: freeCard);
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to change the fee.', type: FailureType.network);
      }
      throw _failure(e);
    }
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
