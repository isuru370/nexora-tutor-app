import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class_model.dart';

/// Classes on the phone:
///  - classes_cache    last list from the server (to show offline)
///  - classes_pending  made offline, waiting to be sent
class ClassLocalDataSource {
  const ClassLocalDataSource(this._cache);

  static const _cacheKey = 'classes_cache';
  static const _pendingKey = 'classes_pending';
  static const _typesKey = 'category_types_cache';
  static const _typesPendingKey = 'category_types_pending';

  final LocalCache _cache;

  Future<List<TutorClass>> getCached() async =>
      (await _cache.readList(_cacheKey)).map(TutorClassModel.fromJson).toList();

  Future<void> saveCached(List<TutorClass> classes) =>
      _cache.writeList(_cacheKey, classes.map(TutorClassModel.toJson).toList());

  Future<List<TutorClass>> getPending() async =>
      (await _cache.readList(_pendingKey)).map(TutorClassModel.fromJson).toList();

  Future<void> addPending(TutorClass draft) async {
    final pending = await getPending();
    pending.removeWhere((c) => c.clientUuid == draft.clientUuid);
    pending.add(draft);
    await _savePending(pending);
  }

  Future<void> removePending(String clientUuid) async {
    final pending = await getPending();
    pending.removeWhere((c) => c.clientUuid == clientUuid);
    await _savePending(pending);
  }

  /// Put a class the server just made at the top of the offline list
  Future<void> addToCache(TutorClass saved) async {
    final cached = await getCached();
    cached.removeWhere((c) => c.clientUuid == saved.clientUuid || (saved.id != null && c.id == saved.id));
    await saveCached([saved, ...cached]);
  }

  /// An edited class replaces the old one in the copy
  Future<void> replaceInCache(TutorClass saved) async {
    final cached = await getCached();
    await saveCached([for (final c in cached) c.id == saved.id ? saved : c]);
  }

  Future<void> _savePending(List<TutorClass> pending) =>
      _cache.writeList(_pendingKey, pending.map(TutorClassModel.toJson).toList());

  /* Category names ------------------------------------------------------ */

  Future<List<CategoryType>> getCategoryTypes() async => (await _cache.readList(_typesKey))
      .map((j) => CategoryType(id: (j['id'] as num?)?.toInt(), name: (j['name'] ?? '').toString()))
      .toList();

  Future<void> saveCategoryTypes(List<CategoryType> types) =>
      _cache.writeList(_typesKey, [for (final t in types) {'id': t.id, 'name': t.name}]);

  /// Names added offline, waiting to be sent
  Future<List<String>> getPendingTypeNames() async =>
      (await _cache.readList(_typesPendingKey)).map((j) => (j['name'] ?? '').toString()).toList();

  Future<void> savePendingTypeNames(List<String> names) =>
      _cache.writeList(_typesPendingKey, [for (final n in names) {'name': n}]);
}
