import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';

class AttendanceErrorCard extends StatelessWidget {
  const AttendanceErrorCard(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.danger.withValues(alpha: 0.06),
        child: ListTile(
          leading: const Icon(Icons.error_outline, color: AppColors.danger),
          title: Text(message, style: const TextStyle(color: AppColors.danger)),
        ),
      );
}
