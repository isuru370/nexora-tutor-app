import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/receipt_page.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/pages/card_scanner_page.dart';
import 'package:nexora_tutor/features/cards/data/models/card_replace.dart';
import 'package:nexora_tutor/features/cards/domain/usecases/card_replace_usecases.dart';

final _rs = NumberFormat('#,##0.00');

/// Replace card (needs internet):
///   card now (scan / type) -> new card (scan / type) -> reason -> fee or free -> Submit
/// Returns the student with the new card (or null).
class ReplaceCardPage extends StatefulWidget {
  const ReplaceCardPage({super.key, this.oldCard});

  /// From the student's page: the card is already known
  final String? oldCard;

  @override
  State<ReplaceCardPage> createState() => _ReplaceCardPageState();
}

class _ReplaceCardPageState extends State<ReplaceCardPage> {
  late final _old = TextEditingController(text: widget.oldCard);
  final _new = TextEditingController();
  final _note = TextEditingController();

  Student? _student;
  ReplaceReason? _reason;
  List<Admission> _fees = const [];
  final _ticked = <int>{};
  bool _finding = false;
  bool _saving = false;
  String? _error;
  CardReplaceResult? _done;

  @override
  void initState() {
    super.initState();
    _loadFees();
    if (widget.oldCard != null) _find();
  }

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadFees() async {
    try {
      final list = await sl<GetAdmissions>()();
      if (mounted) {
        setState(() => _fees = list.where((a) => a.isActive && a.type == AdmissionType.cardReplace).toList());
      }
    } on Failure catch (_) {
      // no fees shown: the card is given free
    }
  }

  Future<void> _scan(TextEditingController into, {bool find = false}) async {
    final number = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const CardScannerPage()));
    if (number == null || !mounted) return;
    into.text = number;
    if (find) await _find();
  }

  Future<void> _find() async {
    setState(() {
      _finding = true;
      _error = null;
      _student = null;
    });
    try {
      final student = await sl<FindStudentByCard>()(_old.text);
      if (mounted) setState(() => _student = student);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await sl<ReplaceCardWithReason>()(
        oldCard: _old.text,
        newCard: _new.text,
        reason: _reason,
        note: _note.text,
        fees: _fees.where((f) => _ticked.contains(f.id)).toList(),
      );
      if (mounted) setState(() => _done = result);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Replace card')),
      body: _done != null ? _result(_done!) : _form(),
    );
  }

  Widget _form() {
    final total = _fees.where((f) => _ticked.contains(f.id)).fold<double>(0, (t, f) => t + f.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // 1. Card now
        const Text('1. Card the student has now', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        const SizedBox(height: 8),
        TextField(
          controller: _old,
          textCapitalization: TextCapitalization.characters,
          onSubmitted: (_) => _find(),
          decoration: InputDecoration(
            hintText: 'ST001',
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(tooltip: 'Find', icon: const Icon(Icons.search), onPressed: _finding ? null : _find),
                IconButton(tooltip: 'Scan', icon: const Icon(Icons.qr_code_scanner), onPressed: () => _scan(_old, find: true)),
              ],
            ),
          ),
        ),
        if (_finding) const LinearProgressIndicator(),
        if (_student != null)
          Card(
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              leading: const Icon(Icons.person, color: AppColors.navy),
              title: Text(_student!.initialName),
              subtitle: Text([
                _student!.cardNumber,
                if (_student!.grade != null) 'Grade ${_student!.grade}',
              ].join(' · ')),
            ),
          ),
        const SizedBox(height: 20),

        // 2. New card
        const Text('2. New card', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        const SizedBox(height: 8),
        TextField(
          controller: _new,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            hintText: 'ST025',
            suffixIcon: IconButton(tooltip: 'Scan', icon: const Icon(Icons.qr_code_scanner), onPressed: () => _scan(_new)),
          ),
        ),
        const SizedBox(height: 20),

        // 3. Reason
        DropdownButtonFormField<ReplaceReason>(
          initialValue: _reason,
          decoration: const InputDecoration(labelText: '3. Reason'),
          items: [for (final r in ReplaceReason.values) DropdownMenuItem(value: r, child: Text(r.label))],
          onChanged: (r) => setState(() => _reason = r),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _note,
          maxLength: 255,
          decoration: InputDecoration(labelText: _reason == ReplaceReason.other ? 'What happened?' : 'Note (optional)'),
        ),
        const SizedBox(height: 8),

        // 4. Fee or free
        const Text('4. Fee', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
        if (_fees.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('No card replace fee is set: the card is given free.', style: TextStyle(color: AppColors.muted)),
          )
        else ...[
          const Text('Tick to take the fee. Not ticked: free.', style: TextStyle(color: AppColors.muted)),
          for (final f in _fees)
            CheckboxListTile(
              value: _ticked.contains(f.id),
              onChanged: (on) => setState(() {
                if (on == true) {
                  _ticked.add(f.id!);
                } else {
                  _ticked.remove(f.id);
                }
              }),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(f.name),
              secondary: Text('Rs. ${_rs.format(f.amount)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: Text(total == 0 ? 'Free' : 'Total Rs. ${_rs.format(total)}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
          ),
        ],
        const SizedBox(height: 16),
        if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 12)],
        LoadingButton(label: 'Replace card', loading: _saving, onPressed: _submit),
        const SizedBox(height: 8),
        const Text(
          'The old card stops working for good. Needs internet.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    );
  }

  Widget _result(CardReplaceResult done) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
          child: Text(
            '${done.student.initialName} now has card ${done.student.cardNumber}.'
            '${done.receipt == null ? ' Given free.' : ''}',
            style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
          ),
        ),
        if (done.receipt != null) ...[
          const SizedBox(height: 16),
          ReceiptCard(receipt: done.receipt!),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Printer is not set up yet. (Bluetooth printing comes next.)')),
            ),
            icon: const Icon(Icons.print_outlined),
            label: const Text('Print'),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: () => Navigator.pop(context, done.student), child: const Text('Done')),
      ],
    );
  }
}
