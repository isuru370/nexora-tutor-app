import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_model.dart';

/// Students on the phone:
///  - students_cache    last list from the server (to show offline)
///  - students_pending  added offline (with their photo), waiting to be sent
class StudentLocalDataSource {
  const StudentLocalDataSource(this._cache);

  static const _cacheKey = 'students_cache';
  static const _pendingKey = 'students_pending';

  final LocalCache _cache;

  Future<List<Student>> getCached() async =>
      (await _cache.readList(_cacheKey)).map(StudentModel.fromJson).toList();

  Future<void> saveCached(List<Student> students) =>
      _cache.writeList(_cacheKey, students.map(StudentModel.toJson).toList());

  Future<List<Student>> getPending() async =>
      (await _cache.readList(_pendingKey)).map(StudentModel.fromJson).toList();

  Future<void> addPending(Student draft) async {
    final pending = await getPending();
    pending.removeWhere((s) => s.clientUuid == draft.clientUuid);
    await _savePending([...pending, draft]);
  }

  Future<void> removePending(String clientUuid) async {
    final pending = await getPending();
    await _savePending(pending.where((s) => s.clientUuid != clientUuid).toList());
  }

  Future<void> addToCache(Student saved) async {
    final cached = await getCached();
    cached.removeWhere((s) => s.clientUuid == saved.clientUuid || (saved.id != null && s.id == saved.id));
    await saveCached([saved, ...cached]);
  }

  Future<void> _savePending(List<Student> pending) =>
      _cache.writeList(_pendingKey, pending.map(StudentModel.toJson).toList());
}
