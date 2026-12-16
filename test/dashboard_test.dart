import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_today.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:nexora_tutor/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'attendance_test.dart' show MemoryCache;

class DashApi implements ApiClient {
  bool offline = false;

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (offline) throw ApiException('No internet');
    return {
      'data': {
        'at': '2026-12-15T08:00:00+00:00',
        'stats': {'classes': 10, 'students': 50, 'today': 2, 'present': 3},
        'today': [
          {
            'class_name': 'Grade 9 Maths',
            'category_name': 'Paper class',
            'start_time': '16:00',
            'end_time': '18:00',
            'hall': 'Hall B',
            'state': 'live',
            'present': 3,
            'enrolled': 7
          },
        ],
        'money': {
          'today': 1500,
          'month': 88900,
          'expenses': 25389,
          'profit': 63511,
          'class_fees': 88900,
          'month_label': 'December'
        },
        'months': [
          {'label': 'Nov', 'income': 142550, 'expenses': 20000},
          {'label': 'Dec', 'income': 88900, 'expenses': 25389},
        ],
        'latest': [
          {
            'receipt_no': 'RCE-00729',
            'student_name': 'A. Bandaranayake',
            'total': 1500,
            'paid_at': '2026-12-15T05:14:00+00:00',
            'cancelled': false,
            'kinds': ['class_fee']
          },
        ],
        'attendance': {'percent': 79.8, 'came': 138, 'absent': 35, 'held': 29},
        'fee_due': {
          'count': 32,
          'people': 28,
          'students': [
            {'id': 4, 'name': 'A. Dissanayake', 'card_number': 'SA004'}
          ],
        },
        'unpaid_admissions': 2,
        'sms': {'approved': true, 'balance': 1399},
        'birthdays': [
          {'id': 31, 'name': 'B. Dias', 'card_number': 'SA031'}
        ],
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  ClassCategory category(String name, List<ClassSchedule> schedules,
          {int startMonth = 1, int endMonth = 12}) =>
      ClassCategory(
        name: name,
        feeType: FeeType.monthly,
        startMonth: DateTime(2026, startMonth),
        endMonth: DateTime(2026, endMonth),
        schedules: schedules,
        feeOptions: const [],
      );

  test("today's classes: right weekday and month, sorted by time", () {
    // 14 Dec 2026 is a Monday
    final monday = DateTime(2026, 12, 14, 9);
    final classes = [
      TutorClass(clientUuid: 'a', name: 'Grade 10 Maths', categories: [
        category('Theory', const [
          ClassSchedule(dayOfWeek: 1, startTime: '16:00', endTime: '18:00'),
          ClassSchedule(dayOfWeek: 3, startTime: '16:00', endTime: '18:00'),
        ]),
        category('Revision', const [
          ClassSchedule(dayOfWeek: 1, startTime: '08:00', endTime: '10:00')
        ]),
      ]),
      // Ended in November: not today
      TutorClass(clientUuid: 'b', name: 'Grade 11 Maths', categories: [
        category(
            'Theory',
            const [
              ClassSchedule(dayOfWeek: 1, startTime: '12:00', endTime: '14:00')
            ],
            endMonth: 11),
      ]),
    ];

    final today = todaysClasses(classes, monday);

    expect(
        today
            .map((t) =>
                '${t.tutorClass.name} ${t.category.name} ${t.schedule.startTime}')
            .toList(),
        [
          'Grade 10 Maths Revision 08:00',
          'Grade 10 Maths Theory 16:00',
        ]);
  });

  group('dashboard numbers', () {
    late DashApi api;
    late DashboardRepositoryImpl repo;

    setUp(() {
      api = DashApi();
      repo = DashboardRepositoryImpl(remote: DashboardRemoteDataSource(api), local: DashboardLocalDataSource(MemoryCache()));
    });

    test('online: the web numbers', () async {
      final d = await GetDashboard(repo)();
      expect(d.offline, isFalse);
      expect(d.money.month, 88900);
      expect(d.money.profit, 63511);
      expect(d.money.monthLabel, 'December');
      expect(d.months.length, 2);
      expect(d.today.single.present, 3);
      expect(d.today.single.state, 'live');
      expect(d.feeDuePeople, 28);
      expect(d.feeDueStudents.single.cardNumber, 'SA004');
      expect(d.attendancePercent, 79.8);
      expect(d.birthdays.single.name, 'B. Dias');
      expect(d.latest.single.kinds, ['class_fee']);
      expect(d.unpaidAdmissions, 2);
      expect(d.smsApproved, isTrue);
      expect(d.smsBalance, 1399);
    });

    test('offline: the last copy, marked offline', () async {
      await repo.get();
      api.offline = true;
      final d = await repo.get();
      expect(d.offline, isTrue);
      expect(d.money.month, 88900);
    });

    test('offline before the first copy: connect once', () async {
      api.offline = true;
      expect(
          repo.get,
          throwsA(isA<Failure>()
              .having((f) => f.type, 'type', FailureType.network)));
    });
  });
}
