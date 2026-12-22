import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/data/repositories/class_repository_impl.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/features/reports/domain/repositories/reports_repository.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_fees.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/class_attendance_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/class_report_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/day_attendance_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/day_collection_page.dart';

import 'classes_test.dart' as classes;

/// The server's answers (same shape as PhoneReportsTest on the server)
final dayJson = <String, dynamic>{
  'date': '2027-01-16',
  'date_label': 'Saturday, 16 January 2027',
  'classes': [
    {
      'class_name': 'Grade 11 Maths', 'category_name': 'Theory', 'start_time': '08:00', 'end_time': '10:00', 'hall': 'Hall A',
      'total': 2, 'present': 1, 'absent': 1, 'percent': 50,
      'present_students': [{'id': 1, 'name': 'A. Silva', 'card_number': 'ST001', 'time': '08:15'}],
      'absent_students': [{'id': 2, 'name': 'B. Perera', 'card_number': 'ST002'}],
    },
  ],
};
final rangeJson = <String, dynamic>{
  'class_name': 'Grade 11 Maths', 'category_name': 'Theory', 'from': '2027-01-01', 'to': '2027-01-31', 'days': 3, 'average': 50,
  'students': [
    {'id': 1, 'name': 'A. Silva', 'card_number': 'ST001', 'held': 3, 'present': 2, 'absent': 1, 'percent': 66.7},
    {'id': 2, 'name': 'B. Perera', 'card_number': 'ST002', 'held': 3, 'present': 1, 'absent': 2, 'percent': 33.3},
  ],
};
final moneyJson = <String, dynamic>{
  'date': '2027-01-01', 'date_label': 'Friday, 1 January 2027', 'total': 2500, 'count': 2, 'class_fees': 2000,
  'admissions': 500, 'cards': 0, 'institute': 400, 'by_method': {'cash': 2000, 'bank_transfer': 500},
  'receipts': [
    {'receipt_no': 'R-000002', 'time': '10:30', 'student': {'id': 2, 'name': 'B. Perera', 'card_number': 'ST002'},
     'total': 500, 'payment_method': 'bank_transfer', 'cancelled': false, 'items': [{'description': 'Admission', 'amount': 500}]},
    {'receipt_no': 'R-000001', 'time': '09:00', 'student': {'id': 1, 'name': 'A. Silva', 'card_number': 'ST001'},
     'total': 2000, 'payment_method': 'cash', 'cancelled': false,
     'items': [{'description': 'Grade 11 Maths · Theory · January 2027', 'amount': 2000}]},
  ],
};

final feesJson = <String, dynamic>{
  'month': '2027-01', 'month_label': 'January 2027', 'expected': 7800, 'collected': 2600, 'due': 5200, 'students': 4,
  'classes': [
    {'category_id': 1, 'class_id': 5, 'name': 'Acc 2028 AL · Theory', 'monthly': true, 'students': 4, 'free': 1,
     'paid_students': 1, 'expected': 7800, 'collected': 2600, 'due': 5200},
    {'category_id': 2, 'class_id': 6, 'name': 'Grade 6 Maths · Theory', 'monthly': true, 'students': 2, 'free': 0,
     'paid_students': 2, 'expected': 3000, 'collected': 3000, 'due': 0},
  ],
};

class FakeReports implements ReportsRepository {
  bool offline = false;
  final asked = <String>[];

  void _check() {
    if (offline) throw const Failure('No internet', type: FailureType.network);
  }

  @override
  Future<DayAttendance> dayAttendance(DateTime date) async {
    _check();
    asked.add('day $date');
    return DayAttendance.fromJson(dayJson);
  }

  @override
  Future<ClassAttendance> classAttendance(int categoryId, DateTime from, DateTime to) async {
    _check();
    asked.add('class $categoryId $from $to');
    return ClassAttendance.fromJson(rangeJson);
  }

  @override
  Future<DayCollection> dayCollection(DateTime date) async {
    _check();
    asked.add('money $date');
    return DayCollection.fromJson(moneyJson);
  }

  FeeSummary? fees;

  @override
  Future<FeeSummary> feeSummary(String month) async {
    _check();
    asked.add('fees $month');
    return fees ?? FeeSummary.fromJson(feesJson);
  }

  @override
  Future<ClassReport> classMonth(int categoryId, String month) => throw UnimplementedError();

  @override
  Future<String> webReportUrl(String path) => throw UnimplementedError();

  @override
  Future<ReportFile> reportFile(String page, String format, {required String fallbackName}) => throw UnimplementedError();
}

void main() {
  late FakeReports repo;

  setUp(() async {
    repo = FakeReports();
    await sl.reset();
    sl
      ..registerLazySingleton(() => GetDayAttendance(repo))
      ..registerLazySingleton(() => GetClassAttendance(repo))
      ..registerLazySingleton(() => GetDayCollection(repo));
  });

  test('models read the server answers', () {
    final day = DayAttendance.fromJson(dayJson);
    expect((day.total, day.present, day.absent), (2, 1, 1));
    expect(day.classes.single.percent, 50);
    expect(day.classes.single.presentStudents.single.time, '08:15');
    final range = ClassAttendance.fromJson(rangeJson);
    expect(range.rows.first.student.name, 'A. Silva');
    expect(range.rows.last.absent, 2);
    final money = DayCollection.fromJson(moneyJson);
    expect(money.byMethod, {'cash': 2000.0, 'bank_transfer': 500.0});
    expect(money.receipts.first.items.single, 'Admission');
  });

  test('class attendance: the range is checked', () async {
    final get = GetClassAttendance(repo);
    await expectLater(get(1, DateTime(2027, 2), DateTime(2027, 1)), throwsA(isA<Failure>()));
    await expectLater(get(1, DateTime(2025), DateTime(2027)), throwsA(isA<Failure>()));
    expect((await get(1, DateTime(2027), DateTime(2027, 1, 31))).days, 3);
  });

  testWidgets('daily attendance: counts, tap Absent to see the names, offline note', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const DayAttendancePage()));
    await tester.pumpAndSettle();
    expect(find.text('Grade 11 Maths · Theory'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('B. Perera'), findsNothing);
    await tester.tap(find.byKey(const Key('show-absent')));
    await tester.pumpAndSettle();
    expect(find.text('B. Perera'), findsOneWidget);
    await tester.tap(find.byKey(const Key('show-present')));
    await tester.pumpAndSettle();
    expect(find.text('A. Silva'), findsOneWidget);
    expect(find.text('08:15'), findsOneWidget);

    repo.offline = true;
    await tester.tap(find.byKey(const Key('day-prev')));
    await tester.pumpAndSettle();
    expect(find.text('Connect to the internet to see this report.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('daily collection: total, your share, receipts', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const DayCollectionPage()));
    await tester.pumpAndSettle();
    expect(find.text('Rs. 2,500.00'), findsOneWidget);
    expect(find.text('Rs. 2,100.00'), findsOneWidget); // your share
    expect(find.text('Cash Rs. 2,000.00'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('A. Silva'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('class attendance: opened from the menu (no home screen around it), most present first', (tester) async {
    final maths = TutorClass(id: 5, clientUuid: 'c5', name: 'Grade 11 Maths', categories: [
      ClassCategory(id: 1, name: 'Theory', feeType: FeeType.monthly, startMonth: DateTime(2027), endMonth: DateTime(2027), schedules: const [], feeOptions: const []),
    ]);
    final classRepo = ClassRepositoryImpl(remote: classes.FakeRemote()..offline = true, local: classes.FakeLocal()..cache = [maths]);
    sl.registerLazySingleton(() => GetClasses(classRepo));

    // No ClassesCubit provider: like a page opened from the side menu
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const ClassAttendancePage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(repo.asked.last, startsWith('class 1 '));
    final silva = tester.getTopLeft(find.text('A. Silva')).dy;
    final perera = tester.getTopLeft(find.text('B. Perera')).dy;
    expect(silva, lessThan(perera));
    expect(find.text('67%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('range-lastMonth')));
    await tester.pumpAndSettle();
    expect(repo.asked.length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the blue "Class attendance & fees" opens from the menu without a crash', (tester) async {
    final classRepo = ClassRepositoryImpl(remote: classes.FakeRemote()..offline = true, local: classes.FakeLocal());
    sl.registerLazySingleton(() => GetClasses(classRepo));
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const ClassReportPage()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('No classes yet.'), findsOneWidget);
  });

  testWidgets('dashboard class fees: totals, each class, change the month, offline note', (tester) async {
    sl.registerLazySingleton(() => GetFeeSummary(repo));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: SingleChildScrollView(child: DashFeeSummary())),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Rs. 7,800'), findsOneWidget);
    expect(find.text('Rs. 2,600'), findsOneWidget);
    expect(find.text('Rs. 5,200'), findsOneWidget);
    expect(find.text('33% collected · 4 students in classes'), findsOneWidget);
    expect(find.text('Due Rs. 5,200'), findsOneWidget);
    expect(find.text('All paid'), findsOneWidget);
    expect(find.text('Rs. 2,600 of 7,800 · 1/3 paid · 1 free'), findsOneWidget);
    final now = DateTime.now();
    expect(repo.asked.last, 'fees ${now.year}-${now.month.toString().padLeft(2, '0')}');

    await tester.tap(find.byKey(const Key('fees-prev')));
    await tester.pumpAndSettle();
    final prev = DateTime(now.year, now.month - 1);
    expect(repo.asked.last, 'fees ${prev.year}-${prev.month.toString().padLeft(2, '0')}');

    repo.offline = true;
    await tester.tap(find.byKey(const Key('fees-next')));
    await tester.pumpAndSettle();
    expect(find.text('Connect to the internet to see class fees.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
