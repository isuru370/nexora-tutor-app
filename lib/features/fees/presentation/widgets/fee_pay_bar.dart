import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';

final _rs = NumberFormat('#,##0.00');

/// Paid by / reference / Pay button at the bottom of the class fees page
class FeePayBar extends StatelessWidget {
  const FeePayBar({
    super.key,
    required this.method,
    required this.reference,
    required this.busy,
    required this.total,
    required this.classes,
    required this.onMethod,
    required this.onPay,
  });

  final String method;
  final TextEditingController reference;
  final bool busy;
  final double total;
  final int classes;
  final ValueChanged<String> onMethod;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 12)]),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: method,
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Paid by', isDense: true),
                    items: [for (final e in paymentMethods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) => onMethod(v ?? 'cash'),
                  ),
                ),
                if (method != 'cash') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(controller: reference, decoration: const InputDecoration(labelText: 'Reference', isDense: true)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: busy ? null : onPay,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.navy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.payments_outlined),
              label: Text(
                'Pay Rs. ${_rs.format(total)}  (${classes} ${classes == 1 ? 'class' : 'classes'})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
