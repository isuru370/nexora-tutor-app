import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_model.dart';

/// /api/v1/students (server: Api\V1\StudentController). Throws ApiException.
class StudentRemoteDataSource {
  const StudentRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<Student>> list() async {
    final json = await _api.get('/students');
    return [
      for (final item in (json['data'] as List? ?? const []))
        if (item is Map<String, dynamic>) StudentModel.fromJson(item),
    ];
  }

  Future<Student> create(Student draft) async {
    final json = await _api.post('/students', StudentModel.toRequestJson(draft));
    return StudentModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// PUT /students/{id}: the changed details (needs internet)
  Future<Student> update(int studentId, Map<String, dynamic> body) async {
    final json = await _api.put('/students/$studentId', body);
    return StudentModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// GET /students/{id}/history?month=2026-12 (needs internet)
  Future<StudentHistory> history(int studentId, String month) async {
    final json = await _api.get('/students/$studentId/history?month=$month');
    return StudentHistory.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Student> setActive(int studentId, bool active) async {
    final json = await _api.post('/students/$studentId/active', {'active': active});
    return StudentModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<Student> replaceCard(int studentId, String cardNumber) async {
    final json = await _api.post('/students/$studentId/replace-card', {'card_number': cardNumber});
    return StudentModel.fromJson(json['data'] as Map<String, dynamic>);
  }
}
