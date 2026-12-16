import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_class_block.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_formats.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_student_header.dart';

/// The scanned student, today's classes and the "Collect payment" button
class AttendanceResultCard extends StatelessWidget {
  const AttendanceResultCard({
    super.key,
    required this.result,
    required this.outcomes,
    required this.busy,
    required this.onMark,
    required this.onCollect,
  });

  final ScanResult result;

  /// categoryId -> what happened when it was marked here
  final Map<int, MarkOutcome> outcomes;
  final bool busy;
  final void Function(ScanClass klass) onMark;
  final VoidCallback onCollect;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final s = r.student;
    final unpaid = r.classes.where((c) => c.feePaid == false).toList();
    final toPay = unpaid.fold<double>(0, (t, c) => t + (c.feeAmount ?? 0));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AttendanceStudentHeader(student: s),
            if (r.reactivated)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [
                  Icon(Icons.person_add_alt_1_outlined, color: AppColors.success, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Welcome back: this student was inactive and is active again.',
                        style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ]),
              ),
            if (r.offline)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('No internet: checked on this phone, sent later. Fees are shown when online.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning)),
              ),
            for (final c in r.classes)
              AttendanceClassBlock(klass: c, outcome: outcomes[c.categoryId], busy: busy, onMark: () => onMark(c)),
            if (unpaid.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: onCollect,
                    icon: const Icon(Icons.payments_outlined),
                    label: Text('Collect payment · Rs. ${attendanceMoney(toPay)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
