import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';

final _rs = NumberFormat('#,##0');

String _money(double v) => 'Rs. ${_rs.format(v)}';

class DashMoneyCard extends StatelessWidget {
  const DashMoneyCard({super.key, required this.label, required this.value, required this.color, required this.icon});

  final String label;
  final double value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, size: 15, color: color),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(_money(value), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.3)),
              ),
            ],
          ),
        ),
      );
}

/// Income (cyan) and expenses (red) for the last 6 months
class DashMonthsChart extends StatelessWidget {
  const DashMonthsChart({super.key, required this.months});

  final List<DashMonth> months;

  @override
  Widget build(BuildContext context) {
    final top = months.fold<double>(1, (m, x) => [m, x.income, x.expenses].reduce((a, b) => a > b ? a : b));
    Widget bar(double v, Color c) => Container(
          width: 10,
          height: 4 + 96 * (v / top),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(child: Text('Last 6 months', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy))),
            _legend(AppColors.cyan, 'Income'),
            const SizedBox(width: 10),
            _legend(AppColors.danger.withValues(alpha: 0.7), 'Expenses'),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 104,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final m in months)
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    bar(m.income, AppColors.cyan),
                    const SizedBox(width: 3),
                    bar(m.expenses, AppColors.danger.withValues(alpha: 0.7)),
                  ]),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final m in months) Text(m.label, style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _legend(Color c, String t) => Row(children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(t, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      ]);
}

class DashLatestReceipts extends StatelessWidget {
  const DashLatestReceipts({super.key, required this.list});

  final List<DashReceipt> list;

  static String _kind(List<String> kinds) => kinds
      .map((k) => switch (k) { 'class_fee' => 'Class fee', 'admission' => 'Admission', 'card_replace' => 'Card replace', _ => k })
      .join(' + ');

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
        child: Column(children: [
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              title: Text(list[i].studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text([
                list[i].receiptNo,
                _kind(list[i].kinds),
                if (list[i].paidAt != null) DateFormat('d MMM, h:mm a').format(list[i].paidAt!),
              ].where((x) => x.isNotEmpty).join(' · ')),
              trailing: Text(
                _money(list[i].total),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: list[i].cancelled ? AppColors.muted : AppColors.navy,
                  decoration: list[i].cancelled ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ]),
      );
}
