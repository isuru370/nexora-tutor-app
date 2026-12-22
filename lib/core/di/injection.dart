import 'package:get_it/get_it.dart';

import 'package:nexora_tutor/features/reminders/domain/usecases/reminder_usecases.dart';
import 'package:nexora_tutor/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nexora_tutor/features/reminders/data/repositories/reminder_repository_impl.dart';
import 'package:nexora_tutor/features/reminders/data/datasources/reminder_settings.dart';
import 'package:nexora_tutor/features/reminders/data/datasources/reminder_notifications.dart';
import 'package:nexora_tutor/features/intro/data/datasources/intro_local_data_source.dart';
import 'package:nexora_tutor/features/intro/data/repositories/intro_repository_impl.dart';
import 'package:nexora_tutor/features/intro/domain/repositories/intro_repository.dart';
import 'package:nexora_tutor/features/intro/domain/usecases/intro_usecases.dart';
import 'package:nexora_tutor/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:nexora_tutor/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:nexora_tutor/features/profile/domain/repositories/profile_repository.dart';
import 'package:nexora_tutor/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nexora_tutor/features/sms_sender/data/datasources/sms_sender_remote_data_source.dart';
import 'package:nexora_tutor/features/sms_sender/data/repositories/sms_sender_repository_impl.dart';
import 'package:nexora_tutor/features/sms_sender/domain/repositories/sms_sender_repository.dart';
import 'package:nexora_tutor/features/sms_sender/domain/usecases/sms_sender_usecases.dart';
import 'package:nexora_tutor/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:nexora_tutor/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:nexora_tutor/features/settings/domain/repositories/settings_repository.dart';
import 'package:nexora_tutor/features/settings/domain/usecases/settings_usecases.dart';
import 'package:nexora_tutor/features/cards/data/datasources/card_replace_remote_data_source.dart';
import 'package:nexora_tutor/features/schedule/data/datasources/schedule_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_remote_data_source.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_local_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/datasources/attendance_remote_data_source.dart';
import 'package:nexora_tutor/features/attendance/data/repositories/attendance_repository_impl.dart';
import 'package:nexora_tutor/features/attendance/domain/repositories/attendance_repository.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:nexora_tutor/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:nexora_tutor/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:nexora_tutor/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:nexora_tutor/features/reports/data/repositories/reports_repository_impl.dart';
import 'package:nexora_tutor/features/reports/domain/repositories/reports_repository.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_local_data_source.dart';
import 'package:nexora_tutor/features/fees/data/datasources/fees_remote_data_source.dart';
import 'package:nexora_tutor/features/fees/data/repositories/fees_repository_impl.dart';
import 'package:nexora_tutor/features/fees/domain/repositories/fees_repository.dart';
import 'package:nexora_tutor/features/fees/domain/usecases/fees_usecases.dart';
import 'package:nexora_tutor/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/repositories/auth_repository.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/login_cubit.dart';
import 'package:nexora_tutor/features/cards/data/repositories/card_replace_repository_impl.dart';
import 'package:nexora_tutor/features/cards/domain/repositories/card_replace_repository.dart';
import 'package:nexora_tutor/features/cards/domain/usecases/card_replace_usecases.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_local_data_source.dart';
import 'package:nexora_tutor/features/classes/data/datasources/class_remote_data_source.dart';
import 'package:nexora_tutor/features/classes/data/repositories/class_repository_impl.dart';
import 'package:nexora_tutor/features/classes/domain/repositories/class_repository.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/enrollments/data/datasources/enrollment_data_sources.dart';
import 'package:nexora_tutor/features/enrollments/data/repositories/enrollment_repository_impl.dart';
import 'package:nexora_tutor/features/enrollments/domain/repositories/enrollment_repository.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/intro/presentation/bloc/intro_cubit.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_local_data_source.dart';
import 'package:nexora_tutor/features/payments/data/datasources/payment_remote_data_source.dart';
import 'package:nexora_tutor/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:nexora_tutor/features/payments/domain/repositories/payment_repository.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';
import 'package:nexora_tutor/features/schedule/data/repositories/schedule_repository_impl.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_usecases.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_local_data_source.dart';
import 'package:nexora_tutor/features/students/data/datasources/student_remote_data_source.dart';
import 'package:nexora_tutor/features/students/data/repositories/student_repository_impl.dart';
import 'package:nexora_tutor/features/students/domain/repositories/student_repository.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/storage/app_preferences.dart';
import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/core/storage/token_storage.dart';

final sl = GetIt.instance;

/// Wires the layers together: core -> data -> domain -> presentation.
void initDependencies() {
  // Core
  sl.registerLazySingleton(() => TokenStorage());
  sl.registerLazySingleton(() => ApiClient(tokenStorage: sl()));
  sl.registerLazySingleton(() => AppPreferences());
  sl.registerLazySingleton(() => LocalCache());

  // Intro (welcome slides)
  sl.registerLazySingleton<IntroRepository>(() => IntroRepositoryImpl(IntroLocalDataSource(sl())));
  sl.registerLazySingleton(() => IsIntroSeen(sl()));
  sl.registerLazySingleton(() => FinishIntro(sl()));
  sl.registerLazySingleton(() => IntroCubit(isSeen: sl(), finishIntro: sl()));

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
  sl.registerLazySingleton(() => ReadNotice(sl()));
  sl.registerLazySingleton(() => Logout(sl()));
  sl.registerLazySingleton(() => ClearLocalSession(sl()));

  // Profile (photo, logo, email, delete my account)
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(remote: ProfileRemoteDataSource(sl()), local: sl()),
  );
  sl.registerLazySingleton(() => UpdateProfile(sl()));
  sl.registerLazySingleton(() => SetPhoto(sl()));
  sl.registerLazySingleton(() => SetLogo(sl()));
  sl.registerLazySingleton(() => SendEmailCode(sl()));
  sl.registerLazySingleton(() => VerifyEmail(sl()));
  sl.registerLazySingleton(() => RequestAccountDeletion(sl()));

  // SMS sender ID
  sl.registerLazySingleton<SmsSenderRepository>(
    () => SmsSenderRepositoryImpl(remote: SmsSenderRemoteDataSource(sl()), local: sl()),
  );
  sl.registerLazySingleton(() => RequestSmsSender(sl()));
  sl.registerLazySingleton(() => UploadSmsReceipt(sl()));
  sl.registerLazySingleton(() => GetSmsBalance(sl()));
  sl.registerLazySingleton(() => TopUpSms(sl()));

  // Settings
  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(remote: SettingsRemoteDataSource(sl()), local: sl()),
  );
  sl.registerLazySingleton(() => SaveSettings(sl()));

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
  sl.registerLazySingleton(() => UpdateClass(sl()));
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
  sl.registerLazySingleton(() => UpdateStudent(sl()));
  sl.registerLazySingleton(() => GetStudentHistory(sl()));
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
  sl.registerLazySingleton<CardReplaceRepository>(() => CardReplaceRepositoryImpl(CardReplaceRemoteDataSource(sl())));
  sl.registerLazySingleton(() => FindStudentByCard(sl()));
  sl.registerLazySingleton(() => ReplaceCardWithReason(sl()));

  // Schedule (class days)
  sl.registerLazySingleton<ScheduleRepository>(() => ScheduleRepositoryImpl(ScheduleRemoteDataSource(sl())));
  sl.registerLazySingleton(() => GetClassDays(sl()));
  sl.registerLazySingleton(() => ChangeClassDay(sl()));
  sl.registerLazySingleton(() => CancelClassDay(sl()));
  sl.registerLazySingleton(() => RestoreClassDay(sl()));
  sl.registerLazySingleton(() => AddClassDay(sl()));

  // QR attendance (works offline with the phone's copies)
  sl.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(
      remote: AttendanceRemoteDataSource(sl()),
      local: AttendanceLocalDataSource(sl()),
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
      remote: FeesRemoteDataSource(sl()),
      local: FeesLocalDataSource(sl()),
      payments: sl(),
      tutorName: () => sl<AuthCubit>().state.session?.tenant.name,
    ),
  );
  sl.registerLazySingleton(() => GetStudentFees(sl()));
  sl.registerLazySingleton(() => PayClassFees(sl()));
  sl.registerLazySingleton(() => SyncPendingFees(sl()));

  // Dashboard numbers (offline: the last copy)
  sl.registerLazySingleton<DashboardRepository>(() => DashboardRepositoryImpl(remote: DashboardRemoteDataSource(sl()), local: DashboardLocalDataSource(sl())));
  sl.registerLazySingleton(() => GetDashboard(sl()));

  // Reports (class attendance & fees; offline: the last copies)
  sl.registerLazySingleton<ReportsRepository>(() => ReportsRepositoryImpl(remote: ReportsRemoteDataSource(sl()), local: ReportsLocalDataSource(sl())));
  sl.registerLazySingleton(() => GetWebReportUrl(sl()));
  sl.registerLazySingleton(() => GetReportFile(sl()));
  sl.registerLazySingleton(() => GetClassReport(sl()));
  sl.registerLazySingleton(() => GetDayAttendance(sl()));
  sl.registerLazySingleton(() => GetClassAttendance(sl()));
  sl.registerLazySingleton(() => GetDayCollection(sl()));
  sl.registerLazySingleton(() => GetFeeSummary(sl()));
  sl.registerLazySingleton(() => GetMonthlyProfit(sl()));
  sl.registerLazySingleton(() => SaveExpense(sl()));
  sl.registerLazySingleton(() => DeleteExpense(sl()));

  // Reminders (7:00 AM on class days, this phone)
  sl.registerLazySingleton(() => ReminderNotifications());
  sl.registerLazySingleton(() => ReminderSettings());
  sl.registerLazySingleton<ReminderRepository>(() => ReminderRepositoryImpl(notifications: sl(), settings: sl()));
  sl.registerLazySingleton(() => PlanClassReminders(sl(), sl()));
  sl.registerLazySingleton(() => SetClassReminders(sl(), sl()));
  sl.registerLazySingleton(() => GetClassRemindersOn(sl()));

  // Students in classes
  sl.registerLazySingleton(() => EnrollmentRemoteDataSource(sl()));
  sl.registerLazySingleton(() => EnrollmentLocalDataSource(sl()));
  sl.registerLazySingleton<EnrollmentRepository>(() => EnrollmentRepositoryImpl(remote: sl(), local: sl()));
  sl.registerLazySingleton(() => EnrollStudent(sl()));
  sl.registerLazySingleton(() => GetStudentEnrollments(sl()));
  sl.registerLazySingleton(() => ChangeEnrollmentFee(sl()));
  sl.registerLazySingleton(() => SyncPendingEnrollments(sl()));

  // A logged-in call answered 401 -> back to login
  sl<ApiClient>().onUnauthorized = sl<AuthCubit>().sessionExpired;
}
