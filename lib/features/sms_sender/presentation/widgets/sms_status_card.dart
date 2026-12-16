import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';

class SmsBox extends StatelessWidget {
  const SmsBox({super.key, required this.child, this.color = Colors.white, this.border = AppColors.border});

  final Widget child;
  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }
}

/// Where the sender ID is now.
class SmsStatusCard extends StatelessWidget {
  const SmsStatusCard({super.key, required this.tenant});

  final SessionTenant tenant;

  @override
  Widget build(BuildContext context) {
    final name = tenant.smsSenderName ?? '';
    final (Color color, IconData icon, String title, String? text) = switch (tenant.smsSenderStatus) {
      'approved' => (AppColors.success, Icons.verified_outlined, 'ඔබේ Sender ID එක අනුමතයි', 'දැන් SMS යන්නේ "$name" නමින්.'),
      'requested' => (
          AppColors.cyanDark,
          Icons.hourglass_top,
          'Nexora ඔබේ රිසිට්පත පරීක්ෂා කරනවා',
          'Sender ID: $name${tenant.smsReceipt?.uploadedAt != null ? '\nයැව්වේ ${DateFormat('d MMM y, h:mm a').format(tenant.smsReceipt!.uploadedAt!.toLocal())}' : ''}',
        ),
      'payment' => tenant.smsSenderNote != null
          ? (AppColors.danger, Icons.error_outline, 'ඔබ යැවූ රිසිට්පත පිළිගත නොහැක', '${tenant.smsSenderNote}\nකරුණාකර පැහැදිලි රිසිට්පතක් නැවත යවන්න.')
          : (Colors.orange.shade800, Icons.payments_outlined, 'ඊළඟට: ගෙවලා රිසිට්පත යවන්න', 'Sender ID: $name'),
      'rejected' => (AppColors.danger, Icons.block, '"$name" නම අනුමත වුණේ නැහැ', [tenant.smsSenderNote, 'වෙනත් නමක් පහළින් ඉල්ලන්න.'].whereType<String>().join('\n')),
      _ => (AppColors.navy, Icons.sms_outlined, 'දෙමාපියන්ට ඔබේ පන්තියේ නමින්ම SMS යවන්න', null),
    };

    return SmsBox(
      color: color.withValues(alpha: 0.07),
      border: color.withValues(alpha: 0.35),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 15)),
                if (text != null) ...[
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(color: AppColors.navy)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
