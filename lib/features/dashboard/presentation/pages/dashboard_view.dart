import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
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
    this.banners = const [],
  });

  final Session session;
  final VoidCallback onNewClass;
  final VoidCallback onNewStudent;
  final VoidCallback onOpenClasses;
  final VoidCallback onOpenStudents;

  /// Sender ID / email strips from the home screen
  final List<Widget> banners;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final classes = context.watch<ClassesCubit>().state;
    final students = context.watch<StudentsCubit>().state;
    final today = todaysClasses(classes.classes, DateTime.now());
    final waiting = classes.pendingCount + students.pendingCount;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([context.read<ClassesCubit>().load(), context.read<StudentsCubit>().load()]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Hello, ${session.user.name ?? ''}', style: text.headlineSmall),
          const SizedBox(height: 2),
          Text(
            session.tenant.name ?? 'Welcome to Nexora Tutor',
            style: text.bodyLarge?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 16),

          for (final banner in banners) ...[banner, const SizedBox(height: 10)],

          // Numbers
          Row(
            children: [
              _StatTile(
                icon: Icons.class_outlined,
                label: 'Classes',
                value: classes.classes.length,
                onTap: onOpenClasses,
              ),
              const SizedBox(width: 12),
              _StatTile(
                icon: Icons.groups_outlined,
                label: 'Students',
                value: students.students.length,
                onTap: onOpenStudents,
              ),
            ],
          ),
          if (waiting > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.muted),
                const SizedBox(width: 6),
                Text('$waiting saved on this phone, waiting for internet', style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ],
          const SizedBox(height: 16),

          // Quick buttons
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onNewStudent,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('New student'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onNewClass,
                  icon: const Icon(Icons.add),
                  label: const Text('New class'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Today
          Text("Today's classes", style: text.titleMedium),
          const SizedBox(height: 10),
          if (today.isEmpty)
            const _Empty('No classes today.')
          else
            for (final item in today) _TodayTile(item: item),
          const SizedBox(height: 20),

          // ID cards
          const CardStockBanner(),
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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final int value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.cyanLight, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: AppColors.cyanDark, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$value', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.navy)),
                    Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TodayTile extends StatelessWidget {
  const _TodayTile({required this.item});

  final TodayItem item;

  @override
  Widget build(BuildContext context) {
    final s = item.schedule;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(10)),
            child: Column(
              children: [
                Text(_time(s.startTime), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                Text(_time(s.endTime), style: const TextStyle(color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.tutorClass.name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                Text(
                  [item.category.name, if (s.hall != null && s.hall!.isNotEmpty) s.hall!].join(' · '),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
      child: Text(message, style: const TextStyle(color: AppColors.muted)),
    );
  }
}
