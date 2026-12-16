import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/core/voice/attendance_speech.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_local_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_remote_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_rules.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_local_data_source.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/enrollments/data/datasources/enrollment_data_sources.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

/// In memory instead of secure storage
class MemoryCache extends LocalCache {
  final Map<String, List<Map<String, dynamic>>> data = {};

  @override
  Future<List<Map<String, dynamic>>> readList(String key) async => [...?data[key]];

  @override
  Future<void> writeList(String key, List<Map<String, dynamic>> items) async => data[key] = [...items];
}

class FakeApi implements ApiClient {
  bool offline = false;
  final posts = <(String, Map<String, dynamic>?)>[];
  Map<String, dynamic> Function(String path, Map<String, dynamic>? body)? reply;

  @override
  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    if (offline) throw ApiException('No internet');
    posts.add((path, body));
    return reply!(path, body);
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (offline) throw ApiException('No internet');
    return {
      'data': [
        {'student_id': 7, 'student_client_uuid': 'u-7', 'class_id': 1, 'category_id': 10, 'free_card': true},
      ],
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const student = Student(
  id: 7,
  clientUuid: 'u-7',
  cardNumber: 'ST001',
  initialName: 'K. Perera',
  gender: Gender.male,
  guardianMobile: '0771234567',
);

TutorClass maths({int day = 6, String start = '16:00', String end = '18:00'}) => TutorClass(
      id: 1,
      clientUuid: 'c-1',
      name: 'Grade 11 Maths',
      categories: [
        ClassCategory(
          id: 10,
          name: 'Theory',
          feeType: FeeType.monthly,
          startMonth: DateTime(2027, 1),
          endMonth: DateTime(2027, 12),
          schedules: [ClassSchedule(dayOfWeek: day, startTime: start, endTime: end)],
          feeOptions: const [FeeOption(name: 'Normal', amount: 2000, isDefault: true)],
        ),
      ],
    );

void main() {
  // Saturday 9 Jan 2027
  final saturday = DateTime(2027, 1, 9);

  group('attendance time', () {
    const normal = TutorSettings(); // 60 before, 0 after

    test('opens 60 minutes before and closes at the end', () {
      bool at(int h, int m) => attendanceOpen(normal, saturday, '16:00', '18:00', DateTime(2027, 1, 9, h, m));
      expect(at(14, 59), isFalse);
      expect(at(15, 0), isTrue);
      expect(at(18, 0), isTrue);
      expect(at(18, 1), isFalse);
    });

    test('after minutes and no time limit', () {
      const after = TutorSettings(attendanceAfterMinutes: 30);
      expect(attendanceOpen(after, saturday, '16:00', '18:00', DateTime(2027, 1, 9, 18, 30)), isTrue);
      const any = TutorSettings(attendanceNoTimeLimit: true);
      expect(attendanceOpen(any, saturday, '16:00', '18:00', DateTime(2027, 1, 9, 7)), isTrue);
    });
  });

  group('offline classes', () {
    test('only the student\'s categories on today\'s day', () {
      final list = offlineClasses(
        classes: [maths(), maths(day: 1)],
        categoryIds: {10},
        freeCards: {10: true},
        settings: const TutorSettings(),
        now: DateTime(2027, 1, 9, 15, 30),
      );
      expect(list, hasLength(1));
      expect(list.single.open, isTrue);
      expect(list.single.freeCard, isTrue);
      expect(list.single.sessionId, isNull);
    });

    test('outside the category months: nothing', () {
      final list = offlineClasses(
        classes: [maths()],
        categoryIds: {10},
        freeCards: const {},
        settings: const TutorSettings(),
        now: DateTime(2028, 1, 8, 16),
      );
      expect(list, isEmpty);
    });
  });

  group('speech', () {
    test('name in English, result in Sinhala', () {
      expect(AttendanceSpeech.namePart(name: 'K. PERERA', className: 'Grade 11 Maths'), 'K. Perera. Grade 11 Maths.');
      expect(AttendanceSpeech.resultPart(alreadyMarked: false, sinhala: true), 'පැමිණීම සටහන් කළා.');
      expect(AttendanceSpeech.resultPart(alreadyMarked: false, freeCard: true, sinhala: true), 'පැමිණීම සටහන් කළා. නොමිලේ.');
      expect(AttendanceSpeech.resultPart(alreadyMarked: true, sinhala: true), 'දැනටමත් ලකුණු කර ඇත.');
    });

    test('English when the phone has no Sinhala voice', () {
      expect(AttendanceSpeech.resultPart(alreadyMarked: true, sinhala: false), 'Already marked.');
    });
  });

  group('repository', () {
    late FakeApi api;
    late MemoryCache cache;
    late AttendanceRepositoryImpl repo;

    setUp(() async {
      api = FakeApi();
      cache = MemoryCache();
      repo = AttendanceRepositoryImpl(
        remote: AttendanceRemoteDataSource(api),
        local: AttendanceLocalDataSource(cache),
        students: StudentLocalDataSource(cache),
        classes: ClassLocalDataSource(cache),
        enrollments: EnrollmentLocalDataSource(cache),
        settings: () => const TutorSettings(),
        clock: () => DateTime(2027, 1, 9, 16, 5),
      );
      await StudentLocalDataSource(cache).saveCached([student]);
      await ClassLocalDataSource(cache).saveCached([maths()]);
      await repo.refreshOfflineCopy();
    });

    test('online scan reads the server classes', () async {
      api.reply = (path, body) => {
            'student': {
              'id': 7,
              'client_uuid': 'u-7',
              'card_number': 'ST001',
              'initial_name': 'K. Perera',
              'gender': 'male',
              'guardian_mobile': '0771234567',
            },
            'classes': [
              {
                'session': {
                  'id': 55,
                  'class_id': 1,
                  'class_name': 'Grade 11 Maths',
                  'category_id': 10,
                  'category_name': 'Theory',
                  'date': '2027-01-09',
                  'start_time': '16:00',
                  'end_time': '18:00',
                },
                'enrollment': {'free_card': false, 'fee_option_name': 'Normal'},
                'open': true,
                'already_marked': false,
                'month_count': 2,
              },
            ],
          };
      final r = await repo.scan('ST001');
      expect(r.offline, isFalse);
      expect(r.openToMark.single.sessionId, 55);
      expect(r.openToMark.single.monthCount, 2);
    });

    test('offline: scan + mark on the phone, then sync', () async {
      api.offline = true;

      final r = await repo.scan('ST001');
      expect(r.offline, isTrue);
      final klass = r.openToMark.single;
      expect(klass.freeCard, isTrue);

      final m = await repo.mark(student, klass);
      expect(m.isSynced, isFalse);

      // Scanned again: already marked on this phone
      final again = await repo.scan('ST001');
      expect(again.classes.single.alreadyMarked, isTrue);

      api.offline = false;
      api.reply = (path, body) => {
            'data': {'already_marked': false, 'month_count': 1},
          };
      expect(await repo.syncPending(), 1);
      final sent = api.posts.single.$2!;
      expect(sent['class_category_id'], 10);
      expect(sent['date'], '2027-01-09');
      expect(sent['offline'], isTrue);
      expect(sent['student_id'], 7);
      expect(await repo.syncPending(), 0);
    });

    test('offline: unknown card', () async {
      api.offline = true;
      expect(() => repo.scan('ST999'), throwsA(isA<Failure>()));
    });

    test('server errors are shown, not saved offline', () async {
      api.reply = (path, body) => throw ApiException('ST001: has no class today.', statusCode: 422);
      expect(
        () => repo.scan('ST001'),
        throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.validation)),
      );
    });
  });

  test('a class not open cannot be marked', () {
    final closed = ScanClass(
      classId: 1,
      className: 'Maths',
      categoryId: 10,
      categoryName: 'Theory',
      date: saturday,
      startTime: '16:00',
      endTime: '18:00',
      open: false,
    );
    expect(() => MarkAttendance(_NoRepo())(student, closed), throwsA(isA<Failure>()));
  });
}

class _NoRepo implements AttendanceRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
