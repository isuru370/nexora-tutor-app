import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/sms_sender/presentation/widgets/sms_status_card.dart';

final _rs = NumberFormat('#,##0.00');

String _money(double? v) => v == null ? '—' : 'රු. ${_rs.format(v)}';

const _title = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy);

/// Bank account and the amount.
class SmsPayCard extends StatelessWidget {
  const SmsPayCard({super.key, required this.pricing, required this.senderName});

  final SmsPricing pricing;
  final String senderName;

  @override
  Widget build(BuildContext context) {
    final bank = pricing.bank;

    return SmsBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('1. මෙම ගිණුමට ගෙවන්න', style: _title),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ගෙවිය යුතු මුදල', style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                Text(_money(pricing.senderIdFee), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!bank.isSet)
            const Text('බැංකු විස්තර තවම දාලා නැහැ. කරුණාකර Nexora අමතන්න.', style: TextStyle(color: AppColors.danger))
          else ...[
            SmsBankRow('බැංකුව', bank.bankName),
            SmsBankRow('ශාඛාව', bank.branch),
            SmsBankRow('ගිණුම් හිමියා', bank.accountName),
            SmsBankRow('ගිණුම් අංකය', bank.accountNumber, copy: true),
            const SizedBox(height: 8),
            Text(
              'ගෙවීමේ සටහනට (reference) "$senderName" ලියන්න.',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class SmsBankRow extends StatelessWidget {
  const SmsBankRow(this.label, this.value, {super.key, this.copy = false});

  final String label;
  final String? value;
  final bool copy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(
            child: Text(
              value ?? '—',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: copy ? 17 : 15),
            ),
          ),
          if (copy && value != null)
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value!));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ගිණුම් අංකය copy කළා.')));
              },
            ),
        ],
      ),
    );
  }
}

class SmsReceiptRules extends StatelessWidget {
  const SmsReceiptRules({super.key});

  @override
  Widget build(BuildContext context) {
    return const SmsBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('2. රිසිට්පත යවන්න', style: _title),
          SizedBox(height: 8),
          Text(
            '• රිසිට්පතේ ගෙවූ මුදල, දිනය සහ ගිණුම් අංකය පැහැදිලිව පෙනෙන්න ඕනේ.\n'
            '• බොඳ වූ, අඳුරු හෝ කපා දැමූ ඡායාරූප පිළිගන්නේ නැහැ.\n'
            '• හොඳ එළියක තියලා, රිසිට්පත මුළුමනින්ම පෙනෙන්න ඡායාරූපය ගන්න.',
            style: TextStyle(color: AppColors.navy, height: 1.6),
          ),
        ],
      ),
    );
  }
}
