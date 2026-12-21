import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_remote_data_source.dart';
import 'package:nexora_tutor/features/students/data/models/student_model.dart';
import 'package:nexora_tutor/features/students/data/repositories/student_repository_impl.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_edit.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';

Student draft({String card = 'sa-1001', String name = 'S. Perera', String mobile = '077 123 4567', String? photo}) =>
    Student(
      clientUuid: 'uuid-$card',
      cardNumber: card,
      initialName: name,
      gender: Gender.female,
      grade: '11',
      guardianMobile: mobile,
      localPhoto: photo,
    );

class FakeRemote implements StudentRemoteDataSource {
  bool offline = false;
  final saved = <Student>[];
  final sentBodies = <Map<String, dynamic>>[];

  @override
  Future<List<Student>> list() async {
    if (offline) throw ApiException('No internet connection.');
    return List.of(saved);
  }

  @override
  Future<Student> setActive(int studentId, bool active) async {
    if (offline) throw ApiException('No internet connection.');
    final i = saved.indexWhere((s) => s.id == studentId);
    final old = saved[i];
    saved[i] = Student(
      id: old.id, clientUuid: old.clientUuid, cardNumber: old.cardNumber, initialName: old.initialName,
      gender: old.gender, guardianMobile: old.guardianMobile, isActive: active,
      inactiveReason: active ? null : 'manual', inactiveAt: active ? null : DateTime(2027, 1, 1),
    );
    return saved[i];
  }

  @override
  Future<Student> update(int studentId, Map<String, dynamic> body) async {
    if (offline) throw ApiException('No internet connection.');
    sentBodies.add(body);
    final i = saved.indexWhere((s) => s.id == studentId);
    final updated = StudentModel.fromJson({...StudentModel.toJson(saved[i]), ...body, 'is_synced': true});
    saved[i] = updated;
    return updated;
  }

  @override
  Future<StudentHistory> history(int studentId, String month) async {
    if (offline) throw ApiException('No internet connection.');
    historyMonths.add(month);
    return StudentHistory.fromJson(historyJson);
  }

  final historyMonths = <String>[];

  @override
  Future<Student> replaceCard(int studentId, String cardNumber) async {
    if (offline) throw ApiException('No internet connection.');
    final i = saved.indexWhere((s) => s.id == studentId);
    final old = saved[i];
    final updated = StudentModel.fromJson({...StudentModel.toJson(old), 'card_number': cardNumber});
    saved[i] = updated;
    return updated;
  }

  @override
  Future<Student> create(Student draft) async {
    if (offline) throw ApiException('No internet connection.');
    sentBodies.add(StudentModel.toRequestJson(draft));
    final s = StudentModel.fromJson({
      ...StudentModel.toJson(draft),
      'id': saved.length + 1,
      'local_photo': null,
      'photo_url': draft.localPhoto == null ? null : 'https://x/photo',
      'is_synced': true,
    });
    saved.add(s);
    return s;
  }
}

class FakeLocal implements StudentLocalDataSource {
  List<Student> cache = [];
  List<Student> pending = [];

  @override
  Future<List<Student>> getCached() async => cache;

  @override
  Future<void> saveCached(List<Student> students) async => cache = students;

  @override
  Future<List<Student>> getPending() async => List.of(pending);

  @override
  Future<void> addPending(Student draft) async =>
      pending = [...pending.where((s) => s.clientUuid != draft.clientUuid), draft];

  @override
  Future<void> removePending(String clientUuid) async =>
      pending = pending.where((s) => s.clientUuid != clientUuid).toList();

  @override
  Future<void> addToCache(Student saved) async => cache = [saved, ...cache];
}

void main() {
  test('card numbers are read like the server does', () {
    expect(CardNumber.normalize(' st 001 '), 'ST001');
    expect(CardNumber.normalize('{"name":"nexora_tutor","qr_code":"st001"}'), 'ST001');
    // Any other QR code is not a Nexora Tutor card
    expect(CardNumber.normalize('{"std_ID":"SA11045"}'), isNull);
    expect(CardNumber.normalize('{"name":"other","qr_code":"ST001"}'), isNull);
    expect(CardNumber.normalize('{broken'), isNull);
    expect(CardNumber.normalize('   '), isNull);
    // The scanner takes only our JSON
    expect(CardNumber.fromQr('{"name":"nexora_tutor","qr_code":"ST001"}'), 'ST001');
    expect(CardNumber.fromQr('https://example.com'), isNull);
  });

  group('AddStudent', () {
    late FakeRemote remote;
    late AddStudent add;

    setUp(() {
      remote = FakeRemote();
      add = AddStudent(StudentRepositoryImpl(remote: remote, local: FakeLocal()));
    });

    test('cleans the card and the mobile before sending', () async {
      final s = await add(draft());

      expect(s.cardNumber, 'SA-1001');
      expect(remote.sentBodies.single['guardian_mobile'], '94771234567');
      expect(remote.sentBodies.single['gender'], 'female');
      expect(remote.sentBodies.single.containsKey('photo'), isFalse);
    });

    test('checks the quick form on the phone', () async {
      await expectLater(add(draft(card: ' ')), throwsA(isA<Failure>()));
      await expectLater(add(draft(name: ' ')), throwsA(isA<Failure>()));
      await expectLater(add(draft(mobile: '123')), throwsA(isA<Failure>()));
      expect(remote.sentBodies, isEmpty);
    });

    test('a card already on the phone is refused (even offline)', () async {
      final existing = [draft(card: 'SA-1001')];
      await expectLater(add(draft(card: 'sa-1001'), existing: existing), throwsA(isA<Failure>()));
    });
  });

  test('offline: the student and the photo wait on the phone, then go', () async {
    final remote = FakeRemote()..offline = true;
    final local = FakeLocal();
    final repo = StudentRepositoryImpl(remote: remote, local: local);
    final cubit = StudentsCubit(getStudents: GetStudents(repo), syncPending: SyncPendingStudents(repo));

    await cubit.load();
    final saved = await AddStudent(repo)(draft(photo: 'aGVsbG8='));
    cubit.added(saved);

    expect(saved.isSynced, isFalse);
    expect(local.pending.single.localPhoto, 'aGVsbG8=');
    expect(cubit.state.pendingCount, 1);

    remote.offline = false;
    await cubit.syncIfNeeded();

    expect(local.pending, isEmpty);
    expect(remote.sentBodies.single['photo'], 'aGVsbG8=');
    expect(cubit.state.pendingCount, 0);
    expect(cubit.state.students.single.photoUrl, isNotNull);
    await cubit.close();
  });

  test('replace card: needs internet, a new number and a sent student', () async {
    final remote = FakeRemote();
    final repo = StudentRepositoryImpl(remote: remote, local: FakeLocal());
    final replace = ReplaceCard(repo);
    final student = await AddStudent(repo)(draft());

    await expectLater(replace(student, 'sa-1001'), throwsA(isA<Failure>()));
    await expectLater(replace(draft(card: 'X'), 'SA-2'), throwsA(isA<Failure>())); // not sent yet

    final updated = await replace(student, ' sa-2002 ');
    expect(updated.cardNumber, 'SA-2002');

    remote.offline = true;
    await expectLater(
      replace(updated, 'SA-3003'),
      throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)),
    );
  });

  test('search by name, card or parent mobile', () {
    final state = StudentsState(
      loading: false,
      students: [
        draft(card: 'SA-1', name: 'S. Perera', mobile: '94771234567'),
        draft(card: 'SA-2', name: 'K. Silva', mobile: '94711111111'),
      ],
    );

    expect(state.copyWith(query: 'silva').filtered.single.cardNumber, 'SA-2');
    expect(state.copyWith(query: 'sa-1').filtered.single.initialName, 'S. Perera');
    expect(state.copyWith(query: '0711111111').filtered.single.initialName, 'K. Silva');
    expect(state.grades, ['11']);
  });

  test('make inactive / active again (server), shown on the phone', () async {
    final remote = FakeRemote();
    final repo = StudentRepositoryImpl(remote: remote, local: FakeLocal());
    final first = await AddStudent(repo)(draft());
    final off = await SetStudentActive(repo)(first, false);
    expect(off.isActive, isFalse);
    expect(off.inactiveReason, 'manual');
    final on = await SetStudentActive(repo)(off, true);
    expect(on.isActive, isTrue);

    remote.offline = true;
    await expectLater(SetStudentActive(repo)(on, false), throwsA(isA<Failure>()));

    final json = StudentModel.toJson(off);
    expect(StudentModel.fromJson(json).isActive, isFalse);
    expect(StudentModel.fromJson({'id': 1, 'card_number': 'ST1', 'initial_name': 'A', 'guardian_mobile': '94771111111'}).isActive, isTrue);
  });

  test('edit a student: checked on the phone, saved on the server, needs internet', () async {
    final remote = FakeRemote();
    final local = FakeLocal();
    final repo = StudentRepositoryImpl(remote: remote, local: local);
    final update = UpdateStudent(repo);
    final student = await AddStudent(repo)(draft());

    StudentEdit edit({String name = 'S. K. Perera', String mobile = '0712223333', String? wa}) => StudentEdit(
          initialName: name,
          gender: Gender.male,
          guardianMobile: mobile,
          fullName: ' Sandun Kumara Perera ',
          grade: '10',
          school: '',
          whatsappMobile: wa,
          birthday: DateTime(2011, 5, 4),
          address: 'Mirigama',
        );

    await expectLater(update(student, edit(name: ' ')), throwsA(isA<Failure>()));
    await expectLater(update(student, edit(mobile: '123')), throwsA(isA<Failure>()));
    await expectLater(update(student, edit(wa: '99')), throwsA(isA<Failure>()));
    await expectLater(update(draft(card: 'X'), edit()), throwsA(isA<Failure>())); // not sent yet

    final saved = await update(student, edit(wa: '077 444 5555'));
    final body = remote.sentBodies.last;
    expect(body['guardian_mobile'], '94712223333');
    expect(body['whatsapp_mobile'], '94774445555');
    expect(body['full_name'], 'Sandun Kumara Perera');
    expect(body['school'], isNull);
    expect(body['birthday'], '2011-05-04');
    expect(body.containsKey('card_number'), isFalse);
    expect(saved.cardNumber, student.cardNumber);
    expect(saved.initialName, 'S. K. Perera');
    expect(saved.gender, Gender.male);
    expect(saved.birthday, DateTime(2011, 5, 4));
    expect(saved.address, 'Mirigama');
    expect(local.cache.first.initialName, 'S. K. Perera');

    remote.offline = true;
    await expectLater(
      update(saved, edit()),
      throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)),
    );
  });

  test('student history: parsed, month sent as YYYY-MM, needs internet', () async {
    final remote = FakeRemote();
    final repo = StudentRepositoryImpl(remote: remote, local: FakeLocal());
    final student = await AddStudent(repo)(draft());

    final h = await GetStudentHistory(repo)(student, DateTime(2027, 1, 20));
    expect(remote.historyMonths.last, '2027-01');
    expect(h.monthLabel, 'January 2027');
    expect(h.held, 5);
    expect(h.present, 2);
    expect(h.percent, 40);
    expect(h.classes.single.absent, 3);
    expect(h.classes.single.days[1], HistoryDay(DateTime(2027, 1, 9), true));
    expect(h.payments.single.items.single, ('Grade 11 Maths · January 2027', 2000.0));
    expect(h.paid, 2000);

    remote.offline = true;
    await expectLater(
      GetStudentHistory(repo)(student, DateTime(2027, 1)),
      throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)),
    );
  });
}

/// The server's answer for January 2027 (same as the server test)
final historyJson = <String, dynamic>{
  'month': '2027-01',
  'month_label': 'January 2027',
  'classes': [
    {
      'category_id': 1,
      'class_name': 'Grade 11 Maths',
      'category_name': 'Theory',
      'free_card': false,
      'held': 5,
      'present': 2,
      'absent': 3,
      'percent': 40,
      'days': [
        {'date': '2027-01-02', 'present': false},
        {'date': '2027-01-09', 'present': true},
        {'date': '2027-01-16', 'present': false},
        {'date': '2027-01-23', 'present': true},
        {'date': '2027-01-30', 'present': false},
      ],
    },
  ],
  'payments': [
    {
      'id': 1,
      'receipt_no': 'R-000001',
      'paid_at': '2027-01-01T09:00:00+05:30',
      'total': 2000,
      'payment_method': 'cash',
      'cancelled': false,
      'items': [
        {'description': 'Grade 11 Maths · January 2027', 'amount': 2000},
      ],
    },
  ],
  'paid': 2000,
};
