import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class_model.dart';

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

  /// PUT /classes/{id}: the whole class with ids (needs internet)
  Future<TutorClass> update(TutorClass c) async {
    final json = await _api.put('/classes/${c.id}', TutorClassModel.toRequestJson(c, withIds: true));
    return TutorClassModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<CategoryType>> categoryTypes() async {
    final json = await _api.get('/category-types');
    return [
      for (final item in (json['data'] as List? ?? const []))
        if (item is Map<String, dynamic>) _type(item),
    ];
  }

  Future<CategoryType> addCategoryType(String name) async {
    final json = await _api.post('/category-types', {'name': name});
    return _type(json['data'] as Map<String, dynamic>);
  }

  Future<void> removeCategoryType(int id) => _api.delete('/category-types/$id');

  static CategoryType _type(Map<String, dynamic> json) =>
      CategoryType(id: (json['id'] as num?)?.toInt(), name: (json['name'] ?? '').toString());
}
