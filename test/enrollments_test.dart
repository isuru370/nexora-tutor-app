import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/enrollments/data/datasources/enrollment_data_sources.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment_model.dart';
import 'package:nexora_tutor/features/enrollments/data/repositories/enrollment_repository_impl.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

class FakeRemote implements EnrollmentRemoteDataSource {
  bool online = true;
  final sent = <Enrollment>[];

  @override
  Future<Enrollment> enroll(Enrollment e) async {
    if (!online) throw ApiException('No internet');
    sent.add(e);
    return EnrollmentModel.fromJson({...EnrollmentModel.toJson(e), 'id': sent.length, 'is_synced': true});
  }

  final feeChanges = <(int, int?, bool)>[];

  @override
  Future<Enrollment> changeFee(int enrollmentId, {int? feeOptionId, required bool freeCard}) async {
    if (!online) throw ApiException('No internet');
    feeChanges.add((enrollmentId, feeOptionId, freeCard));
    final i = sent.indexWhere((e) => sent.indexOf(e) + 1 == enrollmentId);
    final old = EnrollmentModel.toJson(sent[i]);
    return EnrollmentModel.fromJson({
      ...old, 'id': enrollmentId, 'fee_option_id': feeOptionId ?? old['fee_option_id'], 'free_card': freeCard,
      'fee_option_name': freeCard ? null : (feeOptionId == 12 ? 'Half' : 'Normal'), 'fee_from': '2027-02-10',
    });
  }

  @override
  Future<List<Enrollment>> forStudent(int studentId) async {
    if (!online) throw ApiException('No internet');
    return [
      for (var i = 0; i < sent.length; i++)
        if (sent[i].studentId == studentId)
          EnrollmentModel.fromJson({...EnrollmentModel.toJson(sent[i]), 'id': i + 1, 'is_synced': true}),
    ];
  }
}

class FakeLocal implements EnrollmentLocalDataSource {
  List<Enrollment> pending = [];

  @override
  Future<List<Enrollment>> getPending() async => pending;

  @override
  Future<void> addPending(Enrollment e) async => pending = [...pending, e];

  @override
  Future<void> removePending(String clientUuid) async => pending = pending.where((p) => p.clientUuid != clientUuid).toList();
}

void main() {
  const student = Student(
    id: 7, clientUuid: 'stu-7', cardNumber: 'ST001', initialName: 'S. Perera', gender: Gender.male, guardianMobile: '94771234567');
  const normal = FeeOption(id: 11, name: 'Normal', amount: 2000, isDefault: true);
  final theory = ClassCategory(
    id: 1, name: 'Theory', feeType: FeeType.monthly, startMonth: DateTime(2027), endMonth: DateTime(2027, 3),
    schedules: const [], feeOptions: const [normal, FeeOption(id: 12, name: 'Half', amount: 1000)],
  );
  final revision = ClassCategory(
    id: 2, name: 'Revision', feeType: FeeType.weekly, startMonth: DateTime(2027), endMonth: DateTime(2027),
    schedules: const [], feeOptions: const [FeeOption(id: 21, name: 'Normal', amount: 2500)],
  );
  final maths = TutorClass(id: 5, clientUuid: 'c5', name: 'Grade 11 Maths', grade: '11', categories: [theory, revision]);

  late FakeRemote remote;
  late FakeLocal local;
  late EnrollStudent enroll;

  setUp(() {
    remote = FakeRemote();
    local = FakeLocal();
    enroll = EnrollStudent(EnrollmentRepositoryImpl(remote: remote, local: local));
  });

  test('theory with a fee option, then revision with a free card', () async {
    final first = await enroll(student: student, tutorClass: maths, category: theory, feeOption: normal, freeCard: false);
    expect(first.amount, 2000);
    expect(first.isSynced, isTrue);

    // Theory again: not allowed
    expect(
      () => enroll(student: student, tutorClass: maths, category: theory, feeOption: normal, freeCard: false, already: [first]),
      throwsA(isA<Failure>()),
    );

    final second = await enroll(student: student, tutorClass: maths, category: revision, feeOption: null, freeCard: true, already: [first]);
    expect(second.freeCard, isTrue);
    expect(second.amount, 0);
    expect(EnrollmentModel.toRequestJson(second).containsKey('fee_option_id'), isFalse);
  });

  test('a fee option is needed without a free card', () {
    expect(
      () => enroll(student: student, tutorClass: maths, category: theory, feeOption: null, freeCard: false),
      throwsA(isA<Failure>()),
    );
  });

  test('offline: kept on the phone and sent later', () async {
    remote.online = false;
    final saved = await enroll(student: student, tutorClass: maths, category: theory, feeOption: normal, freeCard: false);
    expect(saved.isSynced, isFalse);
    expect(local.pending, hasLength(1));

    remote.online = true;
    expect(await EnrollmentRepositoryImpl(remote: remote, local: local).syncPending(), 1);
    expect(local.pending, isEmpty);
    expect(remote.sent.single.categoryId, 1);
  });

  test('change the fee: free card, another option, needs internet', () async {
    final saved = await enroll(student: student, tutorClass: maths, category: theory, feeOption: normal, freeCard: false);
    final change = ChangeEnrollmentFee(EnrollmentRepositoryImpl(remote: remote, local: local));

    final free = await change(saved, freeCard: true);
    expect(remote.feeChanges.last, (1, null, true));
    expect(free.freeCard, isTrue);
    expect(free.feeFrom, DateTime(2027, 2, 10));

    await change(saved, feeOption: theory.feeOptions[1], freeCard: false);
    expect(remote.feeChanges.last, (1, 12, false));

    // Nothing to send
    await expectLater(change(saved, feeOption: normal, freeCard: false), throwsA(isA<Failure>()));
    await expectLater(change(saved, freeCard: false), throwsA(isA<Failure>())); // no option chosen

    remote.online = false;
    await expectLater(
      change(saved, freeCard: true),
      throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)),
    );
  });
}
