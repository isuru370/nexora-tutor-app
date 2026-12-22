import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_fees.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_sms.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_balance_page.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/classes/presentation/bloc/classes_cubit.dart';
import 'package:nexora_tutor/features/students/presentation/bloc/students_cubit.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/card_stock_banner.dart';
import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';
import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';
import 'package:nexora_tutor/features/dashboard/domain/usecases/dashboard_usecases.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_hero.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_money.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_today.dart';
import 'package:nexora_tutor/features/dashboard/presentation/widgets/dashboard_attendance.dart';

/// The tutor's dashboard (first screen after login), like the web one.
///
/// Hero, quick buttons, money this month, the last 6 months, today's classes
/// (with who came), attendance, who came but did not pay, birthdays and the
/// latest receipts. Offline: the phone's last copy of the numbers.
class DashboardView extends StatefulWidget {
  const DashboardView({
    super.key,
    required this.session,
    required this.onNewClass,
    required this.onNewStudent,
    required this.onOpenClasses,
    required this.onOpenStudents,
    this.onOpenSchedule,
    this.onAttendance,
    this.onClassFees,
    this.onUnpaid,
    this.banners = const [],
  });

  final Session session;
  final VoidCallback onNewClass;
  final VoidCallback onNewStudent;
  final VoidCallback onOpenClasses;
  final VoidCallback onOpenStudents;

  /// "Schedule" next to today's classes
  final Future<void> Function()? onOpenSchedule;

  /// Scan QR cards
  final Future<void> Function()? onAttendance;

  /// Pay class fees (scan / search the student)
  final Future<void> Function()? onClassFees;

  /// Admissions not paid
  final Future<void> Function()? onUnpaid;

  /// Sender ID / email strips from the home screen
  final List<Widget> banners;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  DashboardData? _data;
  String? _error;
  /// Pull to refresh: the class fees card loads again
  int _refreshes = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await sl<GetDashboard>()();
      if (mounted) setState(() => (_data = d, _error = null));
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    }
  }

  /// Open a page, then fresh numbers
  Future<void> _go(Future<void> Function()? open) async {
    if (open == null) return;
    await open();
    await _load();
  }

  Future<void> _pay(DashPerson p) async {
    final student = context.read<StudentsCubit>().state.students.where((s) => s.id == p.id).firstOrNull;
    if (student == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${p.name} is not on this phone yet. Pull to refresh.')));
      return;
    }
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: student, pickUnpaid: true)));
    await _load();
  }

  Future<void> _topUp() async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SmsBalancePage()));
    // Back: the balance may have changed
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final classes = context.watch<ClassesCubit>().state;
    final students = context.watch<StudentsCubit>().state;
    final now = DateTime.now();
    final today = todaysClasses(classes.classes, now);
    final waiting = classes.pendingCount + students.pendingCount;
    final d = _data;
    // Today's list from the server has who came; offline the phone's copy
    final serverToday = d != null && !d.offline;

    return RefreshIndicator(
      color: AppColors.cyan,
      onRefresh: () async {
        setState(() => _refreshes++);
        await Future.wait([context.read<ClassesCubit>().load(), context.read<StudentsCubit>().load(), _load()]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          DashHero(
            session: widget.session,
            now: now,
            classes: classes.classes.length,
            students: students.students.length,
            todayCount: serverToday ? d.todayCount : today.length,
            onOpenClasses: widget.onOpenClasses,
            onOpenStudents: widget.onOpenStudents,
          ),
          if (waiting > 0) ...[
            const SizedBox(height: 10),
            DashPill(icon: Icons.cloud_upload_outlined, text: '$waiting saved on this phone · sent when online'),
          ],
          const SizedBox(height: 14),

          for (final banner in widget.banners) ...[banner, const SizedBox(height: 10)],

          // Quick actions
          Row(children: [
            if (widget.onAttendance != null)
              DashAction(icon: Icons.qr_code_scanner_rounded, label: 'Scan attendance', onTap: () => _go(widget.onAttendance), primary: true),
            if (widget.onAttendance != null && widget.onClassFees != null) const SizedBox(width: 12),
            if (widget.onClassFees != null) DashAction(icon: Icons.payments_outlined, label: 'Class fees', onTap: () => _go(widget.onClassFees)),
          ]),
          const SizedBox(height: 12),
          Row(
            children: [
              DashAction(icon: Icons.person_add_alt_1_rounded, label: 'New student', onTap: widget.onNewStudent),
              const SizedBox(width: 12),
              DashAction(icon: Icons.add_rounded, label: 'New class', onTap: widget.onNewClass),
            ],
          ),

          // Money
          if (d != null) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: Text('Money · ${d.money.monthLabel}', style: text.titleMedium)),
                if (d.offline)
                  Text('as at ${_clock(d.at)}', style: const TextStyle(color: AppColors.warning, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 10),
            Row(children: [
              DashMoneyCard(label: 'Income', value: d.money.month, color: AppColors.success, icon: Icons.south_west_rounded),
              const SizedBox(width: 10),
              DashMoneyCard(label: 'Expenses', value: d.money.expenses, color: AppColors.danger, icon: Icons.north_east_rounded),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              DashMoneyCard(
                label: 'Profit',
                value: d.money.profit,
                color: d.money.profit < 0 ? AppColors.danger : AppColors.navy,
                icon: Icons.trending_up_rounded,
              ),
              const SizedBox(width: 10),
              DashMoneyCard(label: 'Income today', value: d.money.today, color: AppColors.cyanDark, icon: Icons.today_outlined),
            ]),
            if (d.months.isNotEmpty) ...[
              const SizedBox(height: 10),
              DashMonthsChart(months: d.months),
            ],
          ] else if (_error != null) ...[
            const SizedBox(height: 16),
            DashPill(icon: Icons.cloud_off, text: _error!),
          ],

          // Class fees of a month: to come / collected / due, each class
          const SizedBox(height: 24),
          DashFeeSummary(key: ValueKey('fees-$_refreshes')),
          const SizedBox(height: 24),

          // Today
          Row(
            children: [
              Expanded(child: Text("Today's classes", style: text.titleMedium)),
              if (widget.onOpenSchedule != null)
                TextButton(onPressed: () => _go(widget.onOpenSchedule), child: const Text('Schedule →'))
              else
                Text(_weekday(now), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          if (serverToday) ...[
            if (d.today.isEmpty)
              const DashEmpty(icon: Icons.free_breakfast_outlined, message: 'No classes today.')
            else
              for (var i = 0; i < d.today.length; i++) DashServerTodayTile(item: d.today[i], isLast: i == d.today.length - 1),
          ] else if (today.isEmpty)
            const DashEmpty(icon: Icons.free_breakfast_outlined, message: 'No classes today.')
          else
            for (var i = 0; i < today.length; i++) DashTodayTile(item: today[i], isLast: i == today.length - 1, now: now),

          if (d != null) ...[
            if (d.smsApproved) ...[
              const SizedBox(height: 16),
              DashSmsCard(
                balance: d.smsBalance,
                onTopUp: widget.session.user.isOwner ? _topUp : null,
              ),
            ],
            const SizedBox(height: 16),
            DashAttendanceCard(data: d),
            const SizedBox(height: 12),
            DashNotPaidCard(data: d, onPay: _pay),
            if (d.unpaidAdmissions > 0 && widget.onUnpaid != null) ...[
              const SizedBox(height: 12),
              DashTappable(
                icon: Icons.badge_outlined,
                color: AppColors.warning,
                title: '${d.unpaidAdmissions} admission${d.unpaidAdmissions == 1 ? '' : 's'} not paid',
                subtitle: 'Students who joined and have not paid the admission',
                onTap: () => _go(widget.onUnpaid),
              ),
            ],
            if (d.birthdays.isNotEmpty) ...[
              const SizedBox(height: 12),
              DashTappable(
                icon: Icons.cake_outlined,
                color: Colors.pink,
                title: 'Birthday today 🎉',
                subtitle: d.birthdays.map((b) => '${b.name} (${b.cardNumber})').join(', '),
              ),
            ],
            if (d.latest.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Latest receipts', style: text.titleMedium),
              const SizedBox(height: 10),
              DashLatestReceipts(list: d.latest),
            ],
          ],
          const SizedBox(height: 24),

          // ID cards
          const CardStockBanner(),
        ],
      ),
    );
  }
}

String _clock(DateTime t) => DateFormat('d MMM, h:mm a').format(t);

String _weekday(DateTime d) =>
    const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];

