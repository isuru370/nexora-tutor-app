import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/profile/presentation/pages/profile_page.dart';

/// Profile is with Nexora (or not approved / suspended).
class WaitingPage extends StatefulWidget {
  const WaitingPage({super.key, required this.session});

  final Session session;

  @override
  State<WaitingPage> createState() => _WaitingPageState();
}

class _WaitingPageState extends State<WaitingPage> {
  bool _checking = false;

  Future<void> _check() async {
    setState(() => _checking = true);
    await context.read<AuthCubit>().refresh();
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final pending = widget.session.stage == TutorStage.pending;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => context.read<AuthCubit>().logout(),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Log out'),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _check,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: pending ? AppColors.cyanLight : AppColors.danger.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    pending ? Icons.hourglass_top_rounded : Icons.block,
                    size: 44,
                    color: pending ? AppColors.cyanDark : AppColors.danger,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                pending ? 'Thank you!' : (widget.session.stage == TutorStage.suspended ? 'Account suspended' : 'Not approved'),
                textAlign: TextAlign.center,
                style: text.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                pending
                    ? 'Your profile is with Nexora. We will check it and approve your account soon. You can use the app as soon as it is approved.'
                    : (widget.session.stageMessage ?? 'Please contact Nexora.'),
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: AppColors.muted, height: 1.4),
              ),
              if (widget.session.tenant.statusNote != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
                  child: Text(widget.session.tenant.statusNote!, style: const TextStyle(color: AppColors.navy)),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton(
                onPressed: _checking ? null : _check,
                child: _checking
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Check again'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => ProfilePage(session: widget.session)),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('View my profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
