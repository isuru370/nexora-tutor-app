import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';

String _t(String hhmm) {
  final p = hhmm.split(':');
  final h = int.tryParse(p.first) ?? 0;
  final m = p.length > 1 ? p[1] : '00';
  return '${h % 12 == 0 ? 12 : h % 12}:$m ${h < 12 ? 'AM' : 'PM'}';
}

class ScheduleDayTile extends StatelessWidget {
  const ScheduleDayTile({super.key, required this.day, required this.onTap});

  final ClassDay day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cancelled = day.isCancelled;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cancelled ? AppColors.danger.withValues(alpha: 0.3) : AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 70,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: cancelled ? AppColors.navyLight : AppColors.navy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(_t(day.startTime),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cancelled ? AppColors.muted : Colors.white)),
                      Text(_t(day.endTime), style: TextStyle(fontSize: 11, color: cancelled ? AppColors.muted : Colors.white60)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.className,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cancelled ? AppColors.muted : AppColors.navy,
                          decoration: cancelled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      Text(
                        [day.categoryName, if ((day.hall ?? '').isNotEmpty) day.hall!].join(' · '),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (cancelled || day.isCompleted || day.isExtra || (day.note ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (cancelled) ScheduleTag(day.autoCancelled ? 'No attendance' : 'Cancelled', AppColors.danger),
                            if (day.isCompleted) const ScheduleTag('Completed', AppColors.success),
                            if (day.isExtra) const ScheduleTag('Extra day', AppColors.cyanDark),
                            if ((day.note ?? '').isNotEmpty && !day.autoCancelled) ScheduleTag(day.note!, AppColors.muted),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(day.editable ? Icons.more_vert : Icons.lock_outline, color: AppColors.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ScheduleTag extends StatelessWidget {
  const ScheduleTag(this.text, this.color, {super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
