import 'package:get_it/get_it.dart';

import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/attendance/data/attendance_repository_impl.dart';
import '../../features/attendance/domain/attendance.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/dashboard/data/dashboard_repository_impl.dart';
import '../../features/dashboard/domain/dashboard.dart';
import '../../features/reports/data/reports_repository_impl.dart';
import '../../features/reports/domain/class_report.dart';
import '../../features/fees/data/fees_repository_impl.dart';
import '../../features/fees/domain/fees.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/entities/session.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_cubit.dart';
import '../../features/auth/presentation/bloc/login_cubit.dart';
import '../../features/cards/data/card_replace_repository_impl.dart';
import '../../features/cards/domain/card_replace.dart';
import '../../features/classes/data/datasources/class_local_data_source.dart';
import '../../features/classes/data/datasources/class_remote_data_source.dart';
import '../../features/classes/data/repositories/class_repository_impl.dart';
import '../../features/classes/domain/repositories/class_repository.dart';
import '../../features/classes/domain/usecases/class_usecases.dart';
import '../../features/classes/presentation/bloc/classes_cubit.dart';
import '../../features/enrollments/data/datasources/enrollment_data_sources.dart';
import '../../features/enrollments/data/repositories/enrollment_repository_impl.dart';
import '../../features/enrollments/domain/repositories/enrollment_repository.dart';
import '../../features/enrollments/domain/usecases/enrollment_usecases.dart';
import '../../features/intro/presentation/bloc/intro_cubit.dart';
import '../../features/payments/data/datasources/payment_local_data_source.dart';
import '../../features/payments/data/datasources/payment_remote_data_source.dart';
import '../../features/payments/data/repositories/payment_repository_impl.dart';
import '../../features/payments/domain/repositories/payment_repository.dart';
import '../../features/payments/domain/usecases/payment_usecases.dart';
import '../../features/schedule/data/schedule_repository_impl.dart';
import '../../features/schedule/domain/schedule.dart';
import '../../features/students/data/datasources/student_local_data_source.dart';
import '../../features/students/data/datasources/student_remote_data_source.dart';
import '../../features/students/data/repositories/student_repository_impl.dart';
import '../../features/students/domain/repositories/student_repository.dart';
import '../../features/students/domain/usecases/student_usecases.dart';
import '../../features/students/presentation/bloc/students_cubit.dart';
import '../network/api_client.dart';
import '../storage/app_preferences.dart';
import '../storage/local_cache.dart';
import '../storage/token_storage.dart';

final sl = GetIt.instance;

/// Wires the layers together: core -> data -> domain -> presentation.
void initDependencies() {
  // Core
  sl.registerLazySingleton(() => TokenStorage());
  sl.registerLazySingleton(() => ApiClient(tokenStorage: sl()));
  sl.registerLazySingleton(() => AppPreferences());
  sl.registerLazySingleton(() => LocalCache());

  // Intro (welcome slides)
  sl.registerLazySingleton(() => IntroCubit(sl()));

  // Auth: data
  sl.registerLazySingleton(() => AuthRemoteDataSource(sl()));
  sl.registerLazySingleton(() => AuthLocalDataSource(sl()));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remote: sl(), local: sl()),
  );

  // Auth: domain
  sl.registerLazySingleton(() => RequestOtp(sl()));
  sl.registerLazySingleton(() => VerifyOtp(sl()));
  sl.registerLazySingleton(() => GetCurrentSession(sl()));
  sl.registerLazySingleton(() => GetSavedSession(sl()));
  sl.registerLazySingleton(() => IsLoggedIn(sl()));
  sl.registerLazySingleton(() => Register(sl()));
  sl.registerLazySingleton(() => UpdateProfile(sl()));
  sl.registerLazySingleton(() => SetPhoto(sl()));
  sl.registerLazySingleton(() => SetLogo(sl()));
  sl.registerLazySingleton(() => SendEmailCode(sl()));
  sl.registerLazySingleton(() => VerifyEmail(sl()));
  sl.registerLazySingleton(() => RequestSmsSender(sl()));
  sl.registerLazySingleton(() => RequestAccountDeletion(sl()));
  sl.registerLazySingleton(() => UploadSmsReceipt(sl()));
  sl.registerLazySingleton(() => ReadNotice(sl()));
  sl.registerLazySingleton(() => SaveSettings(sl()));
  sl.registerLazySingleton(() => Logout(sl()));
  sl.registerLazySingleton(() => ClearLocalSession(sl()));

  // Auth: presentation
  sl.registerLazySingleton(
    () => AuthCubit(
      isLoggedIn: sl(),
      getSavedSession: sl(),
      getCurrentSession: sl(),
      logout: sl(),
      clearLocalSession: sl(),
    ),
  );
  sl.registerFactory(() => LoginCubit(requestOtp: sl(), verifyOtp: sl()));

  // Classes
  sl.registerLazySingleton(() => ClassRemoteDataSource(sl()));
  sl.registerLazySingleton(() => ClassLocalDataSource(sl()));
  sl.registerLazySingleton<ClassRepository>(
    () => ClassRepositoryImpl(remote: sl(), local: sl()),
  );
  sl.registerLazySingleton(() => GetClasses(sl()));
  sl.registerLazySingleton(() => CreateClass(sl()));
  sl.registerLazySingleton(() => SyncPendingClasses(sl()));
  sl.registerLazySingleton(() => GetCategoryTypes(sl()));
  sl.registerLazySingleton(() => AddCategoryType(sl()));
  sl.registerLazySingleton(() => RemoveCategoryType(sl()));
  sl.registerFactory(() => ClassesCubit(getClasses: sl(), syncPending: sl()));

  // Students
  sl.registerLazySingleton(() => StudentRemoteDataSource(sl()));
  sl.registerLazySingleton(() => StudentLocalDataSource(sl()));
  sl.registerLazySingleton<StudentRepository>(
    () => StudentRepositoryImpl(remote: sl(), local: sl()),
  );
  sl.registerLazySingleton(() => GetStudents(sl()));
  sl.registerLazySingleton(() => AddStudent(sl()));
  sl.registerLazySingleton(() => SyncPendingStudents(sl()));
  sl.registerLazySingleton(() => ReplaceCard(sl()));
  sl.registerLazySingleton(() => SetStudentActive(sl()));
  sl.registerFactory(() => StudentsCubit(getStudents: sl(), syncPending: sl()));

  // Admissions and receipts
  sl.registerLazySingleton(() => PaymentRemoteDataSource(sl()));
  sl.registerLazySingleton(() => PaymentLocalDataSource(sl(), sl()));
  sl.registerLazySingleton<PaymentRepository>(
    () => PaymentRepositoryImpl(
      remote: sl(),
      local: sl(),
      tutorName: () => sl<AuthCubit>().state.session?.tenant.name,
    ),
  );
  sl.registerLazySingleton(() => GetAdmissions(sl()));
  sl.registerLazySingleton(() => SaveAdmission(sl()));
  sl.registerLazySingleton(() => GetStudentAdmissions(sl()));
  sl.registerLazySingleton(() => GetUnpaidAdmissions(sl()));
  sl.registerLazySingleton(() => PayAdmissions(sl()));
  sl.registerLazySingleton(() => SyncPendingReceipts(sl()));

  // Replace card (reason + fee)
  sl.registerLazySingleton<CardReplaceRepository>(() => CardReplaceRepositoryImpl(sl()));
  sl.registerLazySingleton(() => FindStudentByCard(sl()));
  sl.registerLazySingleton(() => ReplaceCardWithReason(sl()));

  // Schedule (class days)
  sl.registerLazySingleton<ScheduleRepository>(() => ScheduleRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetClassDays(sl()));
  sl.registerLazySingleton(() => ChangeClassDay(sl()));
  sl.registerLazySingleton(() => CancelClassDay(sl()));
  sl.registerLazySingleton(() => RestoreClassDay(sl()));
  sl.registerLazySingleton(() => AddClassDay(sl()));

  // QR attendance (works offline with the phone's copies)
  sl.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(
      api: sl(),
      cache: sl(),
      students: sl(),
      classes: sl(),
      enrollments: sl(),
      settings: () => sl<AuthCubit>().state.session?.tenant.settings ?? const TutorSettings(),
    ),
  );
  sl.registerLazySingleton(() => ScanCard(sl()));
  sl.registerLazySingleton(() => MarkAttendance(sl()));
  sl.registerLazySingleton(() => SyncPendingAttendance(sl()));

  // Class fees (offline: the phone's copy + OFF receipts)
  sl.registerLazySingleton<FeesRepository>(
    () => FeesRepositoryImpl(
      api: sl(),
      cache: sl(),
      payments: sl(),
      tutorName: () => sl<AuthCubit>().state.session?.tenant.name,
    ),
  );
  sl.registerLazySingleton(() => GetStudentFees(sl()));
  sl.registerLazySingleton(() => PayClassFees(sl()));
  sl.registerLazySingleton(() => SyncPendingFees(sl()));

  // Dashboard numbers (offline: the last copy)
  sl.registerLazySingleton<DashboardRepository>(() => DashboardRepositoryImpl(api: sl(), cache: sl()));
  sl.registerLazySingleton(() => GetDashboard(sl()));

  // Reports (class attendance & fees; offline: the last copies)
  sl.registerLazySingleton<ReportsRepository>(() => ReportsRepositoryImpl(api: sl(), cache: sl()));
  sl.registerLazySingleton(() => GetClassReport(sl()));

  // Students in classes
  sl.registerLazySingleton(() => EnrollmentRemoteDataSource(sl()));
  sl.registerLazySingleton(() => EnrollmentLocalDataSource(sl()));
  sl.registerLazySingleton<EnrollmentRepository>(() => EnrollmentRepositoryImpl(remote: sl(), local: sl()));
  sl.registerLazySingleton(() => EnrollStudent(sl()));
  sl.registerLazySingleton(() => GetStudentEnrollments(sl()));
  sl.registerLazySingleton(() => SyncPendingEnrollments(sl()));

  // A logged-in call answered 401 -> back to login
  sl<ApiClient>().onUnauthorized = sl<AuthCubit>().sessionExpired;
}
