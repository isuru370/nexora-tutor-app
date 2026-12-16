import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_sender_page.dart';

/// SMS sender ID: its own page (approved tutors)
class ProfileSenderTile extends StatelessWidget {
  const ProfileSenderTile({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        tileColor: Colors.white,
        leading: const Icon(Icons.sms_outlined, color: AppColors.navy),
        title: const Text('SMS Sender ID', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        subtitle: Text(senderStatusLabel(session.tenant)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
        ),
      );
}
