import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';

/// Attendance this month: ring + numbers
class DashAttendanceCard extends StatelessWidget {
  const DashAttendanceCard({super.key, required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final p = data.attendancePercent.clamp(0, 100) / 100;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(
                value: p.toDouble(),
                strokeWidth: 7,
                backgroundColor: AppColors.navyLight,
                color: p >= 0.75 ? AppColors.success : (p >= 0.5 ? AppColors.warning : AppColors.danger),
              ),
            ),
            Text('${data.attendancePercent.round()}%', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Attendance · ${data.money.monthLabel}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 4),
            Text('${data.came} present · ${data.absent} absent', style: const TextStyle(color: AppColors.navyMid)),
            Text('${data.held} class days', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}

/// Came to a monthly class this month, this month not paid
class DashNotPaidCard extends StatelessWidget {
  const DashNotPaidCard({super.key, required this.data, required this.onPay});

  final DashboardData data;
  final void Function(DashPerson) onPay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: Text('Present, not paid', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: (data.feeDuePeople > 0 ? AppColors.danger : AppColors.success).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${data.feeDuePeople}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: data.feeDuePeople > 0 ? AppColors.danger : AppColors.success)),
          ),
        ]),
        Text('${data.money.monthLabel} fee, monthly classes', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 6),
        if (data.feeDueStudents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text('Everyone present has paid 🎉', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
          )
        else
          for (final s in data.feeDueStudents)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.only(right: 4),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(s.cardNumber),
              trailing: TextButton(onPressed: () => onPay(s), child: const Text('Pay →')),
            ),
        if (data.feeDuePeople > data.feeDueStudents.length)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('+ ${data.feeDuePeople - data.feeDueStudents.length} more (see Fee dues in Reports)',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
      ]),
    );
  }
}

class DashTappable extends StatelessWidget {
  const DashTappable({super.key, required this.icon, required this.color, required this.title, required this.subtitle, this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
              if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      );
}
