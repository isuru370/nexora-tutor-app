import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/storage/app_preferences.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_local_data_source.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_local_data_source.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_remote_data_source.dart';
import 'package:nexora_tutor/features/fees/data/repositories/fees_repository_impl.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/fees/domain/usecases/fees_usecases.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'attendance_test.dart' show MemoryCache;

const student = Student(
  id: 7,
  clientUuid: 'u-7',
  cardNumber: 'ST001',
  initialName: 'K. Perera',
  gender: Gender.male,
  guardianMobile: '94771234567',
);

Map<String, dynamic> theory({String jan = 'due', String? janReceipt}) => {
      'enrollment_id': 3,
      'class_name': 'Grade 11 Maths',
      'category_id': 10,
      'category_name': 'Theory',
      'fee_type': 'monthly',
      'free_card': false,
      'fee_option_name': 'Normal',
      'amount': 2000,
      'months': [
        {'month': '2027-01', 'label': 'January 2027', 'attendance': 3, 'status': jan, 'receipt_no': janReceipt, 'tute': false},
        {'month': '2027-02', 'label': 'February 2027', 'attendance': 0, 'status': 'advance', 'receipt_no': null, 'tute': false},
      ],
      'days': [],
    };

class FeesApi implements ApiClient {
  bool offline = false;
  final posts = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (offline) throw ApiException('No internet');
    if (path == '/fees') {
      return {
        'data': {'7': [theory()]},
      };
    }
    return {
      'data': [theory()],
    };
  }

  @override
  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    if (offline) throw ApiException('No internet');
    posts.add(body!);
    return {
      'data': {
        'id': 1,
        'client_uuid': body['client_uuid'],
        'receipt_no': 'RCE-00001',
        'offline_receipt_no': body['offline_receipt_no'],
        'total': 2000,
        'payment_method': body['payment_method'],
        'paid_at': '2027-01-05T03:30:00Z',
        'student': {'id': 7, 'name': 'K. Perera', 'card_number': 'ST001'},
        'items': [
          {'description': 'Grade 11 Maths · Theory · January 2027', 'amount': 2000},
        ],
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FeesApi api;
  late MemoryCache cache;
  late FeesRepositoryImpl repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    api = FeesApi();
    cache = MemoryCache();
    repo = FeesRepositoryImpl(
      remote: FeesRemoteDataSource(api),
      local: FeesLocalDataSource(cache),
      payments: PaymentLocalDataSource(cache, AppPreferences()),
      tutorName: () => 'Saman Sir',
      clock: () => DateTime(2027, 1, 5, 9),
    );
  });

  const jan = FeePick(enrollmentId: 3, month: '2027-01', amount: 2000, description: 'Grade 11 Maths · Theory · January 2027', tute: true);

  test('online: months from the server, pay gives an RCE receipt', () async {
    final fees = await repo.forStudent(student);
    expect(fees.offline, isFalse);
    final c = fees.classes.single;
    expect(c.monthly, isTrue);
    expect(c.due, 1);
    expect(c.dueTotal, 2000);
    expect(c.months[0].canPay, isTrue);
    expect(c.months[1].status, FeeStatus.early);

    final receipt = await PayClassFees(repo)(student, [jan], method: 'bank_transfer', reference: 'TX-1');
    expect(receipt.receiptNo, 'RCE-00001');
    expect(receipt.paymentMethod, 'bank_transfer');
    expect(api.posts.single['items'], [
      {'enrollment_id': 3, 'month': '2027-01', 'tute': true},
    ]);
    expect(api.posts.single['reference_no'], 'TX-1');
  });

  test('offline: the phone copy, an OFF receipt, the month shows paid, then sync', () async {
    await repo.refreshOfflineCopy();
    api.offline = true;

    final before = await repo.forStudent(student);
    expect(before.offline, isTrue);

    final receipt = await PayClassFees(repo)(student, [jan]);
    expect(receipt.isSynced, isFalse);
    expect(receipt.offlineReceiptNo, startsWith('OFF-'));
    expect(receipt.total, 2000);

    final after = await repo.forStudent(student);
    final month = after.classes.single.months.first;
    expect(month.status, FeeStatus.paid);
    expect(month.receiptNo, receipt.offlineReceiptNo);
    expect(month.tute, isTrue);
    expect(after.classes.single.due, 0);

    api.offline = false;
    expect(await repo.syncPending(), 1);
    expect(api.posts.single['offline_receipt_no'], receipt.offlineReceiptNo);
    expect(api.posts.single['paid_at'], DateTime(2027, 1, 5, 9).toUtc().toIso8601String());
    expect(await repo.syncPending(), 0);
  });

  test('offline without a copy: connect to the internet', () async {
    api.offline = true;
    expect(() => repo.forStudent(student), throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)));
  });

  test('nothing ticked or a wrong method is refused', () {
    expect(() => PayClassFees(repo)(student, const []), throwsA(isA<Failure>()));
    expect(() => PayClassFees(repo)(student, [jan], method: 'gold'), throwsA(isA<Failure>()));
  });

  test('next month is always last paid + 1', () async {
    FeeMonth m(String ym, FeeStatus st, {int a = 0}) => FeeMonth(month: ym, label: ym, status: st, attendance: a);
    FeeClass klass(List<FeeMonth> months) => FeeClass(
          enrollmentId: 1, className: 'G9', categoryId: 1, categoryName: 'Theory', monthly: true, freeCard: false, amount: 1000, months: months);

    // October not paid, November paid: December (not October, not March)
    final c = klass([
      m('2026-10', FeeStatus.due, a: 3),
      m('2026-11', FeeStatus.paid),
      m('2026-12', FeeStatus.due),
      m('2027-01', FeeStatus.early),
      m('2027-03', FeeStatus.early, a: 1),
    ]);
    expect(c.nextMonth!.month, '2026-12');
    expect(c.lastPaidLabel, '2026-11');
    expect(c.monthOf(DateTime(2026, 12, 15))!.status, FeeStatus.due);

    // December paid too: January (early), never skipping a month
    final dec = klass([m('2026-11', FeeStatus.paid), m('2026-12', FeeStatus.paid), m('2027-01', FeeStatus.early), m('2027-02', FeeStatus.early)]);
    expect(dec.nextMonth!.month, '2027-01');

    // Never paid: the first month, even with no attendance
    final never = klass([m('2026-11', FeeStatus.noAttendance), m('2026-12', FeeStatus.due, a: 2)]);
    expect(never.nextMonth!.month, '2026-11');
    expect(never.lastPaidLabel, isNull);

    // The last month is paid: nothing
    expect(klass([m('2026-12', FeeStatus.paid)]).nextMonth, isNull);
  });

  test('offline: attendance marked on the phone adds to the month count', () async {
    await repo.refreshOfflineCopy();
    api.offline = true;
    await cache.writeList(AttendanceLocalDataSource.pendingKey, [
      {'student_id': 7, 'class_category_id': 10, 'date': '2027-02-06'},
      {'student_id': 8, 'class_category_id': 10, 'date': '2027-02-06'}, // another student
    ]);
    final fees = await repo.forStudent(student);
    expect(fees.classes.single.months[0].attendance, 3);
    expect(fees.classes.single.months[1].attendance, 1);
  });
}
