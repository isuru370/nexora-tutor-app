import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// "SMS left 1,399" and the Top up button (approved sender ID)
class DashSmsCard extends StatelessWidget {
  const DashSmsCard({super.key, required this.balance, required this.onTopUp});

  final int balance;

  /// null: not the owner (no Top up button)
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    final low = balance < 50;
    final color = low ? AppColors.danger : AppColors.navy;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: low ? AppColors.danger.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTopUp,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.sms_outlined, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('SMS left', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                    Text(NumberFormat('#,##0').format(balance),
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
                    if (balance == 0)
                      const Text('No SMS left: SMS are not sent', style: TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600))
                    else if (low)
                      const Text('SMS running low', style: TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (onTopUp != null)
                FilledButton(
                  onPressed: onTopUp,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Top up →'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
