import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';

final _rs = NumberFormat('#,##0.00');

/// Change the fee for one class: a fee option (Normal / Half ...) or a free
/// card. Returns the saved enrollment, or null.
Future<Enrollment?> showChangeFeeSheet(BuildContext context, Enrollment enrollment, List<FeeOption> options) =>
    showModalBottomSheet<Enrollment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ChangeFeeSheet(enrollment: enrollment, options: options),
    );

class _ChangeFeeSheet extends StatefulWidget {
  const _ChangeFeeSheet({required this.enrollment, required this.options});

  final Enrollment enrollment;
  final List<FeeOption> options;

  @override
  State<_ChangeFeeSheet> createState() => _ChangeFeeSheetState();
}

class _ChangeFeeSheetState extends State<_ChangeFeeSheet> {
  late bool _free = widget.enrollment.freeCard;
  late FeeOption? _option = widget.options.where((o) => o.id == widget.enrollment.feeOptionId).firstOrNull ??
      widget.options.where((o) => o.isDefault).firstOrNull ??
      widget.options.firstOrNull;
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() => (_saving = true, _error = null));
    try {
      final saved = await sl<ChangeEnrollmentFee>()(widget.enrollment, feeOption: _option, freeCard: _free);
      if (mounted) Navigator.pop(context, saved);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.enrollment;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Change the fee', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 2),
            Text('${e.className} · ${e.categoryName}', style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const Key('free-card'),
              contentPadding: EdgeInsets.zero,
              value: _free,
              onChanged: _saving ? null : (v) => setState(() => _free = v),
              title: const Text('Free card', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Nothing to pay'),
            ),
            if (!_free)
              for (final o in widget.options)
                ListTile(
                  key: Key('fee-${o.id}'),
                  contentPadding: EdgeInsets.zero,
                  onTap: _saving ? null : () => setState(() => _option = o),
                  leading: Icon(
                    o == _option ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: o == _option ? AppColors.cyanDark : AppColors.muted,
                  ),
                  title: Text(o.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text('Rs. ${_rs.format(o.amount)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                ),
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
              child: const Text(
                'Counts from today. Months and days before today stay as they were, and old receipts do not change.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ),
            const SizedBox(height: 14),
            FilledButton(
              key: const Key('save-fee'),
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
