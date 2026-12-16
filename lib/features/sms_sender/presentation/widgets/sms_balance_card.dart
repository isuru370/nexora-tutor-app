import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';

/// "SMS left: 1,399" (red when it is low)
class SmsBalanceCard extends StatelessWidget {
  const SmsBalanceCard({super.key, required this.sms});

  final SmsBalance sms;

  @override
  Widget build(BuildContext context) {
    final color = sms.low ? AppColors.danger : AppColors.navy;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SMS ඉතුරුයි', style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text(NumberFormat('#,##0').format(sms.balance),
              style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800)),
          Text('එක SMS එකක් රු. ${sms.rate.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white70)),
          if (sms.balance == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('ශේෂය 0 යි: දැන් SMS යන්නේ නැහැ. Top up කරන්න.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            )
          else if (sms.low)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('SMS අඩුයි. ඉක්මනින් top up කරන්න.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}
