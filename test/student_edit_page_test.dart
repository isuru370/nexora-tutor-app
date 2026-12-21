import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/classes/data/repositories/class_repository_impl.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/enrollments/data/repositories/enrollment_repository_impl.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/repositories/student_repository_impl.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_detail_page.dart';

import 'classes_test.dart' as classes;
import 'enrollments_test.dart' as enrollments;
import 'students_test.dart' show FakeRemote, FakeLocal, draft;

void main() {
  testWidgets('Edit on the student page: change the name, Save, the page shows it', (tester) async {
    final remote = FakeRemote();
    final repo = StudentRepositoryImpl(remote: remote, local: FakeLocal());
    final student = await AddStudent(repo)(draft());
    await sl.reset();
    sl.registerLazySingleton(() => UpdateStudent(repo));
    sl.registerLazySingleton(() => GetStudentHistory(repo));
    sl.registerLazySingleton(
        () => GetStudentEnrollments(EnrollmentRepositoryImpl(remote: enrollments.FakeRemote(), local: enrollments.FakeLocal())));
    sl.registerLazySingleton(() => GetClasses(ClassRepositoryImpl(remote: classes.FakeRemote(), local: classes.FakeLocal())));

    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: StudentDetailPage(student: student)));
    await tester.pumpAndSettle();
    expect(find.text('Attendance & payments'), findsOneWidget);
    expect(find.text('40%'), findsWidgets);
    expect(find.text('Present 2 · Absent 3 · 5 class days'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('edit-student')));
    await tester.pumpAndSettle();
    expect(find.text('Edit student'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byKey(const Key('name')), 'A. B. Silva');
    await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-student')));
    await tester.pumpAndSettle();

    expect(find.text('Student'), findsOneWidget);
    expect(find.text('A. B. Silva'), findsWidgets);
    expect(remote.sentBodies.last['initial_name'], 'A. B. Silva');
    expect(student.isSynced, isTrue);
  });
}
