import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/sync/auto_sync.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/error/failure.dart';
import '../../../attendance/domain/attendance.dart';
import '../../../attendance/presentation/pages/attendance_page.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../fees/domain/fees.dart';
import '../../../fees/presentation/pages/class_fees_page.dart';
import '../../../auth/domain/usecases/auth_usecases.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../../cards/presentation/pages/replace_card_page.dart';
import '../../../classes/domain/entities/tutor_class.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../classes/presentation/pages/class_form_page.dart';
import '../../../classes/presentation/widgets/classes_list.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/bloc/students_cubit.dart';
import '../../../students/presentation/pages/student_form_page.dart';
import '../../../students/presentation/widgets/students_view.dart';
import '../../../profile/presentation/pages/email_verify_page.dart';
import '../../../dashboard/presentation/pages/dashboard_view.dart';
import '../../../enrollments/domain/usecases/enrollment_usecases.dart';
import '../../../payments/domain/usecases/payment_usecases.dart';
import '../../../payments/presentation/pages/admissions_page.dart';
import '../../../payments/presentation/pages/unpaid_admissions_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import '../../../schedule/presentation/pages/schedule_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../sms_sender/presentation/pages/sms_sender_page.dart';
import '../widgets/app_drawer.dart';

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
        onClassFees: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const FeeStudentPickerPage())),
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
              child: _NoticeBanner(notice: notice, canClose: !widget.isOffline),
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
                  onClassFees: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const FeeStudentPickerPage())),
                  onUnpaid: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const UnpaidAdmissionsPage())),
                  banners: [
                    // SMS sender ID until it is approved
                    if (widget.session.user.isOwner && widget.session.tenant.smsSenderStatus != 'approved' && !widget.isOffline)
                      _SenderBanner(tenant: widget.session.tenant),
                    if (widget.session.user.needsEmailCheck && !widget.isOffline)
                      _EmailBanner(email: widget.session.user.email!),
                  ],
                ),
                _ClassesTab(session: widget.session),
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

/// The classes list.
class _ClassesTab extends StatelessWidget {
  const _ClassesTab({required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: () => context.read<ClassesCubit>().load(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            sliver: SliverList.list(
              children: [
                Text('Your classes', style: text.titleMedium),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SliverPadding(
            // Room for the "New class" button
            padding: EdgeInsets.fromLTRB(20, 0, 20, 96),
            sliver: ClassesList(),
          ),
        ],
      ),
    );
  }
}

/// "Verify your email" strip.
/// A warning or message from Nexora, with an OK button that closes it.
class _NoticeBanner extends StatefulWidget {
  const _NoticeBanner({required this.notice, required this.canClose});

  final TutorNotice notice;
  final bool canClose;

  @override
  State<_NoticeBanner> createState() => _NoticeBannerState();
}

class _NoticeBannerState extends State<_NoticeBanner> {
  bool _closing = false;

  Future<void> _close() async {
    setState(() => _closing = true);
    try {
      final session = await sl<ReadNotice>()(widget.notice.id);
      if (mounted) context.read<AuthCubit>().profileSaved(session);
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final warning = widget.notice.isWarning;
    final color = warning ? Colors.orange.shade800 : AppColors.cyan;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning ? Icons.warning_amber_rounded : Icons.campaign_outlined, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  warning ? 'Warning from Nexora' : 'Message from Nexora',
                  style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(widget.notice.message, style: const TextStyle(color: AppColors.navy)),
              ],
            ),
          ),
          if (widget.canClose)
            TextButton(
              onPressed: _closing ? null : _close,
              child: _closing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('OK'),
            ),
        ],
      ),
    );
  }
}

/// "Send SMS in your class name" / "send the receipt" ... -> SMS sender page
class _SenderBanner extends StatelessWidget {
  const _SenderBanner({required this.tenant});

  final SessionTenant tenant;

  @override
  Widget build(BuildContext context) {
    final needsAction = tenant.smsSenderStatus == 'payment' || tenant.smsSenderStatus == 'rejected';

    return Material(
      color: (needsAction ? Colors.orange : AppColors.cyan).withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.sms_outlined, color: needsAction ? Colors.orange : AppColors.cyanDark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  senderStatusLabel(tenant),
                  style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailBanner extends StatelessWidget {
  const _EmailBanner({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.orange.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => EmailVerifyPage(email: email)),
        ),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.mark_email_unread_outlined, color: Colors.orange, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('Verify your email', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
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
