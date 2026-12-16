import 'package:nexora_tutor/core/network/api_client.dart';

/// Attendance on the server (throws [ApiException])
class AttendanceRemoteDataSource {
  const AttendanceRemoteDataSource(this._api);

  final ApiClient _api;

  /// POST /attendance/scan: the student and today's classes
  Future<Map<String, dynamic>> scan(String card) => _api.post('/attendance/scan', {'card': card});

  /// POST /attendance: one mark
  Future<Map<String, dynamic>> mark(Map<String, dynamic> body) async =>
      (await _api.post('/attendance', body))['data'] as Map<String, dynamic>;

  /// GET /enrollments: who is in which class
  Future<List<Map<String, dynamic>>> enrollments() async => [
        for (final e in ((await _api.get('/enrollments'))['data'] as List? ?? const []))
          if (e is Map<String, dynamic>) e,
      ];
}
