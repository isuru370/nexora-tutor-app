import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/data/repositories/class_repository_impl.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/enrollments/data/repositories/enrollment_repository_impl.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/student_classes_section.dart';

import 'classes_test.dart' as classes;
import 'enrollments_test.dart' as enrollments;

void main() {
  testWidgets('student page classes: Change -> Free card -> Save, the list shows Free card', (tester) async {
    const student = Student(
        id: 7, clientUuid: 'stu-7', cardNumber: 'ST001', initialName: 'S. Perera', gender: Gender.male, guardianMobile: '94771234567');
    const normal = FeeOption(id: 11, name: 'Normal', amount: 2000, isDefault: true);
    final theory = ClassCategory(
      id: 1, name: 'Theory', feeType: FeeType.monthly, startMonth: DateTime(2027), endMonth: DateTime(2027, 3),
      schedules: const [], feeOptions: const [normal, FeeOption(id: 12, name: 'Half', amount: 1000)],
    );
    final maths = TutorClass(id: 5, clientUuid: 'c5', name: 'Grade 11 Maths', categories: [theory]);

    final enrollRemote = enrollments.FakeRemote();
    final enrollRepo = EnrollmentRepositoryImpl(remote: enrollRemote, local: enrollments.FakeLocal());
    final classLocal = classes.FakeLocal()..cache = [maths];
    final classRepo = ClassRepositoryImpl(remote: classes.FakeRemote()..offline = true, local: classLocal);
    await EnrollStudent(enrollRepo)(student: student, tutorClass: maths, category: theory, feeOption: normal, freeCard: false);

    await sl.reset();
    sl
      ..registerLazySingleton(() => GetStudentEnrollments(enrollRepo))
      ..registerLazySingleton(() => GetClasses(classRepo))
      ..registerLazySingleton(() => ChangeEnrollmentFee(enrollRepo));

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: Padding(padding: EdgeInsets.all(16), child: StudentClassesSection(student: student))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Grade 11 Maths · Theory'), findsOneWidget);
    expect(find.text('Normal · Rs. 2,000.00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('change-fee-1')));
    await tester.pumpAndSettle();
    expect(find.text('Change the fee'), findsOneWidget);
    expect(find.text('Half'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('free-card')));
    await tester.pumpAndSettle();
    expect(find.text('Half'), findsNothing); // no options with a free card
    await tester.tap(find.byKey(const Key('save-fee')));
    await tester.pumpAndSettle();

    expect(enrollRemote.feeChanges.single, (1, null, true));
    expect(find.text('Grade 11 Maths: Free card from today.'), findsOneWidget);
  });
}
