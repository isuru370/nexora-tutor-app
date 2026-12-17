import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/sms_sender/presentation/pages/sms_balance_page.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/core/widgets/auth_image.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/home/presentation/widgets/app_drawer_item.dart';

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
    required this.onAddToClass,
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
  final VoidCallback onAddToClass;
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

                DrawerItem(
                  icon: Icons.dashboard_outlined,
                  label: 'Dashboard',
                  selected: selected == 0,
                  onTap: () => _go(context, 0),
                ),
                DrawerItem(
                  icon: Icons.qr_code_scanner,
                  label: 'Attendance',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onAttendance();
                  },
                ),
                DrawerItem(
                  icon: Icons.payments_outlined,
                  label: 'Class fees',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onClassFees();
                  },
                ),
                DrawerItem(
                  icon: Icons.group_add_outlined,
                  label: 'Add to class',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onAddToClass();
                  },
                ),
                DrawerItem(
                  icon: Icons.calendar_month_outlined,
                  label: 'Schedule',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onSchedule();
                  },
                ),
                DrawerItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onReports();
                  },
                ),
                DrawerItem(
                  icon: Icons.class_outlined,
                  label: 'Classes',
                  selected: selected == 1,
                  onTap: () => _go(context, 1),
                ),
                DrawerItem(
                  icon: Icons.groups_outlined,
                  label: 'Students',
                  selected: selected == 2,
                  onTap: () => _go(context, 2),
                ),
                DrawerItem(
                  icon: Icons.pending_actions_outlined,
                  label: 'Unpaid admissions',
                  selected: false,
                  onTap: () {
                    Navigator.pop(context);
                    onUnpaid();
                  },
                ),
                DrawerItem(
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
                DrawerItem(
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
                  DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Admissions',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      onAdmissions();
                    },
                  ),
                if (session.user.isOwner)
                  DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      onSettings();
                    },
                  ),
                if (session.user.isOwner)
                  DrawerItem(
                    icon: Icons.sms_outlined,
                    label: 'SMS Sender ID',
                    selected: false,
                    badge: session.tenant.smsSenderStatus == 'payment',
                    onTap: () {
                      Navigator.pop(context);
                      onSmsSender();
                    },
                  ),
                if (session.tenant.smsSenderStatus == 'approved')
                  DrawerItem(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'SMS balance · ${session.tenant.smsBalance}',
                    selected: false,
                    badge: session.tenant.smsBalance < 50,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SmsBalancePage()));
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

