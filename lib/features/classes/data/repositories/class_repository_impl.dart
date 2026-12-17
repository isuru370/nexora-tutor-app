import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/repositories/class_repository.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_local_data_source.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_remote_data_source.dart';

/// Online first, offline when there is no internet.
class ClassRepositoryImpl implements ClassRepository {
  const ClassRepositoryImpl({required this.remote, required this.local});

  final ClassRemoteDataSource remote;
  final ClassLocalDataSource local;

  @override
  Future<ClassList> getClasses() async {
    final pending = await local.getPending();

    try {
      final classes = await remote.list();
      await local.saveCached(classes);
      return ClassList(classes: [...pending, ...classes], isOffline: false);
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      final cached = await local.getCached();
      return ClassList(classes: [...pending, ...cached], isOffline: true);
    }
  }

  @override
  Future<TutorClass> createClass(TutorClass draft) async {
    try {
      final saved = await remote.create(draft);
      await local.addToCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      // No internet: keep it on the phone, send it later
      final offline = _asPending(draft);
      await local.addPending(offline);
      return offline;
    }
  }

  @override
  Future<TutorClass> updateClass(TutorClass edited) async {
    try {
      final saved = await remote.update(edited);
      await local.replaceInCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to edit a class.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  @override
  Future<int> syncPending() async {
    // Category names first (the classes may use them)
    final names = await local.getPendingTypeNames();
    for (final name in names) {
      try {
        await remote.addCategoryType(name);
        await local.savePendingTypeNames((await local.getPendingTypeNames())..remove(name));
      } on ApiException catch (e) {
        if (_isNetwork(e)) return 0;
        // Bad name: drop it, the class keeps its own category name anyway
        await local.savePendingTypeNames((await local.getPendingTypeNames())..remove(name));
      }
    }

    final pending = await local.getPending();
    var sent = 0;

    for (final draft in pending) {
      try {
        final saved = await remote.create(draft);
        await local.removePending(draft.clientUuid);
        await local.addToCache(saved);
        sent++;
      } on ApiException catch (e) {
        // Still offline: try again later. Anything else: stop and report.
        if (_isNetwork(e)) break;
        throw _failure(e);
      }
    }
    return sent;
  }

  @override
  Future<List<CategoryType>> getCategoryTypes() async {
    final pendingNames = await local.getPendingTypeNames();
    final pending = [for (final n in pendingNames) CategoryType(name: n, isSynced: false)];

    try {
      final types = await remote.categoryTypes();
      await local.saveCategoryTypes(types);
      return [...types, ...pending.where((p) => !_contains(types, p.name))];
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      final cached = await local.getCategoryTypes();
      final base = cached.isEmpty ? CategoryType.defaults : cached;
      return [...base, ...pending.where((p) => !_contains(base, p.name))];
    }
  }

  @override
  Future<CategoryType> addCategoryType(String name) async {
    try {
      final saved = await remote.addCategoryType(name);
      final cached = await local.getCategoryTypes();
      if (!_contains(cached, saved.name)) await local.saveCategoryTypes([...cached, saved]);
      return saved;
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      final names = await local.getPendingTypeNames();
      if (!names.any((n) => n.toLowerCase() == name.toLowerCase())) {
        await local.savePendingTypeNames([...names, name]);
      }
      return CategoryType(name: name, isSynced: false);
    }
  }

  @override
  Future<void> removeCategoryType(CategoryType type) async {
    // Added offline and never sent: just forget it
    if (type.id == null) {
      final names = await local.getPendingTypeNames();
      await local.savePendingTypeNames(names.where((n) => n != type.name).toList());
      return;
    }

    try {
      await remote.removeCategoryType(type.id!);
      final cached = await local.getCategoryTypes();
      await local.saveCategoryTypes(cached.where((t) => t.id != type.id).toList());
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to remove a category.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  static bool _contains(List<CategoryType> types, String name) =>
      types.any((t) => t.name.toLowerCase() == name.toLowerCase());

  static TutorClass _asPending(TutorClass draft) => TutorClass(
        clientUuid: draft.clientUuid,
        name: draft.name,
        grade: draft.grade,
        subject: draft.subject,
        categories: draft.categories,
        isSynced: false,
      );

  /// No internet, timeout, or the server is not reachable (502/503/504)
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
