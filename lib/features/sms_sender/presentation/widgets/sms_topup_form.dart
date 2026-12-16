import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';

/// Bank details, the amount paid (shows the SMS it buys) and the receipt photo
class SmsTopupForm extends StatelessWidget {
  const SmsTopupForm({
    super.key,
    required this.sms,
    required this.amount,
    required this.receipt,
    required this.busy,
    required this.onPickReceipt,
    required this.onSend,
  });

  final SmsBalance sms;
  final TextEditingController amount;

  /// base64 photo, or null
  final String? receipt;
  final bool busy;
  final VoidCallback onPickReceipt;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final bank = sms.bank;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Top up', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 4),
            const Text('1. Pay to the account below. 2. Send the amount and the receipt. The SMS are added when Nexora checks it.',
                style: TextStyle(fontSize: 13, color: AppColors.muted)),
            if ((bank.accountNumber ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  [bank.bankName, bank.branch, bank.accountName, bank.accountNumber].whereType<String>().where((v) => v.isNotEmpty).join('\n'),
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy, height: 1.5),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: InputDecoration(labelText: 'Amount paid', hintText: sms.min.toStringAsFixed(0), prefixText: 'Rs. '),
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: amount,
              builder: (_, value, __) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.sms_outlined, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'SMS you get: ${NumberFormat('#,##0').format(sms.smsFor(double.tryParse(value.text) ?? 0))}',
                        style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy ? null : onPickReceipt,
              icon: Icon(receipt == null ? Icons.add_a_photo_outlined : Icons.check_circle, color: receipt == null ? null : AppColors.success),
              label: Text(receipt == null ? 'Receipt photo' : 'Receipt added ✓ (change)'),
            ),
            if (receipt != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(base64Decode(receipt!), height: 140, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 12),
            LoadingButton(label: 'Send the receipt', loading: busy, onPressed: onSend),
          ],
        ),
      ),
    );
  }
}
