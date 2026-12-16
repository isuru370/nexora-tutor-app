import 'package:nexora_tutor/core/storage/local_cache.dart';

/// Attendance on the phone: marks not sent yet, and the copy of who is in
/// which class (for offline scans)
class AttendanceLocalDataSource {
  const AttendanceLocalDataSource(this._cache);

  /// Also read by the class fees (attendance marked on this phone)
  static const pendingKey = 'attendance_pending';
  static const _copyKey = 'attendance_enrollments';

  final LocalCache _cache;

  Future<List<Map<String, dynamic>>> pending() => _cache.readList(pendingKey);

  Future<void> addPending(Map<String, dynamic> mark) async => _cache.writeList(pendingKey, [...await pending(), mark]);

  Future<void> removePending(String uuid) async =>
      _cache.writeList(pendingKey, (await pending()).where((m) => m['client_uuid'] != uuid).toList());

  Future<List<Map<String, dynamic>>> enrollmentCopy() => _cache.readList(_copyKey);

  Future<void> saveEnrollmentCopy(List<Map<String, dynamic>> list) => _cache.writeList(_copyKey, list);
}
