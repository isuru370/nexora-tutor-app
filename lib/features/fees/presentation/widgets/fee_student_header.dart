import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

/// The student at the top of the class fees page
class FeeStudentHeader extends StatelessWidget {
  const FeeStudentHeader({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            StudentAvatar(student: student, size: 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(student.initialName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('ID: ${student.cardNumber}', style: const TextStyle(color: AppColors.cyanLight, fontWeight: FontWeight.w600)),
                  if ((student.grade ?? '').isNotEmpty) Text('Grade ${student.grade}', style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      );
}
