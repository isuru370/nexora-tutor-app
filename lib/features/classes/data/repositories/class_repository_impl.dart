import '../../../../core/error/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/tutor_class.dart';
import '../../domain/repositories/class_repository.dart';
import '../datasources/class_local_data_source.dart';
import '../datasources/class_remote_data_source.dart';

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
  Future<int> syncPending() async {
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
