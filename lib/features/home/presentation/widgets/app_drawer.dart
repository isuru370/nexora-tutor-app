import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone.dart';
import '../../../auth/domain/entities/session.dart';

/// Side menu: who is logged in, the main screens, log out.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.session,
    required this.selected,
    required this.onSelect,
    required this.onLogout,
  });

  final Session session;

  /// 0 = Classes, 1 = Students
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final trialEnds = session.tenant.trialEndsAt;

    return Drawer(
      backgroundColor: AppColors.navy,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Brand + teacher (the drawer is the only way between Classes and Students)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Image.asset('assets/logo/logo.png', height: 40),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    session.tenant.name ?? 'Nexora Tutor',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  if (session.tenant.subject != null)
                    Text(session.tenant.subject!, style: const TextStyle(color: Colors.white60)),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 8),

            _Item(
              icon: Icons.class_outlined,
              label: 'Classes',
              selected: selected == 0,
              onTap: () => _go(context, 0),
            ),
            _Item(
              icon: Icons.groups_outlined,
              label: 'Students',
              selected: selected == 1,
              onTap: () => _go(context, 1),
            ),

            const Spacer(),

            if (session.tenant.isTrial && trialEnds != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.workspace_premium_outlined, color: AppColors.cyan, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Free trial until ${DateFormat('d MMM yyyy').format(trialEnds)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),

            const Divider(color: Colors.white12, height: 1),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.cyan,
                foregroundColor: Colors.white,
                child: Text((session.user.name ?? 'T').trim().isEmpty ? 'T' : session.user.name!.trim()[0].toUpperCase()),
              ),
              title: Text(
                session.user.name ?? '',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(Phone.display(session.user.mobile), style: const TextStyle(color: Colors.white60)),
              trailing: IconButton(
                tooltip: 'Log out',
                icon: const Icon(Icons.logout, color: Colors.white70),
                onPressed: () {
                  Navigator.pop(context);
                  onLogout();
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _go(BuildContext context, int tab) {
    Navigator.pop(context);
    onSelect(tab);
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? AppColors.cyan : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: selected ? Colors.white : Colors.white70),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
