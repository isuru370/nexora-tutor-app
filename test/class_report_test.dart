import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_remote_data_source.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/class_report_pdf.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/reports_page.dart';

import 'attendance_test.dart' show MemoryCache;

class ReportApi implements ApiClient {
  bool offline = false;
  final paths = <String>[];

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (offline) throw ApiException('No internet');
    paths.add(path);
    return {
      'data': {
        'class_name': 'Acc 2028 AL',
        'category_id': 12,
        'category_name': 'Theory',
        'month': '2027-01',
        'month_label': 'January 2027',
        'monthly': true,
        'days': [
          {'date': '2027-01-02', 'label': '2 Jan', 'weekday': 'Sat'},
          {'date': '2027-01-09', 'label': '9 Jan', 'weekday': 'Sat'},
          {'date': '2027-01-16', 'label': '16 Jan', 'weekday': 'Sat'},
        ],
        'rows': [
          {'student_id': 1, 'card': 'ST001', 'name': 'A. Perera', 'new': true, 'marks': [null, true, false], 'came': 1, 'absent': 1, 'percent': 50, 'status': 'paid', 'paid': 2600, 'paid_on': '05 Jan', 'alert': false},
          {'student_id': 2, 'card': 'ST002', 'name': 'B. Silva', 'new': false, 'marks': [true, true, false], 'came': 2, 'absent': 1, 'percent': 66.7, 'status': 'unpaid', 'paid': 0, 'paid_on': null, 'alert': true},
          {'student_id': 3, 'card': 'ST003', 'name': 'C. Fernando', 'new': false, 'marks': [false, true, false], 'came': 1, 'absent': 2, 'percent': 33.3, 'status': 'free', 'paid': 0, 'paid_on': null, 'alert': false},
        ],
        'came': 4,
        'absent': 4,
        'percent': 50,
        'counts': {'paid': 1, 'unpaid': 1, 'free': 1},
        'alerts': 1,
        'collected': 2600,
        'months': [
          {'value': '2027-01', 'label': 'January 2027'},
        ],
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ReportApi api;
  late ReportsRepositoryImpl repo;

  setUp(() {
    api = ReportApi();
    repo = ReportsRepositoryImpl(remote: ReportsRemoteDataSource(api), local: ReportsLocalDataSource(MemoryCache()));
  });

  test('class sheet from the server', () async {
    final r = await GetClassReport(repo)(12, '2027-01');
    expect(api.paths.single, '/reports/class?category=12&month=2027-01');
    expect(r.title, 'Acc 2028 AL · Theory');
    expect(r.days.map((d) => d.label), ['2 Jan', '9 Jan', '16 Jan']);
    expect(r.rows.first.isNew, isTrue);
    expect(r.rows.first.marks, [null, true, false]);
    expect(r.rows[1].status, ReportStatus.unpaid);
    expect(r.rows[1].alert, isTrue);
    expect(r.rows[2].status, ReportStatus.free);
    expect(r.counts[ReportStatus.paid], 1);
    expect(r.collected, 2600);
    expect(r.offline, isFalse);
  });

  test('offline: the copy of that class and month only', () async {
    await repo.classMonth(12, '2027-01');
    api.offline = true;
    final r = await repo.classMonth(12, '2027-01');
    expect(r.offline, isTrue);
    expect(r.rows.length, 3);
    expect(() => repo.classMonth(12, '2026-12'), throwsA(isA<Failure>().having((f) => f.type, 'type', FailureType.network)));
  });

  test('the PDF is made', () async {
    final r = await repo.classMonth(12, '2027-01');
    final bytes = await buildClassReportPdf(r, tutor: 'Success Academy', now: DateTime(2027, 1, 20));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });

  test('attendance only and fees only PDFs are made too', () async {
    final r = await repo.classMonth(12, '2027-01');
    for (final part in [ClassSheet.attendance, ClassSheet.fees]) {
      final bytes = await buildClassReportPdf(r, tutor: 'Success Academy', now: DateTime(2027, 1, 20), part: part);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    }
    expect(classSheetTitle(ClassSheet.fees), 'Class fees');
  });

  testWidgets('reports menu: the class sheet first, quick reports, web reports in groups', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReportsPage()));
    expect(find.text('Class attendance & fees'), findsOneWidget);
    // The quick phone reports next
    expect(find.text('QUICK · NEEDS INTERNET'), findsOneWidget);
    expect(find.text('Daily attendance'), findsOneWidget);
    expect(find.text('Daily collection'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('MONEY'), 200);
    expect(find.text('ATTENDANCE'), findsOneWidget);
    expect(find.text('MONEY'), findsOneWidget);
    expect(find.text('Monthly income'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('STUDENTS'), 200);
    expect(find.text('STUDENTS'), findsOneWidget);
  });
}
