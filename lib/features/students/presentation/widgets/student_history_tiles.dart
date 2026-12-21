import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';

final _rs = NumberFormat('#,##0.00');

String _pct(double? p) => p == null ? '-' : '${p.round()}%';

/// Present / held, % and paid for the month
class HistorySummary extends StatelessWidget {
  const HistorySummary({super.key, required this.history});

  final StudentHistory history;

  @override
  Widget build(BuildContext context) {
    Widget box(String value, String label, Color color) => Expanded(
          child: Column(children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        box(_pct(history.percent), 'Attendance', Colors.white),
        box('${history.present}/${history.held}', 'Came / days', AppColors.cyanLight),
        box('Rs. ${_rs.format(history.paid)}', 'Paid', AppColors.cyanLight),
      ]),
    );
  }
}

/// One class: counts and a dot per class day (green came, red absent)
class HistoryClassCard extends StatelessWidget {
  const HistoryClassCard({super.key, required this.item});

  final HistoryClass item;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                [item.className, if (item.categoryName.isNotEmpty) item.categoryName].join(' · '),
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
              ),
            ),
            Text(_pct(item.percent), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.cyanDark)),
          ]),
          const SizedBox(height: 4),
          Text(
            'Present ${item.present} · Absent ${item.absent} · ${item.held} class days${item.freeCard ? ' · Free card' : ''}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (item.days.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final d in item.days) _Day(d)]),
          ],
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day(this.day);

  final HistoryDay day;

  @override
  Widget build(BuildContext context) {
    final color = day.present ? AppColors.success : AppColors.danger;
    return Tooltip(
      message: '${DateFormat('d MMM').format(day.date)}: ${day.present ? 'present' : 'absent'}',
      child: Container(
        width: 34,
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(children: [
          Icon(day.present ? Icons.check : Icons.close, size: 14, color: color),
          Text('${day.date.day}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    );
  }
}

/// A receipt: number, date, what was paid
class HistoryPaymentTile extends StatelessWidget {
  const HistoryPaymentTile({super.key, required this.payment});

  final HistoryPayment payment;

  @override
  Widget build(BuildContext context) {
    final p = payment;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                '${p.receiptNo} · ${p.paidAt == null ? '' : DateFormat('d MMM, h:mm a').format(p.paidAt!)}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
            Text(
              'Rs. ${_rs.format(p.total)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: p.cancelled ? AppColors.muted : AppColors.success,
                decoration: p.cancelled ? TextDecoration.lineThrough : null,
              ),
            ),
          ]),
          for (final (text, amount) in p.items)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('$text  Rs. ${_rs.format(amount)}', style: const TextStyle(fontSize: 13, color: AppColors.navy)),
            ),
          if (p.cancelled)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Cancelled', style: TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

/// A grey note (empty month, no internet) with an optional Try again
class HistoryNote extends StatelessWidget {
  const HistoryNote({super.key, required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(icon, color: AppColors.muted, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
        if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Try again')),
      ]),
    );
  }
}
