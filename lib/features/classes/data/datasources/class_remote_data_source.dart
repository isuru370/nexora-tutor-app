import '../../../../core/network/api_client.dart';
import '../../domain/entities/tutor_class.dart';
import '../models/tutor_class_model.dart';

/// /api/v1/classes (server: Api\V1\ClassController). Throws ApiException.
class ClassRemoteDataSource {
  const ClassRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List<TutorClass>> list() async {
    final json = await _api.get('/classes');
    final data = json['data'] as List? ?? const [];

    return [
      for (final item in data)
        if (item is Map<String, dynamic>) TutorClassModel.fromJson(item),
    ];
  }

  Future<TutorClass> create(TutorClass draft) async {
    final json = await _api.post('/classes', TutorClassModel.toRequestJson(draft));
    return TutorClassModel.fromJson(json['data'] as Map<String, dynamic>);
  }
}
