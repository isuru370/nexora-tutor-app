import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';

final _rs = NumberFormat('#,##0.00');

/// The receipt on screen (Bluetooth printing comes in the print step).
class ReceiptPage extends StatelessWidget {
  const ReceiptPage({super.key, required this.receipt, this.nextLabel = 'Done'});

  final Receipt receipt;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!receipt.isSynced)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Saved on this phone (no internet). The RCE number comes when it is sent.',
                style: TextStyle(color: AppColors.navy),
              ),
            ),
          ReceiptCard(receipt: receipt),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(nextLabel)),
        ],
      ),
    );
  }
}

/// Looks like the printed 58 mm receipt
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.receipt});

  final Receipt receipt;

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', color: Colors.black, fontSize: 13);
    Widget row(String l, String r, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(l, style: mono.copyWith(fontWeight: bold ? FontWeight.w800 : null))),
              Text(r, style: mono.copyWith(fontWeight: bold ? FontWeight.w800 : null)),
            ],
          ),
        );
    const line = Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Divider(color: Colors.black54, height: 1));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(receipt.tutorName ?? 'Receipt', style: mono.copyWith(fontSize: 16, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
          Text('RECEIPT', style: mono),
          line,
          row('No', receipt.receiptNo ?? receipt.offlineReceiptNo ?? '—', bold: true),
          if (receipt.receiptNo != null && receipt.offlineReceiptNo != null) row('Phone no', receipt.offlineReceiptNo!),
          row('Date', DateFormat('yyyy-MM-dd hh:mm a').format(receipt.paidAt)),
          row('Student', receipt.studentName),
          if (receipt.cardNumber != null) row('Card', receipt.cardNumber!),
          line,
          for (final i in receipt.items) row('${i.description}${i.duplicate ? ' (duplicate)' : ''}', _rs.format(i.amount)),
          line,
          row('TOTAL Rs.', _rs.format(receipt.total), bold: true),
          if (receipt.paymentMethod != 'cash') row('Paid by', paymentMethods[receipt.paymentMethod] ?? receipt.paymentMethod),
          if ((receipt.referenceNo ?? '').isNotEmpty) row('Ref', receipt.referenceNo!),
          if (receipt.cancelled) Text('*** CANCELLED ***', style: mono.copyWith(fontWeight: FontWeight.w800)),
          line,
          Text('Thank you!', style: mono),
        ],
      ),
    );
  }
}
