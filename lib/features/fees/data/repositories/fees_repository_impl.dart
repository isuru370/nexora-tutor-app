import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_local_data_source.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_remote_data_source.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_local_data_source.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/fees/domain/repositories/fees_repository.dart';

/// Online: the server (GET /students/{id}/fees, POST /receipts/class-fees).
/// Offline: the phone's copy of every student's fees (GET /fees) and the
/// payments made here; they get an OFF number and are sent later.
class FeesRepositoryImpl implements FeesRepository {
  FeesRepositoryImpl({required this.remote, required this.local, required this.payments, this.tutorName, DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  final FeesRemoteDataSource remote;
  final FeesLocalDataSource local;

  /// For the OFF-A7K2-0001 numbers (shared with admissions)
  final PaymentLocalDataSource payments;
  final String? Function()? tutorName;
  final DateTime Function() _now;

  @override
  Future<StudentFees> forStudent(Student student) async {
    if (student.id != null) {
      try {
        final list = await remote.forStudent(student.id!);
        await local.saveCopy(student.id!, list);
        return StudentFees(classes: await _withPending(student, FeeClassModel.fromList(list)));
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    final copy = student.id == null ? null : await local.copyOf(student.id!);
    if (copy == null) {
      throw const Failure('No copy of this student\'s fees on the phone. Connect to the internet.', type: FailureType.network);
    }
    final classes = await _withOfflineMarks(student, await _withPending(student, FeeClassModel.fromList(copy)));
    return StudentFees(classes: classes, offline: true);
  }

  @override
  Future<Receipt> pay(Student student, List<FeePick> picks, String method, String? reference) async {
    final now = _now();
    final request = <String, dynamic>{
      'client_uuid': newUuid(),
      if (student.id != null) 'student_id': student.id else 'student_client_uuid': student.clientUuid,
      'payment_method': method,
      if (reference != null) 'reference_no': reference,
      'items': [for (final p in picks) p.toJson()],
    };

    if (student.id != null) {
      try {
        return ReceiptModel.fromJson(await remote.pay(request));
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    // Kept on the phone with an OFF number
    final offlineNo = await payments.nextOfflineNo();
    final receipt = Receipt(
      clientUuid: request['client_uuid'] as String,
      offlineReceiptNo: offlineNo,
      total: picks.fold(0.0, (t, p) => t + p.amount),
      paidAt: now,
      studentId: student.id,
      studentClientUuid: student.clientUuid,
      studentName: student.initialName,
      cardNumber: student.cardNumber,
      tutorName: tutorName?.call(),
      paymentMethod: method,
      referenceNo: reference,
      isSynced: false,
      items: [for (final p in picks) ReceiptLine(description: p.description, amount: p.amount)],
    );
    await local.addPending({
      'request': {...request, 'offline_receipt_no': offlineNo, 'paid_at': now.toUtc().toIso8601String()},
      'receipt': ReceiptModel.toJson(receipt),
      'picks': [for (final p in picks) {'key': p.key, 'tute': p.tute}],
    });
    return receipt;
  }

  @override
  Future<int> syncPending() async {
    var sent = 0;
    for (final entry in await local.pending()) {
      final request = Map<String, dynamic>.from(entry['request'] as Map);
      try {
        await remote.pay(request);
        await local.removePending(request['client_uuid'] as String);
        sent++;
      } on ApiException catch (e) {
        if (_isNetwork(e)) break;
        // 404: the student is still on the phone too; try again later
        if (e.statusCode == 404) continue;
        // 422 (e.g. not a month of the class any more): it cannot be saved
        await local.removePending(request['client_uuid'] as String);
      }
    }
    return sent;
  }

  @override
  Future<void> refreshOfflineCopy() async {
    try {
      await local.saveAll(await remote.all());
    } on ApiException catch (_) {
      // keep the old copy
    }
  }

  /// Receipts made on this phone and not sent yet
  Future<List<Receipt>> pendingReceipts() async => [
        for (final e in await local.pending())
          ReceiptModel.fromJson(Map<String, dynamic>.from(e['receipt'] as Map), isSynced: false),
      ];

  // ---------------------------------------------------------------------

  /// Months / days paid on this phone show as paid (with the OFF number)
  Future<List<FeeClass>> _withPending(Student student, List<FeeClass> classes) async {
    final paid = <String, (String, bool)>{};
    for (final e in await local.pending()) {
      final r = e['request'] as Map;
      final mine = (student.id != null && r['student_id'] == student.id) || (r['student_client_uuid'] != null && r['student_client_uuid'] == student.clientUuid);
      if (!mine) continue;
      for (final p in (e['picks'] as List? ?? const [])) {
        paid[(p as Map)['key'] as String] = (r['offline_receipt_no'] as String, p['tute'] == true);
      }
    }
    if (paid.isEmpty) return classes;

    return [
      for (final c in classes)
        c.copyWith(
          months: [
            for (final m in c.months)
              if (paid['${c.enrollmentId}:${m.month}'] case (final no, final tute)) m.paidOnPhone(no, tute: tute) else m,
          ],
          days: [
            for (final d in c.days)
              if (paid['${c.enrollmentId}:s${d.sessionId}'] case (final no, _)) d.paidOnPhone(no) else d,
          ],
        ),
    ];
  }

  /// Offline: attendance marked on this phone (not sent yet) adds to the month's count
  Future<List<FeeClass>> _withOfflineMarks(Student student, List<FeeClass> classes) async {
    final marks = [
      for (final m in await local.offlineAttendance())
        if ((student.id != null && m['student_id'] == student.id) ||
            (m['student_client_uuid'] != null && m['student_client_uuid'] == student.clientUuid))
          m,
    ];
    if (marks.isEmpty) return classes;
    int count(int categoryId, String month) => marks
        .where((m) => (m['class_category_id'] as num?)?.toInt() == categoryId && (m['date'] ?? '').toString().startsWith(month))
        .length;
    return [
      for (final c in classes) c.copyWith(months: [for (final m in c.months) m.withMoreAttendance(count(c.categoryId, m.month))]),
    ];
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
