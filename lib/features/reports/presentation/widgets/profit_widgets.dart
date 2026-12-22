import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';

final _rs = NumberFormat('#,##0.00');
String rs(double v) => 'Rs. ${_rs.format(v)}';
String _pct(double p) => '${p == p.roundToDouble() ? p.toInt() : p.toStringAsFixed(1)}%';

/// The dark card: profit = your income - expenses
class ProfitHero extends StatelessWidget {
  const ProfitHero({super.key, required this.p});

  final MonthlyProfit p;

  @override
  Widget build(BuildContext context) {
    final m = p.money;
    Widget small(String label, double v, Color c) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Rs. ${NumberFormat('#,##0').format(v)}', style: TextStyle(color: c, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Profit · ${p.monthLabel}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(rs(m.profit),
              style: TextStyle(
                  color: m.profit < 0 ? const Color(0xFFFCA5A5) : Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 14),
        Row(children: [
          small('Your income', m.income, const Color(0xFF6EE7B7)),
          small('Expenses', m.expenses, const Color(0xFFFCA5A5)),
          if (m.institute > 0) small('Institute', m.institute, const Color(0xFFFCD34D)),
        ]),
      ]),
    );
  }
}

/// A white card with a title
class ProfitBox extends StatelessWidget {
  const ProfitBox({super.key, required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            ),
            if (action != null) action!,
          ]),
          const SizedBox(height: 8),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.border)),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ]),
      );
}

/// One class: collected of to come, %, institute share and yours
class ProfitClassRow extends StatelessWidget {
  const ProfitClassRow({super.key, required this.c});

  final ProfitClass c;

  @override
  Widget build(BuildContext context) {
    final p = (c.percent ?? 0) / 100;
    final color = p >= 0.9 ? AppColors.success : (p >= 0.5 ? AppColors.cyanDark : AppColors.warning);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy))),
          Text(c.percent == null ? '-' : _pct(c.percent!), style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: p.clamp(0, 1).toDouble(), minHeight: 6, backgroundColor: AppColors.navyLight, color: color),
        ),
        const SizedBox(height: 6),
        Text('Collected ${rs(c.collected)} of ${rs(c.expected)} · ${c.students} students${c.free > 0 ? ' (${c.free} free)' : ''}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        if (c.atInstitute)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(TextSpan(style: const TextStyle(fontSize: 12), children: [
              TextSpan(text: 'Institute ${_pct(100 - c.tutorPercent)}: ${rs(c.institute)}', style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600)),
              const TextSpan(text: '  ·  ', style: TextStyle(color: AppColors.muted)),
              TextSpan(text: 'You ${_pct(c.tutorPercent)}: ${rs(c.tutor)}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
            ])),
          ),
      ]),
    );
  }
}

/// "Class fees   Rs. 12,000.00"
class ProfitLine extends StatelessWidget {
  const ProfitLine(this.label, this.value, {super.key, this.color = AppColors.navy, this.bold = false, this.minus = false});

  final String label;
  final double value;
  final Color color;
  final bool bold;
  final bool minus;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(children: [
          Expanded(
            child: Text(label,
                style: TextStyle(color: bold ? AppColors.navy : AppColors.muted, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          ),
          Text('${minus ? '- ' : ''}${rs(value)}',
              style: TextStyle(color: color, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 16 : 14)),
        ]),
      );
}

/// One expense, tap to change
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({super.key, required this.e, required this.onTap, required this.onDelete});

  final Expense e;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
          child: const Icon(Icons.receipt_outlined, color: AppColors.danger, size: 20),
        ),
        title: Text(e.category, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        subtitle: Text([DateFormat('d MMM').format(e.date), if ((e.description ?? '').isNotEmpty) e.description!].join(' · '),
            maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(rs(e.amount), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger)),
          IconButton(tooltip: 'Delete', onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: AppColors.muted)),
        ]),
      );
}
