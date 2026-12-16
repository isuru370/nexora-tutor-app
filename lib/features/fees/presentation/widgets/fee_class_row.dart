import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';

final _rs = NumberFormat('#,##0.00');

/// One class: tick to pay, tap to change the month / days
class FeeClassRow extends StatelessWidget {
  const FeeClassRow({super.key, required this.klass, required this.picks, required this.now, required this.onOpen, required this.onTick});

  final FeeClass klass;

  /// What is being paid now (null: not ticked)
  final List<FeePick>? picks;

  /// This month paid? (null: nothing to pay)
  final bool? now;
  final VoidCallback onOpen;
  final ValueChanged<bool> onTick;

  @override
  Widget build(BuildContext context) {
    final c = klass;
    final on = picks != null;
    final now = this.now;
    final (String chip, Color color) = c.freeCard
        ? ('FREE CARD', AppColors.cyanDark)
        : now == null
            ? ('—', AppColors.muted)
            : now
                ? (c.monthly ? 'PAID' : 'ALL PAID', AppColors.success)
                : (c.monthly ? 'UNPAID' : '${c.unpaidDays.length} UNPAID', AppColors.danger);

    return Card(
      margin: const EdgeInsets.only(top: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: on ? AppColors.navy : AppColors.border, width: on ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(value: on, onChanged: c.freeCard ? null : (v) => onTick(v ?? false)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.navy)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                          child: Text(chip, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        c.monthly ? 'Monthly' : 'Per class day',
                        if (!c.freeCard) 'Rs. ${_rs.format(c.amount)}',
                      ].join('  •  '),
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    if (!c.freeCard) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.history, size: 15, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text('Last paid: ${c.lastPaidLabel ?? 'Never'}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navyMid)),
                        ],
                      ),
                    ],
                    if (on)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          children: [
                            const Icon(Icons.payments_outlined, size: 16, color: AppColors.navy),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Paying: ${_pickText(c, picks!)}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navy),
                              ),
                            ),
                            Text('Rs. ${_rs.format(picks!.fold(0.0, (t, p) => t + p.amount))}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navy)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _pickText(FeeClass c, List<FeePick> picks) {
    if (c.monthly) {
      final p = picks.first;
      final m = c.months.where((m) => m.month == p.month).firstOrNull;
      return '${m?.label ?? p.month}${p.tute ? ' + tute' : ''}';
    }
    return picks.length == 1
        ? (c.days.where((d) => d.sessionId == picks.first.sessionId).firstOrNull?.label ?? '1 day')
        : '${picks.length} days';
  }
}
