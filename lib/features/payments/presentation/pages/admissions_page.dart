import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/domain/usecases/payment_usecases.dart';

final _rs = NumberFormat('#,##0.00');

/// Tutor settings: admission items (name, amount, active).
class AdmissionsPage extends StatefulWidget {
  const AdmissionsPage({super.key});

  @override
  State<AdmissionsPage> createState() => _AdmissionsPageState();
}

class _AdmissionsPageState extends State<AdmissionsPage> {
  List<Admission> _list = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await sl<GetAdmissions>()();
      if (mounted) {
        setState(() {
          _list = list;
          _error = null;
        });
      }
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(Admission admission) async {
    try {
      await sl<SaveAdmission>()(admission);
      await _load();
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  Future<void> _edit([Admission? existing]) async {
    final result = await showDialog<Admission>(
      context: context,
      builder: (_) => _AdmissionDialog(existing: existing),
    );
    if (result != null) await _save(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admissions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New admission'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          children: [
            const Text(
              'What a new student pays when they join (e.g. Admission fee, Card fee). '
              'Only active ones show when you add a student.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.danger)),
            if (_loading && _list.isEmpty) const Center(child: CircularProgressIndicator()),
            if (!_loading && _list.isEmpty && _error == null)
              const Text('No admissions yet.', style: TextStyle(color: AppColors.muted)),
            for (final a in _list)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => _edit(a),
                  title: Text(a.name, style: TextStyle(color: a.isActive ? AppColors.navy : AppColors.muted)),
                  subtitle: Text('Rs. ${_rs.format(a.amount)} · ${a.type.label}'),
                  trailing: Switch(value: a.isActive, onChanged: (on) => _save(a.copyWith(isActive: on))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdmissionDialog extends StatefulWidget {
  const _AdmissionDialog({this.existing});

  final Admission? existing;

  @override
  State<_AdmissionDialog> createState() => _AdmissionDialogState();
}

class _AdmissionDialogState extends State<_AdmissionDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late AdmissionType _type = widget.existing?.type ?? AdmissionType.newStudent;
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.amount.toStringAsFixed(widget.existing!.amount % 1 == 0 ? 0 : 2),
  );

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New admission' : 'Edit admission'),
      // Scrolls when the keyboard is open (no overflow)
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name (e.g. Admission fee)')),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (Rs.)'),
            ),
            const SizedBox(height: 16),
            const Align(alignment: Alignment.centerLeft, child: Text('Used for')),
            const SizedBox(height: 6),
            SegmentedButton<AdmissionType>(
              segments: [
                for (final t in AdmissionType.values) ButtonSegment(value: t, label: Text(t.label)),
              ],
              selected: {_type},
              onSelectionChanged: (v) => setState(() => _type = v.first),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final amount = double.tryParse(_amount.text.trim());
            if (_name.text.trim().isEmpty || amount == null) return;
            Navigator.pop(
              context,
              Admission(
                id: widget.existing?.id,
                name: _name.text.trim(),
                amount: amount,
                type: _type,
                isActive: widget.existing?.isActive ?? true,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
