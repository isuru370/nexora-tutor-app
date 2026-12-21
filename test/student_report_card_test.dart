import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_report_card.dart';

import 'students_test.dart' show historyJson;

void main() {
  testWidgets('the report picture for a parent: one class, days, payments, no overflow', (tester) async {
    tester.view.physicalSize = const Size(420 * 2, 1400 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    const s = Student(clientUuid: 'u', cardNumber: 'SA016', initialName: 'H. Abeysekara', gender: Gender.female, grade: '11', guardianMobile: '94771234567');
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Material(child: Align(
        alignment: Alignment.topCenter,
        child: RepaintBoundary(
          key: const Key('c'),
          child: StudentReportCard(student: s, history: StudentHistory.fromJson(historyJson), className: 'Success Academy'),
        ),
      )),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('H. Abeysekara'), findsOneWidget);
    expect(find.text('Student report · January 2027'), findsOneWidget);
    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('Came 2 of 5 class days · Absent 3'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.byIcon(Icons.close_rounded), findsNWidgets(3));
    expect(find.text('Grade 11 Maths · January 2027'), findsOneWidget);
    // 420 wide on every phone
    expect(tester.getSize(find.byType(StudentReportCard)).width, StudentReportCard.width);
  });
}
