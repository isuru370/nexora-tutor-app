import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_formats.dart';

/// What happened when a class was marked on this screen
class MarkOutcome {
  const MarkOutcome({required this.already, required this.offline, this.monthCount});

  final bool already;
  final bool offline;
  final int? monthCount;
}

/// One of today's classes: tap the strip to mark, this month's fee and attendance
class AttendanceClassBlock extends StatelessWidget {
  const AttendanceClassBlock({super.key, required this.klass, required this.outcome, required this.busy, required this.onMark});

  final ScanClass klass;
  final MarkOutcome? outcome;
  final bool busy;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final c = klass;

    final marked = outcome != null || c.alreadyMarked;
    final canMark = !marked && c.open && !busy;

    final (Color color, IconData icon, String status) = switch ((outcome, c)) {
      (MarkOutcome(already: false, offline: true), _) => (AppColors.warning, Icons.cloud_off, 'Attendance marked (sent later)'),
      (MarkOutcome(already: false), _) => (AppColors.success, Icons.check_circle, 'Attendance marked'),
      _ when marked => (AppColors.cyanDark, Icons.check_circle_outline, 'Already marked'),
      _ when !c.open => (AppColors.muted, Icons.schedule, 'Attendance not open now'),
      _ => (AppColors.navy, Icons.touch_app_outlined, 'Tap here to mark'),
    };

    final present = outcome?.monthCount ?? c.monthCount;
    final days = c.monthDays;
    final absent = (days != null && present != null) ? (days - present).clamp(0, days) : null;

    // This month's fee
    final (String payValue, Color payColor) = c.freeCard
        ? ('FREE', AppColors.cyanDark)
        : c.feePaid == null
            ? ('—', AppColors.muted)
            : c.feePaid!
                ? ('PAID', AppColors.success)
                : ('UNPAID', AppColors.danger);
    final feeMonth = c.feeMonth ?? DateFormat('MMMM').format(c.date);

    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status strip (tap to mark)
          Material(
            color: color.withValues(alpha: 0.10),
            child: InkWell(
              onTap: canMark ? onMark : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(icon, color: color),
                    const SizedBox(width: 10),
                    Expanded(child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15))),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${c.className} • ${c.categoryName}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.navy)),
                Text(
                  [
                    '${attendanceTime(c.startTime)} - ${attendanceTime(c.endTime)}',
                    if ((c.feeOptionName ?? '').isNotEmpty && !c.freeCard) c.feeOptionName!,
                  ].join('  •  '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    AttendanceTile(Icons.credit_card, payValue, '$feeMonth fee', payColor),
                    const SizedBox(width: 8),
                    AttendanceTile(Icons.event_available_outlined, c.freeCard ? '—' : (c.lastPaid ?? (c.feePaid == null ? '—' : 'Never')),
                        'Last paid', AppColors.navy, small: true),
                    const SizedBox(width: 8),
                    AttendanceTile(Icons.payments_outlined, c.freeCard ? 'Rs. 0' : (c.feeAmount == null ? '—' : 'Rs. ${attendanceMoney(c.feeAmount!)}'),
                        'Fee', AppColors.cyanDark, small: true),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    AttendanceTile(Icons.calendar_month_outlined, days?.toString() ?? '—', 'Classes ($feeMonth)', AppColors.navy),
                    const SizedBox(width: 8),
                    AttendanceTile(Icons.how_to_reg_outlined, present?.toString() ?? '—', 'Present', AppColors.success),
                    const SizedBox(width: 8),
                    AttendanceTile(Icons.person_off_outlined, absent?.toString() ?? '—', 'Absent', AppColors.danger),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AttendanceTile extends StatelessWidget {
  const AttendanceTile(this.icon, this.value, this.label, this.color, {super.key, this.small = false});

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 6),
              Text(value,
                  maxLines: 2,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: small ? 13 : 17, color: color)),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
      );
}
