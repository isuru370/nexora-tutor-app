import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';

/// Add (no [expense]) or change an expense of [month]. Returns true when saved.
Future<bool> showExpenseSheet(
  BuildContext context, {
  required DateTime month,
  required List<String> categories,
  required double canAdd,
  Expense? expense,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ExpenseSheet(month: month, categories: categories, canAdd: canAdd, expense: expense),
    ) ??
    false;

class _ExpenseSheet extends StatefulWidget {
  const _ExpenseSheet({required this.month, required this.categories, required this.canAdd, this.expense});

  final DateTime month;
  final List<String> categories;
  final double canAdd;
  final Expense? expense;

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  late String? _category = widget.expense?.category ?? widget.categories.firstOrNull;
  late final _amount = TextEditingController(text: widget.expense == null ? '' : widget.expense!.amount.toStringAsFixed(0));
  late final _note = TextEditingController(text: widget.expense?.description ?? '');
  late DateTime _date = widget.expense?.date ?? _defaultDate();
  bool _saving = false;
  String? _error;

  /// Today when it is in the month, otherwise the month's last day
  DateTime _defaultDate() {
    final now = DateTime.now();
    final last = DateTime(widget.month.year, widget.month.month + 1, 0);
    return now.year == widget.month.year && now.month == widget.month.month ? DateTime(now.year, now.month, now.day) : last;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final first = DateTime(widget.month.year, widget.month.month);
    final last = DateTime(widget.month.year, widget.month.month + 1, 0);
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: first, lastDate: last);
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    setState(() => (_saving = true, _error = null));
    try {
      await sl<SaveExpense>()(
        Expense(
          id: widget.expense?.id,
          date: _date,
          category: _category ?? '',
          amount: double.tryParse(_amount.text.trim()) ?? 0,
          description: _note.text,
        ),
        canAdd: widget.canAdd,
        oldAmount: widget.expense?.amount ?? 0,
      );
      if (mounted) Navigator.pop(context, true);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final max = widget.canAdd + (widget.expense?.amount ?? 0);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.expense == null ? 'Add expense' : 'Change expense',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('expense-category'),
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'For'),
              items: [for (final c in {...widget.categories, if (_category != null) _category!}) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('expense-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: 'Rs. ',
                helperText: 'Up to Rs. ${NumberFormat('#,##0.00').format(max)} this month',
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Date', suffixIcon: Icon(Icons.edit_calendar_outlined)),
                child: Text(DateFormat('EEE, d MMM yyyy').format(_date)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('save-expense'),
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: _saving
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ]),
        ),
      ),
    );
  }
}
