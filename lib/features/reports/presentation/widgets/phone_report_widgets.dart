import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

final rsFormat = NumberFormat('#,##0.00');

String pctText(double? p) => p == null ? '-' : '${p.round()}%';

/// ‹ Mon, 21 Dec 2026 ›  (tap the date to pick one; no days after today)
class ReportDateBar extends StatelessWidget {
  const ReportDateBar({super.key, required this.date, required this.onChanged, this.enabled = true});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final isToday = DateUtils.isSameDay(date, today);
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        IconButton(
          key: const Key('day-prev'),
          tooltip: 'Day before',
          onPressed: enabled ? () => onChanged(date.subtract(const Duration(days: 1))) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: InkWell(
            key: const Key('day-pick'),
            borderRadius: BorderRadius.circular(12),
            onTap: !enabled
                ? null
                : () async {
                    final picked = await showDatePicker(
                        context: context, initialDate: date, firstDate: DateTime(today.year - 3), lastDate: today);
                    if (picked != null) onChanged(picked);
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(children: [
                Text(DateFormat('EEE, d MMM yyyy').format(date),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: 16)),
                Text(isToday ? 'Today · tap to change' : 'Tap to change',
                    style: const TextStyle(fontSize: 11, color: AppColors.muted)),
              ]),
            ),
          ),
        ),
        IconButton(
          key: const Key('day-next'),
          tooltip: 'Next day',
          onPressed: enabled && !isToday ? () => onChanged(date.add(const Duration(days: 1))) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ]),
    );
  }
}

/// The dark card at the top with 3 or 4 numbers
class ReportStats extends StatelessWidget {
  const ReportStats({super.key, required this.items, this.title});

  /// (value, label)
  final List<(String, String)> items;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) ...[
          Text(title!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
        ],
        Row(children: [
          for (final (value, label) in items)
            Expanded(
              child: Column(children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 2),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ]),
            ),
        ]),
      ]),
    );
  }
}

/// Grey note: empty, no internet (with Try again)
class ReportNote extends StatelessWidget {
  const ReportNote({super.key, required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(icon, color: AppColors.muted),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted))),
        if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Try again')),
      ]),
    );
  }
}

/// A white rounded box
class ReportBox extends StatelessWidget {
  const ReportBox({super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: padding,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: child,
      );
}

/// A small coloured count: "Present 15"
class CountChip extends StatelessWidget {
  const CountChip(this.label, this.value, this.color, {super.key});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: Text('$label $value', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      );
}

/// "1:00 PM" from "13:00"
String timeText(String hhmm) {
  final p = hhmm.split(':');
  if (p.length < 2) return hhmm;
  final t = DateTime(2000, 1, 1, int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0);
  return DateFormat('h:mm a').format(t);
}
