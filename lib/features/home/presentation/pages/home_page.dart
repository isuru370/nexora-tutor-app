import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/reminders/domain/usecases/reminder_usecases.dart';
import 'package:nexora_tutor/features/enrollments/presentation/pages/add_to_class_page.dart';
import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/find_student_button.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_picker_page.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/sync/auto_sync.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:nexora_tutor/features/attendance/presentation/pages/attendance_page.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/fees/domain/usecases/fees_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/cards/presentation/pages/replace_card_page.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/classes/presentation/pages/class_form_page.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_form_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/students_view.dart';
import 'package:nexora_tutor/features/dashboard/presentation/pages/dashboard_view.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/admissions_page.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/unpaid_admissions_page.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/profile_page.dart';
import 'package:nexora_tutor/features/reports/presentation/pages/reports_page.dart';
import 'package:nexora_tutor/features/schedule/presentation/pages/schedule_page.dart';
import 'package:nexora_tutor/features/settings/presentation/pages/settings_page.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_sender_page.dart';
import 'package:nexora_tutor/features/home/presentation/widgets/app_drawer.dart';
import 'package:nexora_tutor/features/home/presentation/widgets/home_classes_tab.dart';
import 'package:nexora_tutor/features/home/presentation/widgets/home_banners.dart';

/// Home after login: Classes and Students (switched from the side drawer).
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.session, this.isOffline = false});

  final Session session;

  /// Running from the session saved on the phone (no internet)
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ClassesCubit>()..load()),
        BlocProvider(create: (_) => sl<StudentsCubit>()..load()),
      ],
      child: Builder(
        builder: (context) => AutoSync(
          // Internet back / app opened: send offline saves, refresh the login
          onSync: () async {
            // Latest session: notices, card stock, sender ID
            await context.read<AuthCubit>().refresh();
            if (!context.mounted) return;
            await context.read<ClassesCubit>().syncIfNeeded();
            if (context.mounted) await context.read<StudentsCubit>().syncIfNeeded();
            // Receipts after students (an offline student must be on the server first)
            try {
              await sl<SyncPendingReceipts>()();
              await sl<SyncPendingEnrollments>()();
              // Attendance marked without internet (after students + classes)
              await sl<SyncPendingAttendance>()();
              // Class fees paid offline (after attendance: per class days need it)
              await sl<SyncPendingFees>()();
              await sl<PlanClassReminders>()(); // 7:00 AM notifications (at most once an hour)
            } on Failure catch (_) {
              // tried again next time; nothing is lost
            }
          },
          child: _HomeShell(session: session, isOffline: isOffline),
        ),
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({required this.session, required this.isOffline});

  final Session session;
  final bool isOffline;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (_tab) {
          1 => 'Classes',
          2 => 'Students',
          _ => 'Dashboard',
        }),
        actions: const [FindStudentButton()],
      ),
      drawer: AppDrawer(
        session: widget.session,
        selected: _tab,
        onSelect: (tab) => setState(() => _tab = tab),
        onProfile: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ProfilePage(session: widget.session)),
        ),
        onUnpaid: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const UnpaidAdmissionsPage())),
        onReports: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ReportsPage())),
        onSchedule: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SchedulePage())),
        onAttendance: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AttendancePage())),
        onClassFees: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentPickerPage(title: 'Class fees', open: (s) => ClassFeesPage(student: s)))),
        onAddToClass: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentPickerPage(title: 'Add to class', open: (s) => AddToClassPage(student: s)))),
        onReplaceCard: () async {
          final students = context.read<StudentsCubit>();
          final updated = await Navigator.push<Student>(
            context,
            MaterialPageRoute(builder: (_) => const ReplaceCardPage()),
          );
          if (updated != null) {
            students.updated(updated);
            // The new card left the stock
            if (context.mounted) context.read<AuthCubit>().refresh();
          }
        },
        onSettings: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
        ),
        onAdmissions: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const AdmissionsPage()),
        ),
        onSmsSender: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
        ),
        onLogout: () => _confirmLogout(context),
      ),
      // Dashboard has its own buttons
      floatingActionButton: _tab == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _tab == 1 ? _newClass(context) : _newStudent(context),
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              icon: Icon(_tab == 1 ? Icons.add : Icons.person_add_alt_1),
              label: Text(_tab == 1 ? 'New class' : 'New student'),
            ),
      body: Column(
        children: [
          if (widget.isOffline)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: OfflineBanner(),
            ),
          // Warnings / messages from Nexora (until OK is pressed)
          for (final notice in widget.session.notices)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: HomeNoticeBanner(notice: notice, canClose: !widget.isOffline),
            ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                DashboardView(
                  session: widget.session,
                  onNewClass: () => _newClass(context),
                  onNewStudent: () => _newStudent(context),
                  onOpenClasses: () => setState(() => _tab = 1),
                  onOpenStudents: () => setState(() => _tab = 2),
                  onOpenSchedule: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SchedulePage())),
                  onAttendance: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const AttendancePage())),
                  onClassFees: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentPickerPage(title: 'Class fees', open: (s) => ClassFeesPage(student: s)))),
                  onUnpaid: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const UnpaidAdmissionsPage())),
                  banners: [
                    // SMS sender ID until it is approved
                    if (widget.session.user.isOwner && widget.session.tenant.smsSenderStatus != 'approved' && !widget.isOffline)
                      HomeSenderBanner(tenant: widget.session.tenant),
                    if (widget.session.user.needsEmailCheck && !widget.isOffline)
                      HomeEmailBanner(email: widget.session.user.email!),
                  ],
                ),
                HomeClassesTab(session: widget.session),
                const StudentsView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _newClass(BuildContext context) async {
    final cubit = context.read<ClassesCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final saved = await Navigator.push<TutorClass>(
      context,
      MaterialPageRoute(builder: (_) => ClassFormPage(subject: widget.session.tenant.subject)),
    );
    if (saved == null) return;

    cubit.added(saved);
    messenger.showSnackBar(SnackBar(
      content: Text(saved.isSynced
          ? '${saved.name} saved. All class days are ready.'
          : '${saved.name} saved on this phone. It will be sent when you are online.'),
    ));
  }

  /// The form stays open after each save (admissions popup, then the next student)
  Future<void> _newStudent(BuildContext context) async {
    final cubit = context.read<StudentsCubit>();
    final auth = context.read<AuthCubit>();

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StudentFormPage(
          grades: cubit.state.grades,
          existing: cubit.state.students,
          onSaved: (saved) {
            cubit.added(saved);
            // One card less in stock
            if (saved.isSynced) auth.refresh();
          },
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need a new SMS code to log in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (yes == true && context.mounted) {
      await context.read<AuthCubit>().logout();
    }
  }
}

/// "You are offline" strip with a retry button.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.navyLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.navyMid, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You are offline. Your work is saved on this phone.',
              style: TextStyle(color: AppColors.navy),
            ),
          ),
          TextButton(
            onPressed: () {
              context.read<AuthCubit>().refresh();
              context.read<ClassesCubit>().load();
              context.read<StudentsCubit>().load();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
