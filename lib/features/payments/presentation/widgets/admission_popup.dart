import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/receipt_page.dart';

final _rs = NumberFormat('#,##0.00');

/// What the tutor chose at the end of the popup.
enum AfterSaveAction {
  /// Go on: add the student to a class
  addToClass,

  /// Clear the form and add another student
  newStudent,
}

/// On the "New student" page, right after Save (the page stays open):
///   1. tick the admissions paid now, Submit
///   2. the receipt in the same popup: Print / Add to class / Cancel
/// Cancel = clear the form for the next student.
Future<AfterSaveAction> showAfterStudentSaved(BuildContext context, Student student) async {
  final action = await showDialog<AfterSaveAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AfterSavePopup(student: student),
  );
  return action ?? AfterSaveAction.newStudent;
}

/// "Pay admission" later (student page): only the paying part
Future<Receipt?> showAdmissionPopup(BuildContext context, Student student) async {
  Receipt? paid;
  await showDialog<AfterSaveAction>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AfterSavePopup(student: student, payOnly: true, onPaid: (r) => paid = r),
  );
  return paid;
}

class _AfterSavePopup extends StatefulWidget {
  const _AfterSavePopup({required this.student, this.payOnly = false, this.onPaid});

  final Student student;
  final bool payOnly;
  final ValueChanged<Receipt>? onPaid;

  @override
  State<_AfterSavePopup> createState() => _AfterSavePopupState();
}

class _AfterSavePopupState extends State<_AfterSavePopup> {
  List<Admission>? _admissions; // null = loading
  final _ticked = <int>{};
  bool _busy = false;
  bool _submitted = false;
  Receipt? _receipt;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await sl<GetStudentAdmissions>()(widget.student);
      // Admissions are choices (normal fee / offer): one paid is enough
      final paidOne = list.any((a) => a.paid);
      if (mounted) setState(() => _admissions = paidOne ? const [] : list.where((a) => a.isActive).toList());
    } on Failure catch (f) {
      if (mounted) {
        setState(() {
          _admissions = const [];
          _error = f.message;
        });
      }
    }
  }

  double get _total => (_admissions ?? const <Admission>[])
      .where((a) => _ticked.contains(a.id))
      .fold(0, (t, a) => t + a.amount);

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final receipt = await sl<PayAdmissions>()(
        widget.student,
        _admissions!.where((a) => _ticked.contains(a.id)).toList(),
      );
      if (receipt != null) widget.onPaid?.call(receipt);
      if (!mounted) return;
      if (widget.payOnly) {
        Navigator.pop(context);
        return;
      }
      setState(() {
        _submitted = true;
        _receipt = receipt;
      });
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _print() {
    // The PT-210 Bluetooth printer is set up in the print step
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Printer is not set up yet. (Bluetooth printing comes next.)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admissions = _admissions;
    final showResult = _submitted || (admissions != null && admissions.isEmpty && !widget.payOnly);

    return AlertDialog(
      title: Text(showResult ? '${widget.student.initialName} saved' : 'Admissions for ${widget.student.initialName}'),
      content: SingleChildScrollView(
        child: admissions == null
            ? const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            : showResult
                ? _result()
                : _tickList(admissions),
      ),
      actions: admissions == null
          ? null
          : showResult
              ? [
                  TextButton(onPressed: () => Navigator.pop(context, AfterSaveAction.newStudent), child: const Text('Cancel')),
                  if (_receipt != null) OutlinedButton.icon(onPressed: _print, icon: const Icon(Icons.print_outlined), label: const Text('Print')),
                  FilledButton(onPressed: () => Navigator.pop(context, AfterSaveAction.addToClass), child: const Text('Add to class')),
                ]
              : [
                  if (widget.payOnly) TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Later')),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Submit'),
                  ),
                ],
    );
  }

  Widget _tickList(List<Admission> admissions) {
    if (admissions.isEmpty) {
      return Text(_error ?? 'Every admission is paid.', style: const TextStyle(color: AppColors.muted));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tick what is paid now. Nothing paid: just press Submit.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 8),
        for (final a in admissions)
          CheckboxListTile(
            value: _ticked.contains(a.id),
            onChanged: _busy
                ? null
                : (on) => setState(() {
                      if (on == true) {
                        _ticked.add(a.id!);
                      } else {
                        _ticked.remove(a.id);
                      }
                    }),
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
    );
  }

  Widget _result() {
    final receipt = _receipt;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (receipt == null)
          const Text('No admission paid now.', style: TextStyle(color: AppColors.muted))
        else ...[
          if (!receipt.isSynced)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Saved on this phone (no internet). The RCE number comes when it is sent.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
          ReceiptCard(receipt: receipt),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: AppColors.danger)),
        ],
      ],
    );
  }
}
