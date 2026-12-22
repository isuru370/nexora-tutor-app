import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

/// The top of the student page: picture, name, card, grade, gender
class StudentProfileHeader extends StatelessWidget {
  const StudentProfileHeader({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;
    final full = (s.fullName ?? '').trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(22)),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
          child: StudentAvatar(student: s, size: 78),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.initialName, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
            if (full.isNotEmpty && full != s.initialName)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(full, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              _Chip(s.cardNumber, icon: Icons.badge_outlined, mono: true),
              if ((s.grade ?? '').isNotEmpty) _Chip('Grade ${s.grade}'),
              _Chip(s.gender.label),
              if (!s.isActive) const _Chip('Inactive', color: Color(0xFFFFC46B)),
              if (!s.isSynced) const _Chip('Not sent', color: Color(0xFFFFC46B)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.icon, this.mono = false, this.color = Colors.white});

  final String text;
  final IconData? icon;
  final bool mono;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
          Text(text,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: mono ? 'monospace' : null)),
        ]),
      );
}

/// A round action under the header: Pay fees, Admission, Call, WhatsApp
class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.icon, required this.label, required this.onTap, this.color = AppColors.cyanDark});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: (off ? AppColors.muted : color).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: off ? AppColors.muted : color),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: off ? AppColors.muted : AppColors.navy)),
          ]),
        ),
      ),
    );
  }
}

/// Call / WhatsApp the parent (the phone's dialer, the WhatsApp app)
Future<void> callNumber(String mobile) => launchUrl(Uri.parse('tel:+${Phone.normalize(mobile) ?? mobile}'));

Future<void> openWhatsApp(String mobile) =>
    launchUrl(Uri.parse('https://wa.me/${Phone.normalize(mobile) ?? mobile}'), mode: LaunchMode.externalApplication);

/// The details in a white card: an icon, a small label and the value
class StudentInfoCard extends StatelessWidget {
  const StudentInfoCard({super.key, required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    final s = student;
    final rows = <(IconData, String, String)>[
      (Icons.phone_outlined, 'Parent mobile', Phone.display(s.guardianMobile)),
      if ((s.whatsappMobile ?? '').isNotEmpty) (Icons.chat_outlined, 'WhatsApp', Phone.display(s.whatsappMobile!)),
      if ((s.school ?? '').isNotEmpty) (Icons.school_outlined, 'School', s.school!),
      if (s.birthday != null) (Icons.cake_outlined, 'Birthday', _birthday(s.birthday!)),
      if ((s.address ?? '').isNotEmpty) (Icons.home_outlined, 'Address', s.address!),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
                child: Icon(rows[i].$1, size: 18, color: AppColors.navyMid),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(rows[i].$2, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                  const SizedBox(height: 2),
                  Text(rows[i].$3, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.navy)),
                ]),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  /// "13 Nov 2015 · 11 years"
  static String _birthday(DateTime d) {
    final now = DateTime.now();
    var age = now.year - d.year;
    if (now.month < d.month || (now.month == d.month && now.day < d.day)) age--;
    return '${DateFormat('d MMM yyyy').format(d)} · $age years';
  }
}

/// A heading between the parts of the page
class ProfileHeading extends StatelessWidget {
  const ProfileHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
      );
}

/// A row in the "More" card: Replace card, Make inactive
class ProfileActionTile extends StatelessWidget {
  const ProfileActionTile({super.key, required this.icon, required this.text, required this.onTap, this.color = AppColors.navy});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        enabled: onTap != null,
        leading: Icon(icon, color: color),
        title: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.border),
      );
}
