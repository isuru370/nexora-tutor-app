import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_local_data_source.dart';

/// Class fees on the phone: a copy of every student's fees, and payments
/// made here that are not sent yet
class FeesLocalDataSource {
  const FeesLocalDataSource(this._cache);

  static const _copyKey = 'fees_copy';
  static const _pendingKey = 'fees_pending';

  final LocalCache _cache;

  /// The copy of one student's classes, or null
  Future<List?> copyOf(int studentId) async {
    for (final row in await _cache.readList(_copyKey)) {
      if (row['student_id'] == studentId) return row['classes'] as List?;
    }
    return null;
  }

  Future<void> saveCopy(int studentId, List classes) async {
    final rows = (await _cache.readList(_copyKey)).where((r) => r['student_id'] != studentId).toList();
    await _cache.writeList(_copyKey, [...rows, {'student_id': studentId, 'classes': classes}]);
  }

  /// Every student's fees from GET /fees
  Future<void> saveAll(Map all) => _cache.writeList(_copyKey, [
        for (final e in all.entries) {'student_id': int.tryParse(e.key.toString()), 'classes': e.value},
      ]);

  /// Payments made on this phone: {request, receipt, picks}
  Future<List<Map<String, dynamic>>> pending() => _cache.readList(_pendingKey);

  Future<void> addPending(Map<String, dynamic> entry) async => _cache.writeList(_pendingKey, [...await pending(), entry]);

  Future<void> removePending(String uuid) async => _cache.writeList(
        _pendingKey,
        (await pending()).where((e) => (e['request'] as Map)['client_uuid'] != uuid).toList(),
      );

  /// Attendance marked on this phone and not sent yet
  Future<List<Map<String, dynamic>>> offlineAttendance() => _cache.readList(AttendanceLocalDataSource.pendingKey);
}
