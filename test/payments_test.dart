import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_local_data_source.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_remote_data_source.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';
import 'package:nexora_tutor/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:nexora_tutor/features/payments/domain/entities/admission.dart';
import 'package:nexora_tutor/features/payments/domain/entities/receipt.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';
import 'package:nexora_tutor/features/students/domain/entities/student.dart';

class FakeRemote implements PaymentRemoteDataSource {
  bool online = true;
  int status404 = 0;
  final sent = <Receipt>[];
  var nextNo = 1;

  void _check() {
    if (!online) throw ApiException('No internet');
  }

  @override
  Future<List<Admission>> admissions() async {
    _check();
    return const [Admission(id: 1, name: 'Admission fee', amount: 500), Admission(id: 2, name: 'Card fee', amount: 200)];
  }

  @override
  Future<Admission> saveAdmission(Admission a) async {
    _check();
    return a;
  }

  @override
  Future<List<UnpaidAdmissions>> unpaid({String search = ''}) async => const [];

  @override
  Future<List<Admission>> studentAdmissions(int studentId) async {
    _check();
    return admissions();
  }

  @override
  Future<Receipt> payAdmissions(Receipt draft) async {
    _check();
    if (status404 > 0) {
      status404--;
      throw ApiException('Not found', statusCode: 404);
    }
    sent.add(draft);
    final json = ReceiptModel.toJson(draft)
      ..['receipt_no'] = 'RCE-${(nextNo++).toString().padLeft(5, '0')}'
      ..['is_synced'] = true;
    return ReceiptModel.fromJson(json);
  }
}

class FakeLocal implements PaymentLocalDataSource {
  List<Admission> cached = const [];
  List<Receipt> pending = [];
  var n = 0;

  @override
  Future<List<Admission>> getAdmissions() async => cached;

  @override
  Future<void> saveAdmissions(List<Admission> list) async => cached = list;

  @override
  Future<List<Receipt>> getPending() async => pending;

  @override
  Future<void> addPending(Receipt receipt) async => pending = [...pending, receipt];

  @override
  Future<void> removePending(String clientUuid) async =>
      pending = pending.where((r) => r.clientUuid != clientUuid).toList();

  @override
  Future<String> nextOfflineNo() async => 'OFF-A7K2-${(++n).toString().padLeft(4, '0')}';
}

void main() {
  const online = Student(
    id: 7, clientUuid: 'stu-7', cardNumber: 'ST001', initialName: 'S. Perera', gender: Gender.male, guardianMobile: '94771234567');
  const offlineStudent = Student(
    clientUuid: 'stu-new', cardNumber: 'ST002', initialName: 'K. Silva', gender: Gender.female, guardianMobile: '94771234567', isSynced: false);

  late FakeRemote remote;
  late FakeLocal local;
  late PaymentRepositoryImpl repo;

  setUp(() {
    remote = FakeRemote();
    local = FakeLocal();
    repo = PaymentRepositoryImpl(remote: remote, local: local, tutorName: () => 'Saman Sir Maths');
  });

  test('nothing ticked: no receipt', () async {
    expect(await PayAdmissions(repo)(online, const []), isNull);
    expect(remote.sent, isEmpty);
  });

  test('online: the server gives the RCE number', () async {
    final admissions = await repo.getAdmissions();
    final receipt = await PayAdmissions(repo)(online, admissions);

    expect(receipt!.receiptNo, 'RCE-00001');
    expect(receipt.total, 700);
    expect(receipt.isSynced, isTrue);
    expect(local.cached, hasLength(2));
  });

  test('offline: OFF number now, RCE number when it is sent', () async {
    await repo.getAdmissions(); // copy on the phone
    remote.online = false;

    // The popup works offline with the phone's copy
    expect(await repo.admissionsFor(online), hasLength(2));

    final receipt = await repo.payAdmissions(online, [local.cached.first]);
    expect(receipt.offlineReceiptNo, 'OFF-A7K2-0001');
    expect(receipt.receiptNo, isNull);
    expect(receipt.isSynced, isFalse);
    expect(receipt.displayNo, 'OFF-A7K2-0001');
    expect(local.pending, hasLength(1));

    // Already taken on this phone: not offered again
    expect((await repo.admissionsFor(online)).map((a) => a.name), ['Card fee']);

    remote.online = true;
    expect(await repo.syncPending(), 1);
    expect(local.pending, isEmpty);
    expect(remote.sent.single.offlineReceiptNo, 'OFF-A7K2-0001');
  });

  test('a student added offline: receipt waits until the student is on the server', () async {
    await repo.getAdmissions();

    // Online, but the student has no server id yet: kept on the phone
    final receipt = await repo.payAdmissions(offlineStudent, [local.cached.first]);
    expect(receipt.offlineReceiptNo, isNotNull);
    expect(ReceiptModel.toRequestJson(receipt)['student_client_uuid'], 'stu-new');

    // The server does not know the student yet (404): try again later
    remote.status404 = 1;
    expect(await repo.syncPending(), 0);
    expect(local.pending, hasLength(1));

    expect(await repo.syncPending(), 1);
    expect(local.pending, isEmpty);
  });

  test('receipt numbers shown together after sync', () {
    final r = Receipt(
      clientUuid: 'x', receiptNo: 'RCE-00015', offlineReceiptNo: 'OFF-A7K2-0001', total: 500,
      paidAt: DateTime(2026, 12, 14), studentName: 'S. Perera', items: const [],
    );
    expect(r.displayNo, 'RCE-00015 (OFF-A7K2-0001)');
    expect(ReceiptModel.fromJson(ReceiptModel.toJson(r)), r);
  });
}
