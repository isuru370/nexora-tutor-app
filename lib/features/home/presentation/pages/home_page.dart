import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/domain/entities/session.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';

/// Home after login. Classes and attendance are added here next.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.session, this.isOffline = false});

  final Session session;

  /// Running from the session saved on the phone (no internet)
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final trialEnds = session.tenant.trialEndsAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(session.tenant.name ?? 'Nexora Tutor'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (isOffline) ...[
            const OfflineBanner(),
            const SizedBox(height: 16),
          ],
          Text('Hello, ${session.user.name ?? ''}', style: text.headlineSmall),
          const SizedBox(height: 4),
          Text(
            session.tenant.subject ?? 'Welcome to Nexora Tutor',
            style: text.bodyLarge?.copyWith(color: AppColors.muted),
          ),
          if (session.tenant.isTrial && trialEnds != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cyanLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_outlined, color: AppColors.cyanDark),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Free trial until ${DateFormat('d MMM yyyy').format(trialEnds)}',
                      style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              children: [
                Icon(Icons.class_outlined, size: 40, color: AppColors.cyan),
                SizedBox(height: 12),
                Text(
                  'Your classes will show here',
                  style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy),
                ),
                SizedBox(height: 4),
                Text('Coming next: create a class', style: TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need a new SMS code to log in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (yes == true && context.mounted) {
      await context.read<AuthCubit>().logout();
    }
  }
}

/// "You are offline" strip with a retry button.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.navyLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.navyMid, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'You are offline. Your work is saved on this phone.',
              style: TextStyle(color: AppColors.navy),
            ),
          ),
          TextButton(
            onPressed: () => context.read<AuthCubit>().refresh(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
