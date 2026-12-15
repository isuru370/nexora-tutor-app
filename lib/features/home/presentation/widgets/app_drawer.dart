import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone.dart';
import '../../../../core/widgets/auth_image.dart';
import '../../../auth/domain/entities/session.dart';

/// Side menu: who is logged in, the main screens, log out.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.session,
    required this.selected,
    required this.onSelect,
    required this.onProfile,
    required this.onAdmissions,
    required this.onSettings,
    required this.onReplaceCard,
    required this.onSchedule,
    required this.onAttendance,
    required this.onClassFees,
    required this.onUnpaid,
    required this.onReports,
    required this.onSmsSender,
    required this.onLogout,
  });

  final Session session;

  /// 0 = Dashboard, 1 = Classes, 2 = Students
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onProfile;
  final VoidCallback onAdmissions;
  final VoidCallback onSettings;
  final VoidCallback onReplaceCard;
  final VoidCallback onSchedule;
  final VoidCallback onAttendance;
  final VoidCallback onClassFees;
  final VoidCallback onUnpaid;
  final VoidCallback onReports;
  final VoidCallback onSmsSender;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.navyDeep,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(28))),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyDeep, AppColors.navy],
          ),
        ),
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
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    // The tutor's own logo, else Nexora's
                    child: AuthImage(
                      url: session.tenant.logoUrl,
                      fit: BoxFit.contain,
                      placeholder: Image.asset('assets/logo/logo.png'),
                    ),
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
            // The menu scrolls on small phones (no overflow)
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [

                _Item(
                  icon: Icons.dashboard_outlined,
                  label: 'Dashboard',
                  selected: selected == 0,
                  onTap: () => _go(context, 0),
                ),
                _Item(
                  icon: Icons.qr_code_scanner,
                  label: 'Attendance',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onAttendance();
                  },
                ),
                _Item(
                  icon: Icons.payments_outlined,
                  label: 'Class fees',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onClassFees();
                  },
                ),
                _Item(
                  icon: Icons.calendar_month_outlined,
                  label: 'Schedule',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onSchedule();
                  },
                ),
                _Item(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onReports();
                  },
                ),
                _Item(
                  icon: Icons.class_outlined,
                  label: 'Classes',
                  selected: selected == 1,
                  onTap: () => _go(context, 1),
                ),
                _Item(
                  icon: Icons.groups_outlined,
                  label: 'Students',
                  selected: selected == 2,
                  onTap: () => _go(context, 2),
                ),
                _Item(
                  icon: Icons.pending_actions_outlined,
                  label: 'Unpaid admissions',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onUnpaid();
                  },
                ),
                _Item(
                  icon: Icons.credit_card,
                  label: 'Replace card',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onReplaceCard();
                  },
                ),

                const SizedBox(height: 8),
                const Padding(
                  padding: EdgeInsets.fromLTRB(28, 8, 20, 4),
                  child: Text('ACCOUNT', style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                ),
                _Item(
                  icon: Icons.manage_accounts_outlined,
                  label: 'My profile',
                  selected: false,
                  badge: session.user.needsEmailCheck,
                  onTap: () {
                    Navigator.pop(context);
                    onProfile();
                  },
                ),
                if (session.user.isOwner)
                  _Item(
                    icon: Icons.receipt_long_outlined,
                    label: 'Admissions',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      onAdmissions();
                    },
                  ),
                if (session.user.isOwner)
                  _Item(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      onSettings();
                    },
                  ),
                if (session.user.isOwner)
                  _Item(
                    icon: Icons.sms_outlined,
                    label: 'SMS Sender ID',
                    selected: false,
                    badge: session.tenant.smsSenderStatus == 'payment',
                    onTap: () {
                      Navigator.pop(context);
                      onSmsSender();
                    },
                  ),

                ],
              ),
            ),

            const Divider(color: Colors.white12, height: 1),
            ListTile(
              leading: ClipOval(
                child: Container(
                  width: 40,
                  height: 40,
                  color: AppColors.cyan,
                  child: AuthImage(
                    url: session.user.photoUrl,
                    placeholder: Center(
                      child: Text(
                        (session.user.name ?? 'T').trim().isEmpty ? 'T' : session.user.name!.trim()[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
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
      ),
    );
  }

  void _go(BuildContext context, int tab) {
    Navigator.pop(context);
    onSelect(tab);
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Small orange dot (e.g. email not verified)
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? AppColors.cyan.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: selected ? AppColors.cyan : Colors.white70),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                if (badge) ...[
                  const Spacer(),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
