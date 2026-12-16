import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

/// Photo, name, card and grade of the scanned student
class AttendanceStudentHeader extends StatelessWidget {
  const AttendanceStudentHeader({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          StudentAvatar(student: student, size: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.initialName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 2),
                Text(
                  ['ID: ${student.cardNumber}', if ((student.grade ?? '').isNotEmpty) 'Grade ${student.grade}'].join('  •  '),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      );
}
