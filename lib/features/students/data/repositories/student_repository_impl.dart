import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/data/models/student_edit.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/repositories/student_repository.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_remote_data_source.dart';

/// Online first, offline when there is no internet.
class StudentRepositoryImpl implements StudentRepository {
  const StudentRepositoryImpl({required this.remote, required this.local});

  final StudentRemoteDataSource remote;
  final StudentLocalDataSource local;

  @override
  Future<StudentList> getStudents() async {
    final pending = await local.getPending();

    try {
      final students = await remote.list();
      await local.saveCached(students);
      return StudentList(students: [...pending, ...students], isOffline: false);
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      final cached = await local.getCached();
      return StudentList(students: [...pending, ...cached], isOffline: true);
    }
  }

  @override
  Future<Student> addStudent(Student draft) async {
    try {
      final saved = await remote.create(draft);
      await local.addToCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (!_isNetwork(e)) throw _failure(e);

      // No internet: keep it (and its photo) on the phone, send it later
      final offline = Student(
        clientUuid: draft.clientUuid,
        cardNumber: draft.cardNumber,
        initialName: draft.initialName,
        gender: draft.gender,
        grade: draft.grade,
        guardianMobile: draft.guardianMobile,
        localPhoto: draft.localPhoto,
        isSynced: false,
      );
      await local.addPending(offline);
      return offline;
    }
  }

  @override
  Future<int> syncPending() async {
    final pending = await local.getPending();
    final problems = <String>[];
    var sent = 0;

    for (final draft in pending) {
      try {
        final saved = await remote.create(draft);
        await local.removePending(draft.clientUuid);
        await local.addToCache(saved);
        sent++;
      } on ApiException catch (e) {
        // Still offline: try again later
        if (_isNetwork(e)) break;
        // e.g. the card was given to someone else meanwhile: keep it, tell the teacher
        problems.add('${draft.initialName} (${draft.cardNumber}): ${e.message}');
      }
    }

    if (problems.isNotEmpty) {
      throw Failure('Could not send: ${problems.join('; ')}', type: FailureType.validation);
    }
    return sent;
  }

  @override
  Future<Student> replaceCard(Student student, String newCardNumber) async {
    try {
      final saved = await remote.replaceCard(student.id!, newCardNumber);
      await local.addToCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to replace a card.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  @override
  Future<Student> setActive(Student student, bool active) async {
    if (student.id == null) {
      throw const Failure('This student is not sent to the server yet.', type: FailureType.validation);
    }
    try {
      final saved = await remote.setActive(student.id!, active);
      await local.addToCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to change this.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

  @override
  Future<StudentHistory> history(Student student, String month) {
    if (student.id == null) {
      throw const Failure('This student is not sent to the server yet.', type: FailureType.validation);
    }
    return guardApi(() => remote.history(student.id!, month));
  }

  @override
  Future<Student> updateStudent(Student student, StudentEdit edit) async {
    if (student.id == null) {
      throw const Failure('This student is not sent to the server yet.', type: FailureType.validation);
    }
    try {
      final saved = await remote.update(student.id!, edit.toJson());
      await local.addToCache(saved);
      return saved;
    } on ApiException catch (e) {
      if (_isNetwork(e)) {
        throw const Failure('Connect to the internet to edit a student.', type: FailureType.network);
      }
      throw _failure(e);
    }
  }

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
