import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../students/domain/entities/student.dart';
import '../../domain/entities/admission.dart';
import '../../domain/entities/receipt.dart';
import '../../domain/usecases/payment_usecases.dart';

final _rs = NumberFormat('#,##0.00');

/// After a student is added (or "Pay admission" later): tick what is paid now.
/// Returns the receipt, or null when nothing was ticked / no admissions.
Future<Receipt?> showAdmissionPopup(BuildContext context, Student student) async {
  final List<Admission> list;
  try {
    list = (await sl<GetStudentAdmissions>()(student)).where((a) => a.isActive && !a.paid).toList();
  } on Failure catch (f) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    return null;
  }
  if (list.isEmpty || !context.mounted) return null;

  return showDialog<Receipt>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AdmissionPopup(student: student, admissions: list),
  );
}

class _AdmissionPopup extends StatefulWidget {
  const _AdmissionPopup({required this.student, required this.admissions});

  final Student student;
  final List<Admission> admissions;

  @override
  State<_AdmissionPopup> createState() => _AdmissionPopupState();
}

class _AdmissionPopupState extends State<_AdmissionPopup> {
  final _ticked = <int>{};
  bool _busy = false;
  String? _error;

  double get _total => widget.admissions.where((a) => _ticked.contains(a.id)).fold(0, (t, a) => t + a.amount);

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final receipt = await sl<PayAdmissions>()(
        widget.student,
        widget.admissions.where((a) => _ticked.contains(a.id)).toList(),
      );
      if (mounted) Navigator.pop(context, receipt);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Admissions for ${widget.student.initialName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tick what is paid now. Nothing paid: just press Submit.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            for (final a in widget.admissions)
              CheckboxListTile(
                value: _ticked.contains(a.id),
                onChanged: _busy ? null : (on) => setState(() => on == true ? _ticked.add(a.id!) : _ticked.remove(a.id)),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(a.name),
                secondary: Text('Rs. ${_rs.format(a.amount)}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            const Divider(),
            Row(
              children: [
                const Expanded(child: Text('Total now')),
                Text('Rs. ${_rs.format(_total)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Submit'),
        ),
      ],
    );
  }
}
