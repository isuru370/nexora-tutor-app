import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_formats.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_student_header.dart';

/// Not in the system / not in a class / no class today / cancelled
class AttendanceIssueCard extends StatelessWidget {
  const AttendanceIssueCard({super.key, required this.issue, required this.onRegister, required this.onAddToClass});

  final ScanIssue issue;
  final VoidCallback onRegister;
  final VoidCallback onAddToClass;

  @override
  Widget build(BuildContext context) {
    final i = issue;
    final s = i.student;
    final (IconData icon, Color color, String title, String text) = switch (i.reason) {
      ScanReason.notFound => (Icons.person_search_outlined, AppColors.danger, 'Not in the system',
          'No student has the card ${i.card}. Register the student first.'),
      ScanReason.inactive => (Icons.block, AppColors.muted, 'Not active', 'This student is switched off.'),
      ScanReason.notEnrolled => (Icons.class_outlined, AppColors.warning, 'Not in any class',
          'Add the student to a class to mark attendance.'),
      ScanReason.noClass => (Icons.event_busy_outlined, AppColors.cyanDark, 'No class today',
          'This student has no class today.'),
      ScanReason.cancelled => (Icons.cancel_outlined, AppColors.danger, 'Class cancelled', 'Today\'s class is cancelled.'),
    };
    final next = i.next;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s != null) ...[AttendanceStudentHeader(student: s), const SizedBox(height: 18)],
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
                child: Icon(icon, size: 36, color: color),
              ),
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            if (next != null && (i.reason == ScanReason.noClass || i.reason == ScanReason.cancelled)) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.upcoming_outlined, color: AppColors.navy),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Next class: ${next.className} • ${next.categoryName}\n'
                        '${DateFormat('EEE d MMM').format(next.date)}, ${attendanceTime(next.startTime)}',
                        style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (i.reason == ScanReason.notFound) ...[
              const SizedBox(height: 18),
              _BigButton(Icons.person_add_alt_1_outlined, 'Register student', onRegister),
            ],
            if (i.reason == ScanReason.notEnrolled && s != null) ...[
              const SizedBox(height: 18),
              _BigButton(Icons.add_circle_outline, 'Add to class', onAddToClass),
            ],
          ],
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton(this.icon, this.text, this.onPressed);

  final IconData icon;
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navy,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );
}
