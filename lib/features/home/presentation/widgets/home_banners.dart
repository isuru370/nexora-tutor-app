import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/usecases/auth_usecases.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/email_verify_page.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_sender_page.dart';

/// "Verify your email" strip.
/// A warning or message from Nexora, with an OK button that closes it.
class HomeNoticeBanner extends StatefulWidget {
  const HomeNoticeBanner({super.key, required this.notice, required this.canClose});

  final TutorNotice notice;
  final bool canClose;

  @override
  State<HomeNoticeBanner> createState() => _HomeNoticeBannerState();
}

class _HomeNoticeBannerState extends State<HomeNoticeBanner> {
  bool _closing = false;

  Future<void> _close() async {
    setState(() => _closing = true);
    try {
      final session = await sl<ReadNotice>()(widget.notice.id);
      if (mounted) context.read<AuthCubit>().profileSaved(session);
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _closing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final warning = widget.notice.isWarning;
    final color = warning ? Colors.orange.shade800 : AppColors.cyan;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(warning ? Icons.warning_amber_rounded : Icons.campaign_outlined, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  warning ? 'Warning from Nexora' : 'Message from Nexora',
                  style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(widget.notice.message, style: const TextStyle(color: AppColors.navy)),
              ],
            ),
          ),
          if (widget.canClose)
            TextButton(
              onPressed: _closing ? null : _close,
              child: _closing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('OK'),
            ),
        ],
      ),
    );
  }
}

/// "Send SMS in your class name" / "send the receipt" ... -> SMS sender page
class HomeSenderBanner extends StatelessWidget {
  const HomeSenderBanner({super.key, required this.tenant});

  final SessionTenant tenant;

  @override
  Widget build(BuildContext context) {
    final needsAction = tenant.smsSenderStatus == 'payment' || tenant.smsSenderStatus == 'rejected';

    return Material(
      color: (needsAction ? Colors.orange : AppColors.cyan).withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const SmsSenderPage()),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.sms_outlined, color: needsAction ? Colors.orange : AppColors.cyanDark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  senderStatusLabel(tenant),
                  style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeEmailBanner extends StatelessWidget {
  const HomeEmailBanner({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.orange.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => EmailVerifyPage(email: email)),
        ),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(Icons.mark_email_unread_outlined, color: Colors.orange, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('Verify your email', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right, color: AppColors.navy),
            ],
          ),
        ),
      ),
    );
  }
}
