import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/auth_image.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../classes/domain/entities/tutor_class.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../students/presentation/bloc/students_cubit.dart';
import '../../../students/presentation/widgets/card_stock_banner.dart';

/// The tutor's dashboard (first screen after login).
///
/// Today's classes, how many classes / students, ID cards, quick buttons.
/// Works offline: numbers come from what is saved on the phone.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.session,
    required this.onNewClass,
    required this.onNewStudent,
    required this.onOpenClasses,
    required this.onOpenStudents,
    this.onOpenSchedule,
    this.onAttendance,
    this.banners = const [],
  });

  final Session session;
  final VoidCallback onNewClass;
  final VoidCallback onNewStudent;
  final VoidCallback onOpenClasses;
  final VoidCallback onOpenStudents;

  /// "See all" next to today's classes
  final VoidCallback? onOpenSchedule;

  /// Scan QR cards
  final VoidCallback? onAttendance;

  /// Sender ID / email strips from the home screen
  final List<Widget> banners;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final classes = context.watch<ClassesCubit>().state;
    final students = context.watch<StudentsCubit>().state;
    final now = DateTime.now();
    final today = todaysClasses(classes.classes, now);
    final waiting = classes.pendingCount + students.pendingCount;

    return RefreshIndicator(
      color: AppColors.cyan,
      onRefresh: () async {
        await Future.wait([context.read<ClassesCubit>().load(), context.read<StudentsCubit>().load()]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _Hero(
            session: session,
            now: now,
            classes: classes.classes.length,
            students: students.students.length,
            todayCount: today.length,
            onOpenClasses: onOpenClasses,
            onOpenStudents: onOpenStudents,
          ),
          if (waiting > 0) ...[
            const SizedBox(height: 10),
            _Pill(
              icon: Icons.cloud_upload_outlined,
              text: '$waiting saved on this phone · sent when online',
            ),
          ],
          const SizedBox(height: 14),

          for (final banner in banners) ...[banner, const SizedBox(height: 10)],

          // Quick actions
          if (onAttendance != null) ...[
            Row(children: [
              _Action(icon: Icons.qr_code_scanner_rounded, label: 'Scan attendance', onTap: onAttendance!, primary: true),
            ]),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              _Action(icon: Icons.person_add_alt_1_rounded, label: 'New student', onTap: onNewStudent, primary: onAttendance == null),
              const SizedBox(width: 12),
              _Action(icon: Icons.add_rounded, label: 'New class', onTap: onNewClass),
            ],
          ),
          const SizedBox(height: 24),

          // Today
          Row(
            children: [
              Expanded(child: Text("Today's classes", style: text.titleMedium)),
              if (onOpenSchedule != null)
                TextButton(onPressed: onOpenSchedule, child: const Text('Schedule →'))
              else
                Text(_weekday(now), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          if (today.isEmpty)
            const _Empty(icon: Icons.free_breakfast_outlined, message: 'No classes today.')
          else
            for (var i = 0; i < today.length; i++) _TodayTile(item: today[i], isLast: i == today.length - 1, now: now),
          const SizedBox(height: 24),

          // ID cards
          const CardStockBanner(),
        ],
      ),
    );
  }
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
