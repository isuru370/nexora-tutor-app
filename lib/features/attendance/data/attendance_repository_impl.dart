import 'package:intl/intl.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_cache.dart';
import '../../../core/utils/uuid.dart';
import '../../auth/domain/entities/session.dart';
import '../../classes/data/datasources/class_local_data_source.dart';
import '../../enrollments/data/datasources/enrollment_data_sources.dart';
import '../../students/data/datasources/student_local_data_source.dart';
import '../../students/data/models/student_model.dart';
import '../../students/domain/entities/student.dart';
import '../domain/attendance.dart';

final _ymd = DateFormat('yyyy-MM-dd');

/// Online: the server decides (POST /attendance/scan, /attendance).
/// Offline: the phone uses its copies of students, classes and who is in
/// which class, and keeps the marks until there is internet.
class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl({
    required this.api,
    required this.cache,
    required this.students,
    required this.classes,
    required this.enrollments,
    required this.settings,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  static const _copyKey = 'attendance_enrollments';
  static const _pendingKey = 'attendance_pending';

  final ApiClient api;
  final LocalCache cache;
  final StudentLocalDataSource students;
  final ClassLocalDataSource classes;
  final EnrollmentLocalDataSource enrollments;

  /// The tutor's attendance time rules
  final TutorSettings Function() settings;
  final DateTime Function() _now;

  @override
  Future<ScanResult> scan(String card) async {
    try {
      final json = await api.post('/attendance/scan', {'card': card});
      return ScanResult(
        student: StudentModel.fromJson(json['student'] as Map<String, dynamic>),
        classes: [
          for (final c in (json['classes'] as List? ?? const []))
            if (c is Map<String, dynamic>) _scanClass(c),
        ],
        reactivated: json['reactivated'] == true,
      );
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _issue(e, card) ?? _failure(e);
      return _scanOffline(card);
    }
  }

  /// 422 with a reason -> the page shows register / add to class / no class today
  static ScanIssue? _issue(ApiException e, String card) {
    final reason = switch (e.data['reason']) {
      'not_found' => ScanReason.notFound,
      'inactive' => ScanReason.inactive,
      'not_enrolled' => ScanReason.notEnrolled,
      'no_class' => ScanReason.noClass,
      'cancelled' => ScanReason.cancelled,
      _ => null,
    };
    if (reason == null) return null;
    final s = e.data['student'];
    final n = e.data['next_class'];
    return ScanIssue(
      reason,
      e.message,
      card: card,
      student: s is Map<String, dynamic> ? StudentModel.fromJson(s) : null,
      next: n is Map<String, dynamic>
          ? NextClass(
              className: (n['class_name'] ?? '').toString(),
              categoryName: (n['category_name'] ?? '').toString(),
              date: DateTime.parse(n['date'] as String),
              startTime: (n['start_time'] ?? '').toString(),
            )
          : null,
    );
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
        final json = await api.post('/attendance', mark);
        final data = json['data'] as Map<String, dynamic>;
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
    await cache.writeList(_pendingKey, [...await _pending(), entry]);
    return const MarkResult(alreadyMarked: false, isSynced: false);
  }

  @override
  Future<int> syncPending() async {
    var sent = 0;
    for (final m in await _pending()) {
      try {
        await api.post('/attendance', {...m, 'offline': true}..removeWhere((k, v) => v == null));
        await _remove(m['client_uuid'] as String);
        sent++;
      } on ApiException catch (e) {
        if (_isNetwork(e)) break;
        // 404: the student is not on the server yet: try later
        if (e.statusCode == 404) continue;
        // 422 (e.g. not open at that time, day cancelled): nothing more to do
        await _remove(m['client_uuid'] as String);
      }
    }
    return sent;
  }

  @override
  Future<void> refreshOfflineCopy() async {
    try {
      final json = await api.get('/enrollments');
      await cache.writeList(_copyKey, [
        for (final e in (json['data'] as List? ?? const []))
          if (e is Map<String, dynamic>) e,
      ]);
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

    final copy = await cache.readList(_copyKey);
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
      for (final m in await _pending())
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

  static ScanClass _scanClass(Map<String, dynamic> j) {
    final s = j['session'] as Map<String, dynamic>;
    final e = (j['enrollment'] as Map<String, dynamic>?) ?? const {};
    final fee = (j['fee'] as Map<String, dynamic>?) ?? const {};
    final hasFee = fee.isNotEmpty && fee['free'] != true;
    return ScanClass(
      sessionId: (s['id'] as num).toInt(),
      classId: (s['class_id'] as num).toInt(),
      className: (s['class_name'] ?? '').toString(),
      categoryId: (s['category_id'] as num).toInt(),
      categoryName: (s['category_name'] ?? '').toString(),
      date: DateTime.parse(s['date'] as String),
      startTime: (s['start_time'] ?? '').toString(),
      endTime: (s['end_time'] ?? '').toString(),
      hall: s['hall'] as String?,
      open: j['open'] == true,
      alreadyMarked: j['already_marked'] == true,
      freeCard: e['free_card'] == true,
      feeOptionName: e['fee_option_name'] as String?,
      monthCount: (j['month_count'] as num?)?.toInt(),
      feePaid: hasFee ? fee['paid'] == true : null,
      feeLabel: hasFee ? fee['label'] as String? : null,
      feeAmount: hasFee ? (fee['amount'] as num?)?.toDouble() : null,
      feeMonth: hasFee ? fee['month'] as String? : null,
      lastPaid: hasFee ? fee['last_paid'] as String? : null,
      monthDays: (j['month_days'] as num?)?.toInt(),
    );
  }

  Future<List<Map<String, dynamic>>> _pending() => cache.readList(_pendingKey);

  Future<void> _remove(String uuid) async =>
      cache.writeList(_pendingKey, (await _pending()).where((m) => m['client_uuid'] != uuid).toList());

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
