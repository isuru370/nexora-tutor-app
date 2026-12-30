import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/files/report_files.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/expense_sheet.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/monthly_profit_pdf.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/phone_report_widgets.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/profit_widgets.dart';

/// Monthly profit: the month's class fees per class (paid %, institute
/// share, your share), the money taken, expenses (add / change / delete)
/// and the profit. PDF to share or save. Needs internet.
class MonthlyProfitPage extends StatefulWidget {
  const MonthlyProfitPage({super.key});

  @override
  State<MonthlyProfitPage> createState() => _MonthlyProfitPageState();
}

class _MonthlyProfitPageState extends State<MonthlyProfitPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  MonthlyProfit? _data;
  String? _error;
  bool _loading = false;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool get _isThisMonth => _month.year == DateTime.now().year && _month.month == DateTime.now().month;

  Future<void> _load() async {
    setState(() => (_loading = true, _error = null));
    try {
      final d = await sl<GetMonthlyProfit>()(_month);
      if (mounted) setState(() => _data = d);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => (_data = null, _error = f.type == FailureType.network ? 'Connect to the internet to see this page.' : f.message));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _move(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
    _load();
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _month,
      firstDate: DateTime(DateTime.now().year - 3),
      lastDate: DateTime.now(),
      helpText: 'Pick any day of the month',
    );
    if (picked == null) return;
    setState(() => _month = DateTime(picked.year, picked.month));
    _load();
  }

  Future<void> _expense([Expense? e]) async {
    final d = _data;
    if (d == null) return;
    final saved = await showExpenseSheet(context, month: _month, categories: d.categories, canAdd: d.canAdd, expense: e);
    if (saved) _load();
  }

  Future<void> _delete(Expense e) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this expense?'),
        content: Text('${e.category} · ${rs(e.amount)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await sl<DeleteExpense>()(e);
      _load();
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  Future<void> _pdf(String action) async {
    final d = _data;
    if (d == null) return;
    setState(() => _sharing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildMonthlyProfitPdf(d, tutor: context.read<AuthCubit>().state.session?.tenant.name);
      final name = safeFileName('Monthly profit ${d.monthLabel}');
      if (mounted) setState(() => _sharing = false);
      if (action == 'share') {
        await shareFile(bytes, '$name.pdf', 'application/pdf', text: 'Monthly profit · ${d.monthLabel}');
      } else if (action == 'image') {
        await sharePdfAsImages(bytes, name, text: 'Monthly profit · ${d.monthLabel}');
      } else {
        await printOrSavePdf(bytes, name);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not make the PDF: $e')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly profit'),
        actions: [
          if (d != null)
            _sharing
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  )
                : PopupMenuButton<String>(
                    key: const Key('profit-pdf'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    tooltip: 'PDF',
                    onSelected: _pdf,
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'share', child: ListTile(leading: Icon(Icons.share), title: Text('Share PDF'))),
                      PopupMenuItem(value: 'image', child: ListTile(leading: Icon(Icons.image_outlined), title: Text('Share as picture'))),
                      PopupMenuItem(value: 'save', child: ListTile(leading: Icon(Icons.download), title: Text('Save / print PDF'))),
                    ],
                  ),
        ],
      ),
      floatingActionButton: d == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('add-expense'),
              onPressed: d.canAdd > 0 ? () => _expense() : null,
              backgroundColor: d.canAdd > 0 ? null : AppColors.muted,
              icon: const Icon(Icons.add),
              label: const Text('Add expense'),
            ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            // ‹ December 2026 ›
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
              child: Row(children: [
                IconButton(key: const Key('profit-prev'), onPressed: _loading ? null : () => _move(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: InkWell(
                    onTap: _loading ? null : _pickMonth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(children: [
                        Text(DateFormat('MMMM yyyy').format(_month),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 16)),
                        const Text('Tap to pick a month', style: TextStyle(fontSize: 11, color: AppColors.muted)),
                      ]),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('profit-next'),
                  onPressed: _loading || _isThisMonth ? null : () => _move(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            if (_loading && d == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              ReportNote(icon: Icons.cloud_off, text: _error!, onRetry: _load)
            else if (d != null) ...[
              ProfitHero(p: d),

              // Fees per class
              ProfitBox(
                title: 'Class fees · ${d.feesPercent == null ? '-' : '${d.feesPercent!.round()}%'} paid',
                child: d.classes.isEmpty
                    ? const Padding(padding: EdgeInsets.all(14), child: Text('No students in a class this month.'))
                    : Column(children: [
                        for (var i = 0; i < d.classes.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          ProfitClassRow(c: d.classes[i]),
                        ],
                      ]),
              ),

              // Money
              ProfitBox(
                title: 'Money taken',
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(children: [
                    ProfitLine('Class fees', d.money.classFees),
                    ProfitLine('Admissions', d.money.admissions),
                    if (d.money.cards > 0) ProfitLine('Card replace', d.money.cards),
                    ProfitLine('Total taken', d.money.total, bold: true),
                    if (d.money.institute > 0) ProfitLine('Institute share', d.money.institute, color: AppColors.warning, minus: true),
                    ProfitLine('Your income', d.money.income, color: AppColors.success, bold: true),
                    ProfitLine('Expenses', d.money.expenses, color: AppColors.danger, minus: true),
                    const Divider(height: 10, indent: 14, endIndent: 14),
                    ProfitLine('Profit', d.money.profit, color: d.money.profit < 0 ? AppColors.danger : AppColors.navy, bold: true),
                  ]),
                ),
              ),

              // Expenses
              ProfitBox(
                title: 'Expenses',
                action: Text('Can add ${rs(d.canAdd)}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                child: d.expenses.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('No expenses this month. Tap "Add expense".', style: TextStyle(color: AppColors.muted)),
                      )
                    : Column(children: [
                        for (var i = 0; i < d.expenses.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          ExpenseTile(e: d.expenses[i], onTap: () => _expense(d.expenses[i]), onDelete: () => _delete(d.expenses[i])),
                        ],
                      ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
