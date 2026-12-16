import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/email_verify_page.dart';

/// Email (with verified / not verified) and the "Verify email now" link
class ProfileEmailField extends StatelessWidget {
  const ProfileEmailField({super.key, required this.controller, required this.user, required this.canVerify});

  final TextEditingController controller;
  final SessionUser user;
  final bool canVerify;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Email',
            hintText: 'you@example.com',
            prefixIcon: const Icon(Icons.mail_outline),
            suffixIcon: (user.email ?? '').isEmpty
                ? null
                : Icon(
                    user.emailVerified ? Icons.verified : Icons.error_outline,
                    color: user.emailVerified ? AppColors.success : Colors.orange,
                  ),
            helperText: user.needsEmailCheck ? 'Not verified yet' : null,
          ),
        ),
        if (user.needsEmailCheck && canVerify) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => EmailVerifyPage(email: user.email!)),
              ),
              icon: const Icon(Icons.mark_email_read_outlined),
              label: const Text('Verify email now'),
            ),
          ),
        ],
        ],
      );
}
