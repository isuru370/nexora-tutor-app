import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/profile/domain/usecases/profile_usecases.dart';

/// Ask Nexora to delete the account and all its data (or cancel that)
class ProfileDeleteAccount extends StatefulWidget {
  const ProfileDeleteAccount({super.key, required this.tenant});

  final SessionTenant tenant;

  @override
  State<ProfileDeleteAccount> createState() => _ProfileDeleteAccountState();
}

class _ProfileDeleteAccountState extends State<ProfileDeleteAccount> {
  bool _busy = false;

  Future<void> _run(Future<Session> Function() call, String done) async {
    final auth = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      auth.profileSaved(await call());
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _ask() async {
    final reason = TextEditingController();
    final typed = TextEditingController();
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Delete my account?'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                'Nexora will delete your account and ALL its data within 30 days: classes, students, photos, '
                'attendance, fees and receipts. This cannot be undone. You can cancel until then.',
              ),
              const SizedBox(height: 12),
              TextField(controller: reason, maxLength: 255, decoration: const InputDecoration(labelText: 'Why? (optional)')),
              TextField(
                controller: typed,
                onChanged: (_) => setDialog(() {}),
                decoration: const InputDecoration(labelText: 'Type DELETE to confirm'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep it')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: typed.text.trim().toUpperCase() == 'DELETE' ? () => Navigator.pop(context, true) : null,
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (yes == true && mounted) {
      await _run(() => sl<RequestAccountDeletion>()(reason: reason.text), 'Sent to Nexora. Your account will be deleted within 30 days.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final asked = widget.tenant.deletionRequestedAt;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Delete my account', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
        const SizedBox(height: 4),
        Text(
          asked == null
              ? 'Deletes your account and all its data for good.'
              : 'You asked on ${asked.day}/${asked.month}/${asked.year}. Nexora deletes everything within 30 days.',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 10),
        if (_busy)
          const LinearProgressIndicator(minHeight: 2)
        else if (asked == null)
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
            onPressed: _ask,
            child: const Text('Delete my account…'),
          )
        else
          OutlinedButton(
            onPressed: () => _run(() => sl<RequestAccountDeletion>().cancel(), 'The delete request was cancelled.'),
            child: const Text('Cancel the request'),
          ),
      ]),
    );
  }
}
