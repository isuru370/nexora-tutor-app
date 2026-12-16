import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/sms_sender/data/models/sms_balance.dart';

/// Top-ups sent to Nexora and every + / - of the balance
class SmsHistoryList extends StatelessWidget {
  const SmsHistoryList({super.key, required this.sms});

  final SmsBalance sms;

  static final _n = NumberFormat('#,##0');
  static final _when = DateFormat('d MMM, h:mm a');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (sms.topups.isNotEmpty) ...[
          const Text('Your top-ups', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
          for (final t in sms.topups)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Rs. ${t.amount.toStringAsFixed(2)} → ${_n.format(t.sms)} SMS', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text([if (t.uploadedAt != null) DateFormat('d MMM yyyy').format(t.uploadedAt!), if (t.note != null) t.note!].join(' · ')),
              trailing: _chip(t.status),
            ),
          const SizedBox(height: 12),
        ],
        const Text('History', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
        if (sms.history.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('No SMS yet.', style: TextStyle(color: AppColors.muted)))
        else
          for (final h in sms.history)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(h.label + (h.type == 'send' && h.reference != null ? ' · ${h.reference}' : '')),
              subtitle: h.at == null ? null : Text(_when.format(h.at!)),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${h.sms > 0 ? '+' : ''}${_n.format(h.sms)}',
                      style: TextStyle(fontWeight: FontWeight.w800, color: h.sms > 0 ? AppColors.success : AppColors.navy)),
                  Text('${_n.format(h.balance)} left', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
      ],
    );
  }

  static Widget _chip(String status) {
    final (String label, Color color) = switch (status) {
      'approved' => ('Added', AppColors.success),
      'rejected' => ('Not clear', AppColors.danger),
      _ => ('Checking', AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
    );
  }
}
