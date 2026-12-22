import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:nexora_tutor/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:nexora_tutor/features/dashboard/presentation/pages/dashboard_view.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';

import 'attendance_test.dart' show MemoryCache;
import 'dashboard_test.dart' show DashApi;
import 'phone_reports_test.dart' show FakeReports;

class _Fake {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GetClasses extends _Fake implements GetClasses {}

class _SyncClasses extends _Fake implements SyncPendingClasses {}

class _GetStudents extends _Fake implements GetStudents {}

class _SyncStudents extends _Fake implements SyncPendingStudents {}

class _IsLoggedIn extends _Fake implements IsLoggedIn {}

class _Saved extends _Fake implements GetSavedSession {}

class _Current extends _Fake implements GetCurrentSession {}

class _Logout extends _Fake implements Logout {}

class _Clear extends _Fake implements ClearLocalSession {}

const _session = Session(
  stage: TutorStage.ready,
  user: SessionUser(id: 1, name: 'Sampath Perera', mobile: '94703001874', role: 'owner'),
  tenant: SessionTenant(id: 7, name: 'Success Academy', plan: 'standard', smsBalance: 0),
);

void main() {
  testWidgets('dashboard with the server numbers fits on a phone (no overflow)', (tester) async {
    await sl.reset();
    sl.registerLazySingleton(() => GetFeeSummary(FakeReports()));
    sl.registerLazySingleton(() => GetDashboard(DashboardRepositoryImpl(remote: DashboardRemoteDataSource(DashApi()), local: DashboardLocalDataSource(MemoryCache()))));
    tester.view.physicalSize = const Size(390 * 3, 2600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ClassesCubit(getClasses: _GetClasses(), syncPending: _SyncClasses())),
        BlocProvider(create: (_) => StudentsCubit(getStudents: _GetStudents(), syncPending: _SyncStudents())),
        BlocProvider(
          create: (_) => AuthCubit(
            isLoggedIn: _IsLoggedIn(),
            getSavedSession: _Saved(),
            getCurrentSession: _Current(),
            logout: _Logout(),
            clearLocalSession: _Clear(),
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DashboardView(
            session: _session,
            onNewClass: () {},
            onNewStudent: () {},
            onOpenClasses: () {},
            onOpenStudents: () {},
            onAttendance: () async {},
            onClassFees: () async {},
            onUnpaid: () async {},
            onOpenSchedule: () async {},
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Money · December'), findsOneWidget);
    expect(find.text('Rs. 88,900'), findsWidgets);
    expect(find.text('3/7 present'), findsOneWidget);
    expect(find.text('Present, not paid'), findsOneWidget);
    expect(find.text('A. Dissanayake'), findsOneWidget);
    expect(find.text('2 admissions not paid'), findsOneWidget);
    expect(find.text('Birthday today 🎉'), findsOneWidget);
    expect(find.text('Latest receipts'), findsOneWidget);
    expect(find.text('SMS left'), findsOneWidget);
    expect(find.text('1,399'), findsOneWidget);
    expect(find.text('Top up →'), findsOneWidget);
    await sl.reset();
  });
}
