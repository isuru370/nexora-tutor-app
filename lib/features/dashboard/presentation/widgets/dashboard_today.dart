import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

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

/// Today's class day from the server: time, state, present / in class
class DashServerTodayTile extends StatelessWidget {
  const DashServerTodayTile({super.key, required this.item, required this.isLast});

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

/// Timeline row: time on the left, class card on the right.
class DashTodayTile extends StatelessWidget {
  const DashTodayTile({super.key, required this.item, required this.isLast, required this.now});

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

class DashEmpty extends StatelessWidget {
  const DashEmpty({super.key, required this.icon, required this.message});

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
