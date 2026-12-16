import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/auth_image.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';

String _greeting(DateTime d) => d.hour < 12
    ? 'Good morning'
    : d.hour < 17
        ? 'Good afternoon'
        : 'Good evening';

/// Navy gradient header: greeting, tutor, and the main numbers.
class DashHero extends StatelessWidget {
  const DashHero({super.key, 
    required this.session,
    required this.now,
    required this.classes,
    required this.students,
    required this.todayCount,
    required this.onOpenClasses,
    required this.onOpenStudents,
  });

  final Session session;
  final DateTime now;
  final int classes;
  final int students;
  final int todayCount;
  final VoidCallback onOpenClasses;
  final VoidCallback onOpenStudents;

  @override
  Widget build(BuildContext context) {
    final name = (session.user.name ?? '').trim();
    final initial = name.isEmpty ? 'T' : name[0].toUpperCase();

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppColors.softShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            // Soft cyan glow in the corner
            Positioned(
              right: -60,
              top: -70,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [AppColors.cyan.withValues(alpha: 0.35), Colors.transparent]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_greeting(now), style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(
                              name.isEmpty ? 'Welcome' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                            ),
                            if ((session.tenant.name ?? '').isNotEmpty)
                              Text(
                                session.tenant.name!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.cyan, width: 2),
                          color: Colors.white.withValues(alpha: 0.1),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: AuthImage(
                          url: session.user.photoUrl,
                          placeholder: Center(
                            child: Text(initial, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      DashHeroStat(value: classes, label: 'Classes', onTap: onOpenClasses),
                      _divider(),
                      DashHeroStat(value: students, label: 'Students', onTap: onOpenStudents),
                      _divider(),
                      DashHeroStat(value: todayCount, label: 'Today'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _divider() => Container(width: 1, height: 34, color: Colors.white.withValues(alpha: 0.15));
}

class DashHeroStat extends StatelessWidget {
  const DashHeroStat({super.key, required this.value, required this.label, this.onTap});

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Text('$value', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class DashAction extends StatelessWidget {
  const DashAction({super.key, required this.icon, required this.label, required this.onTap, this.primary = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : AppColors.navy;

    return Expanded(
      child: Material(
        color: primary ? AppColors.cyanDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: primary ? null : Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary ? Colors.white.withValues(alpha: 0.18) : AppColors.cyanLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: primary ? Colors.white : AppColors.cyanDark, size: 22),
                ),
                const SizedBox(height: 14),
                Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashPill extends StatelessWidget {
  const DashPill({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
