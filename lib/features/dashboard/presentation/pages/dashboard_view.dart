import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/auth_image.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../classes/domain/entities/tutor_class.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../students/presentation/bloc/students_cubit.dart';
import '../../../students/presentation/widgets/card_stock_banner.dart';
import '../../../fees/presentation/pages/class_fees_page.dart';
import '../../domain/dashboard.dart';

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
        await Future.wait([context.read<ClassesCubit>().load(), context.read<StudentsCubit>().load(), _load()]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _Hero(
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
            _Pill(icon: Icons.cloud_upload_outlined, text: '$waiting saved on this phone · sent when online'),
          ],
          const SizedBox(height: 14),

          for (final banner in widget.banners) ...[banner, const SizedBox(height: 10)],

          // Quick actions
          Row(children: [
            if (widget.onAttendance != null)
              _Action(icon: Icons.qr_code_scanner_rounded, label: 'Scan attendance', onTap: () => _go(widget.onAttendance), primary: true),
            if (widget.onAttendance != null && widget.onClassFees != null) const SizedBox(width: 12),
            if (widget.onClassFees != null) _Action(icon: Icons.payments_outlined, label: 'Class fees', onTap: () => _go(widget.onClassFees)),
          ]),
          const SizedBox(height: 12),
          Row(
            children: [
              _Action(icon: Icons.person_add_alt_1_rounded, label: 'New student', onTap: widget.onNewStudent),
              const SizedBox(width: 12),
              _Action(icon: Icons.add_rounded, label: 'New class', onTap: widget.onNewClass),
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
              _MoneyCard(label: 'Income', value: d.money.month, color: AppColors.success, icon: Icons.south_west_rounded),
              const SizedBox(width: 10),
              _MoneyCard(label: 'Expenses', value: d.money.expenses, color: AppColors.danger, icon: Icons.north_east_rounded),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _MoneyCard(
                label: 'Profit',
                value: d.money.profit,
                color: d.money.profit < 0 ? AppColors.danger : AppColors.navy,
                icon: Icons.trending_up_rounded,
              ),
              const SizedBox(width: 10),
              _MoneyCard(label: 'Income today', value: d.money.today, color: AppColors.cyanDark, icon: Icons.today_outlined),
            ]),
            if (d.months.isNotEmpty) ...[
              const SizedBox(height: 10),
              _MonthsChart(months: d.months),
            ],
          ] else if (_error != null) ...[
            const SizedBox(height: 16),
            _Pill(icon: Icons.cloud_off, text: _error!),
          ],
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
              const _Empty(icon: Icons.free_breakfast_outlined, message: 'No classes today.')
            else
              for (var i = 0; i < d.today.length; i++) _ServerTodayTile(item: d.today[i], isLast: i == d.today.length - 1),
          ] else if (today.isEmpty)
            const _Empty(icon: Icons.free_breakfast_outlined, message: 'No classes today.')
          else
            for (var i = 0; i < today.length; i++) _TodayTile(item: today[i], isLast: i == today.length - 1, now: now),

          if (d != null) ...[
            const SizedBox(height: 16),
            _AttendanceCard(data: d),
            const SizedBox(height: 12),
            _NotPaidCard(data: d, onPay: _pay),
            if (d.unpaidAdmissions > 0 && widget.onUnpaid != null) ...[
              const SizedBox(height: 12),
              _Tappable(
                icon: Icons.badge_outlined,
                color: AppColors.warning,
                title: '${d.unpaidAdmissions} admission${d.unpaidAdmissions == 1 ? '' : 's'} not paid',
                subtitle: 'Students who joined and have not paid the admission',
                onTap: () => _go(widget.onUnpaid),
              ),
            ],
            if (d.birthdays.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Tappable(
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
              _LatestReceipts(list: d.latest),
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

final _rs = NumberFormat('#,##0');
String _money(double v) => 'Rs. ${_rs.format(v)}';
String _clock(DateTime t) => DateFormat('d MMM, h:mm a').format(t);

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.label, required this.value, required this.color, required this.icon});

  final String label;
  final double value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, size: 15, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(_money(value), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.3)),
              ),
            ],
          ),
        ),
      );
}

/// Income (cyan) and expenses (red) for the last 6 months
class _MonthsChart extends StatelessWidget {
  const _MonthsChart({required this.months});

  final List<DashMonth> months;

  @override
  Widget build(BuildContext context) {
    final top = months.fold<double>(1, (m, x) => [m, x.income, x.expenses].reduce((a, b) => a > b ? a : b));
    Widget bar(double v, Color c) => Container(
          width: 10,
          height: 4 + 96 * (v / top),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('Last 6 months', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy))),
            _legend(AppColors.cyan, 'Income'),
            const SizedBox(width: 10),
            _legend(AppColors.danger.withValues(alpha: 0.7), 'Expenses'),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 104,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final m in months)
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    bar(m.income, AppColors.cyan),
                    const SizedBox(width: 3),
                    bar(m.expenses, AppColors.danger.withValues(alpha: 0.7)),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final m in months) Text(m.label, style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _legend(Color c, String t) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ]);
}

/// Today's class day from the server: time, state, present / in class
class _ServerTodayTile extends StatelessWidget {
  const _ServerTodayTile({required this.item, required this.isLast});

  final DashClassDay item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final live = item.state == 'live';
    final (String chip, Color chipColor) = switch (item.state) {
      'live' => ('NOW', AppColors.cyan),
      'done' => ('DONE', AppColors.success),
      'cancelled' => ('CANCELLED', AppColors.danger),
      _ => ('LATER', AppColors.muted),
    };
    final fg = live ? Colors.white : AppColors.navy;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                Text(_time(item.startTime), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 13)),
                Text(_time(item.endTime), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: live ? AppColors.cyan : Colors.white,
                  border: Border.all(color: live ? AppColors.cyan : AppColors.border, width: 2.5),
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: AppColors.border)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: live ? AppColors.navy : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: live ? null : Border.all(color: AppColors.border),
                boxShadow: live ? AppColors.softShadow : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(item.className,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: fg,
                            decoration: item.state == 'cancelled' ? TextDecoration.lineThrough : null,
                          )),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: live ? AppColors.cyan : chipColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(chip,
                          style: TextStyle(color: live ? AppColors.navyDeep : chipColor, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    [item.categoryName, if ((item.hall ?? '').isNotEmpty) item.hall!].join(' · '),
                    style: TextStyle(color: live ? Colors.white70 : AppColors.muted),
                  ),
                  if (item.state != 'cancelled') ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      Icon(Icons.how_to_reg_outlined, size: 15, color: live ? AppColors.cyan : AppColors.success),
                      const SizedBox(width: 4),
                      Text('${item.present}/${item.enrolled} present',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: live ? Colors.white : AppColors.navyMid)),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Attendance this month: ring + numbers
class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final p = data.attendancePercent.clamp(0, 100) / 100;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(
                value: p.toDouble(),
                strokeWidth: 7,
                backgroundColor: AppColors.navyLight,
                color: p >= 0.75 ? AppColors.success : (p >= 0.5 ? AppColors.warning : AppColors.danger),
              ),
            ),
            Text('${data.attendancePercent.round()}%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Attendance · ${data.money.monthLabel}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 4),
            Text('${data.came} present · ${data.absent} absent', style: const TextStyle(color: AppColors.navyMid)),
            Text('${data.held} class days', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}

/// Came to a monthly class this month, this month not paid
class _NotPaidCard extends StatelessWidget {
  const _NotPaidCard({required this.data, required this.onPay});

  final DashboardData data;
  final void Function(DashPerson) onPay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('Present, not paid', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: (data.feeDuePeople > 0 ? AppColors.danger : AppColors.success).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${data.feeDuePeople}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: data.feeDuePeople > 0 ? AppColors.danger : AppColors.success)),
          ),
        ]),
        Text('${data.money.monthLabel} fee, monthly classes', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 6),
        if (data.feeDueStudents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('Everyone present has paid 🎉', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
          )
        else
          for (final s in data.feeDueStudents)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(right: 4),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(s.cardNumber),
              trailing: TextButton(onPressed: () => onPay(s), child: const Text('Pay →')),
            ),
        if (data.feeDuePeople > data.feeDueStudents.length)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('+ ${data.feeDuePeople - data.feeDueStudents.length} more (see Fee dues in Reports)',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
      ]),
    );
  }
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.icon, required this.color, required this.title, required this.subtitle, this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
              if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      );
}

class _LatestReceipts extends StatelessWidget {
  const _LatestReceipts({required this.list});

  final List<DashReceipt> list;

  static String _kind(List<String> kinds) => kinds
      .map((k) => switch (k) { 'class_fee' => 'Class fee', 'admission' => 'Admission', 'card_replace' => 'Card replace', _ => k })
      .join(' + ');

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              title: Text(list[i].studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text([
                list[i].receiptNo,
                _kind(list[i].kinds),
                if (list[i].paidAt != null) DateFormat('d MMM, h:mm a').format(list[i].paidAt!),
              ].where((x) => x.isNotEmpty).join(' · ')),
              trailing: Text(
                _money(list[i].total),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: list[i].cancelled ? AppColors.muted : AppColors.navy,
                  decoration: list[i].cancelled ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ]),
      );
}

String _weekday(DateTime d) =>
    const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];

String _greeting(DateTime d) => d.hour < 12
    ? 'Good morning'
    : d.hour < 17
        ? 'Good afternoon'
        : 'Good evening';

/// Navy gradient header: greeting, tutor, and the main numbers.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.session,
    required this.now,
    required this.classes,
    required this.students,
    required this.todayCount,
    required this.onOpenClasses,
    required this.onOpenStudents,
  });

  final Session session;
  final DateTime now;
  final int classes;
  final int students;
  final int todayCount;
  final VoidCallback onOpenClasses;
  final VoidCallback onOpenStudents;

  @override
  Widget build(BuildContext context) {
    final name = (session.user.name ?? '').trim();
    final initial = name.isEmpty ? 'T' : name[0].toUpperCase();

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Soft cyan glow in the corner
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [AppColors.cyan.withValues(alpha: 0.35), Colors.transparent]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_greeting(now), style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(
                              name.isEmpty ? 'Welcome' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                            ),
                            if ((session.tenant.name ?? '').isNotEmpty)
                              Text(
                                session.tenant.name!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.cyan, width: 2),
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AuthImage(
                          url: session.user.photoUrl,
                          placeholder: Center(
                            child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _HeroStat(value: classes, label: 'Classes', onTap: onOpenClasses),
                      _divider(),
                      _HeroStat(value: students, label: 'Students', onTap: onOpenStudents),
                      _divider(),
                      _HeroStat(value: todayCount, label: 'Today'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _divider() => Container(width: 1, height: 34, color: Colors.white.withValues(alpha: 0.15));
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label, this.onTap});

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Text('$value', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.primary = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : AppColors.navy;

    return Expanded(
      child: Material(
        color: primary ? AppColors.cyanDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: primary ? null : Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary ? Colors.white.withValues(alpha: 0.18) : AppColors.cyanLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: primary ? Colors.white : AppColors.cyanDark, size: 22),
                ),
                const SizedBox(height: 14),
                Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

/// One class time today.
class TodayItem {
  const TodayItem({required this.tutorClass, required this.category, required this.schedule});

  final TutorClass tutorClass;
  final ClassCategory category;
  final ClassSchedule schedule;
}

/// Class times on [day]: the category runs that month and meets that weekday.
List<TodayItem> todaysClasses(List<TutorClass> classes, DateTime day) {
  final month = DateTime(day.year, day.month);
  final items = <TodayItem>[
    for (final c in classes)
      for (final category in c.categories)
        if (!month.isBefore(DateTime(category.startMonth.year, category.startMonth.month)) &&
            !month.isAfter(DateTime(category.endMonth.year, category.endMonth.month)))
          for (final schedule in category.schedules)
            if (schedule.dayOfWeek == day.weekday) TodayItem(tutorClass: c, category: category, schedule: schedule),
  ];
  items.sort((a, b) => a.schedule.startTime.compareTo(b.schedule.startTime));
  return items;
}

String _time(String hhmm) {
  final parts = hhmm.split(':');
  final h = int.tryParse(parts.first) ?? 0;
  final m = parts.length > 1 ? parts[1].padLeft(2, '0').substring(0, 2) : '00';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$m ${h < 12 ? 'AM' : 'PM'}';
}

/// Timeline row: time on the left, class card on the right.
class _TodayTile extends StatelessWidget {
  const _TodayTile({required this.item, required this.isLast, required this.now});

  final TodayItem item;
  final bool isLast;
  final DateTime now;

  bool get _isNow {
    final hm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return item.schedule.startTime.compareTo(hm) <= 0 && item.schedule.endTime.compareTo(hm) > 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = item.schedule;
    final live = _isNow;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                Text(_time(s.startTime), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 13)),
                Text(_time(s.endTime), style: const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: live ? AppColors.cyan : Colors.white,
                  border: Border.all(color: live ? AppColors.cyan : AppColors.border, width: 2.5),
                ),
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: AppColors.border)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: live ? AppColors.navy : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: live ? null : Border.all(color: AppColors.border),
                boxShadow: live ? AppColors.softShadow : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.tutorClass.name,
                          style: TextStyle(fontWeight: FontWeight.w700, color: live ? Colors.white : AppColors.navy),
                        ),
                      ),
                      if (live)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.cyan, borderRadius: BorderRadius.circular(8)),
                          child: const Text('NOW', style: TextStyle(color: AppColors.navyDeep, fontSize: 10, fontWeight: FontWeight.w800)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [item.category.name, if (s.hall != null && s.hall!.isNotEmpty) s.hall!].join(' · '),
                    style: TextStyle(color: live ? Colors.white70 : AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.cyan, size: 28),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
