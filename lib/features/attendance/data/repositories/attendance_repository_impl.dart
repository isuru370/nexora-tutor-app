import 'package:intl/intl.dart';

import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_local_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_remote_data_source.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_local_data_source.dart';
import 'package:nexora_tutor/features/enrollments/data/datasources/enrollment_data_sources.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_rules.dart';

final _ymd = DateFormat('yyyy-MM-dd');

/// Online: the server decides (POST /attendance/scan, /attendance).
/// Offline: the phone uses its copies of students, classes and who is in
/// which class, and keeps the marks until there is internet.
class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl({
    required this.remote,
    required this.local,
    required this.students,
    required this.classes,
    required this.enrollments,
    required this.settings,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final AttendanceRemoteDataSource remote;
  final AttendanceLocalDataSource local;
  final StudentLocalDataSource students;
  final ClassLocalDataSource classes;
  final EnrollmentLocalDataSource enrollments;

  /// The tutor's attendance time rules
  final TutorSettings Function() settings;
  final DateTime Function() _now;

  @override
  Future<ScanResult> scan(String card) async {
    try {
      return ScanResultModel.fromJson(await remote.scan(card));
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw ScanIssueModel.fromError(e.data, e.message, card) ?? _failure(e);
      return _scanOffline(card);
    }
  }

  @override
  Future<MarkResult> mark(Student student, ScanClass klass) async {
    final now = _now();
    final mark = <String, dynamic>{
      'client_uuid': newUuid(),
      if (student.id != null) 'student_id': student.id else 'student_client_uuid': student.clientUuid,
      if (klass.sessionId != null) 'class_session_id': klass.sessionId,
      'class_category_id': klass.categoryId,
      'date': _ymd.format(klass.date),
      'method': 'qr',
      'marked_at': now.toIso8601String() + _offset(now),
    };

    if (student.id != null && klass.sessionId != null) {
      try {
        final data = await remote.mark(mark);
        return MarkResult(
          alreadyMarked: data['already_marked'] == true,
          monthCount: (data['month_count'] as num?)?.toInt(),
        );
      } on ApiException catch (e) {
        if (!_isNetwork(e)) throw _failure(e);
      }
    }

    // Kept on the phone (the server finds the class day by category + date)
    final entry = <String, dynamic>{...mark, 'student_client_uuid': student.clientUuid, 'offline': true}
      ..removeWhere((k, v) => v == null);
    await local.addPending(entry);
    return const MarkResult(alreadyMarked: false, isSynced: false);
  }

  @override
  Future<int> syncPending() async {
    var sent = 0;
    for (final m in await local.pending()) {
      try {
        await remote.mark({...m, 'offline': true}..removeWhere((k, v) => v == null));
        await local.removePending(m['client_uuid'] as String);
        sent++;
      } on ApiException catch (e) {
        if (_isNetwork(e)) break;
        // 404: the student is not on the server yet: try later
        if (e.statusCode == 404) continue;
        // 422 (e.g. not open at that time, day cancelled): nothing more to do
        await local.removePending(m['client_uuid'] as String);
      }
    }
    return sent;
  }

  @override
  Future<void> refreshOfflineCopy() async {
    try {
      await local.saveEnrollmentCopy(await remote.enrollments());
    } on ApiException catch (_) {
      // keep the old copy
    }
  }

  // ---------------------------------------------------------------------

  Future<ScanResult> _scanOffline(String card) async {
    final all = [...await students.getPending(), ...await students.getCached()];
    final student = all.where((s) => s.cardNumber == card).firstOrNull;
    if (student == null) {
      throw ScanIssue(ScanReason.notFound, 'No student has this card on this phone.', card: card);
    }

    final copy = await local.enrollmentCopy();
    final mine = copy.where((e) =>
        (student.id != null && e['student_id'] == student.id) || (e['student_client_uuid'] != null && e['student_client_uuid'] == student.clientUuid));
    final categoryIds = <int>{for (final e in mine) (e['category_id'] as num).toInt()};
    final freeCards = <int, bool>{for (final e in mine) (e['category_id'] as num).toInt(): e['free_card'] == true};

    // Added to a class on this phone (not sent yet)
    for (final e in await enrollments.getPending()) {
      if (e.studentClientUuid == student.clientUuid || (student.id != null && e.studentId == student.id)) {
        categoryIds.add(e.categoryId);
        freeCards[e.categoryId] = e.freeCard;
      }
    }

    if (categoryIds.isEmpty) {
      throw ScanIssue(ScanReason.notEnrolled, '${student.initialName} is not in any class yet.', card: card, student: student);
    }

    final now = _now();
    final today = _ymd.format(now);
    final marked = {
      for (final m in await local.pending())
        if ((m['student_client_uuid'] == student.clientUuid || (student.id != null && m['student_id'] == student.id)) && m['date'] == today)
          (m['class_category_id'] as num).toInt(),
    };

    final list = offlineClasses(
      classes: await classes.getCached(),
      categoryIds: categoryIds,
      freeCards: freeCards,
      settings: settings(),
      now: now,
    ).map((c) => marked.contains(c.categoryId) ? c.copyWith(alreadyMarked: true) : c).toList();

    if (list.isEmpty) {
      throw ScanIssue(ScanReason.noClass, '${student.initialName} has no class today.', card: card, student: student);
    }
    return ScanResult(student: student, classes: list, offline: true);
  }

  /// "+05:30" so the server knows the phone's local time
  static String _offset(DateTime t) {
    final o = t.timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    final m = (o.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return '$sign$h:$m';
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
