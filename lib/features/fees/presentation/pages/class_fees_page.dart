import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/card_number.dart';
import '../../../payments/presentation/pages/receipt_page.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/domain/usecases/student_usecases.dart';
import '../../../students/presentation/pages/card_scanner_page.dart';
import '../../../students/presentation/widgets/student_avatar.dart';
import '../../domain/fees.dart';

final _rs = NumberFormat('#,##0.00');

/// Drawer "Class fees": find the student (search or scan), then pay.
class FeeStudentPickerPage extends StatefulWidget {
  const FeeStudentPickerPage({super.key});

  @override
  State<FeeStudentPickerPage> createState() => _FeeStudentPickerPageState();
}

class _FeeStudentPickerPageState extends State<FeeStudentPickerPage> {
  List<Student> _all = const [];
  String _query = '';
  bool _loading = true;
  String? _error;
  late final Future<void> _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = _load();
    // Payments start with the camera: scan the card first, search only if needed
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _load() async {
    try {
      final list = await sl<GetStudents>()();
      if (mounted) setState(() => (_all = list.students, _loading = false));
    } on Failure catch (f) {
      if (mounted) setState(() => (_error = f.message, _loading = false));
    }
  }

  List<Student> get _shown {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return _all.where((s) {
      return s.initialName.toLowerCase().contains(q) ||
          s.cardNumber.toLowerCase().contains(q) ||
          (digits.length >= 3 && s.guardianMobile.contains(digits.startsWith('0') ? digits.substring(1) : digits));
    }).toList();
  }

  Future<void> _scan() async {
    final number = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const CardScannerPage()));
    final card = CardNumber.normalize(number);
    if (card == null || !mounted) return;
    await _loaded;
    if (!mounted) return;
    final found = _all.where((s) => s.cardNumber == card).firstOrNull;
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No student has $card.')));
      return;
    }
    _open(found);
  }

  void _open(Student s) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s)));

  @override
  Widget build(BuildContext context) {
    final list = _shown;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class fees'),
        actions: [IconButton(tooltip: 'Scan the card', onPressed: _scan, icon: const Icon(Icons.qr_code_scanner))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name, card or parent\'s mobile'),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final s = list[i];
                          return ListTile(
                            leading: StudentAvatar(student: s, size: 40),
                            title: Text(s.initialName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text([s.cardNumber, if ((s.grade ?? '').isNotEmpty) 'Grade ${s.grade}'].join('  •  ')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open(s),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

/// One student's classes: tick months / days, how it was paid, Pay -> receipt.
class ClassFeesPage extends StatefulWidget {
  const ClassFeesPage({super.key, required this.student});

  final Student student;

  @override
  State<ClassFeesPage> createState() => _ClassFeesPageState();
}

class _ClassFeesPageState extends State<ClassFeesPage> {
  StudentFees? _fees;
  String? _error;
  bool _busy = false;
  final Map<String, FeePick> _picked = {};
  String _method = 'cash';
  final _reference = TextEditingController();

  double get _total => _picked.values.fold(0.0, (t, p) => t + p.amount);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final fees = await sl<GetStudentFees>()(widget.student);
      if (mounted) setState(() => _fees = fees);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    }
  }

  void _toggle(FeePick pick) => setState(() {
        if (_picked.remove(pick.key) == null) _picked[pick.key] = pick;
      });

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final receipt = await sl<PayClassFees>()(
        widget.student,
        _picked.values.toList(),
        method: _method,
        reference: _reference.text,
      );
      if (!mounted) return;
      _picked.clear();
      _reference.clear();
      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReceiptPage(receipt: receipt)));
      await _load();
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final fees = _fees;

    return Scaffold(
      appBar: AppBar(title: const Text('Class fees')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Card(
              child: ListTile(
                leading: StudentAvatar(student: s, size: 44),
                title: Text(s.initialName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text([s.cardNumber, if ((s.grade ?? '').isNotEmpty) 'Grade ${s.grade}'].join('  •  ')),
              ),
            ),
            if (fees?.offline == true)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('No internet: from the copy on this phone. Payments are sent later.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning)),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Column(children: [
                  Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
                  TextButton(onPressed: _load, child: const Text('Try again')),
                ]),
              )
            else if (fees == null)
              const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator()))
            else if (fees.classes.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 32),
                child: Text('Not in a class yet.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              )
            else
              for (final c in fees.classes) _classCard(c),
          ],
        ),
      ),
      bottomNavigationBar: _picked.isEmpty ? null : _payBar(),
    );
  }

  Widget _classCard(FeeClass c) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy))),
                _chip(
                  c.freeCard ? 'Free card' : (c.due == 0 ? 'All paid' : '${c.due} not paid'),
                  c.freeCard ? AppColors.cyanDark : (c.due == 0 ? AppColors.success : AppColors.warning),
                ),
              ],
            ),
            Text(
              [
                c.monthly ? 'Monthly' : 'Per class day',
                if (!c.freeCard) '${c.feeOptionName ?? ''} Rs. ${_rs.format(c.amount)}',
                if (c.lastPaid != null) 'Last paid: ${c.lastPaid}',
              ].join('  •  '),
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            if (c.monthly)
              Wrap(spacing: 8, runSpacing: 8, children: [for (final m in c.months) _monthTile(c, m)])
            else if (c.days.isEmpty)
              const Text('No class days came yet.', style: TextStyle(color: AppColors.muted))
            else
              Wrap(spacing: 8, runSpacing: 8, children: [for (final d in c.days) _dayTile(c, d)]),
          ],
        ),
      ),
    );
  }

  Widget _monthTile(FeeClass c, FeeMonth m) {
    final pick = FeePick(enrollmentId: c.enrollmentId, month: m.month, amount: c.amount, description: '${c.name} · ${m.label}');
    final picked = _picked[pick.key];
    final (Color color, String text) = switch (m.status) {
      _ when picked != null => (AppColors.navy, 'Paying now'),
      FeeStatus.paid => (AppColors.success, 'Paid ${m.receiptNo ?? ''}'),
      FeeStatus.due => (AppColors.warning, 'Not paid'),
      FeeStatus.advance => (AppColors.muted, 'Advance'),
      FeeStatus.noAttendance => (AppColors.muted, 'No attendance'),
      FeeStatus.free => (AppColors.cyanDark, 'Free'),
    };

    return _tile(
      width: 150,
      color: color,
      selected: picked != null,
      onTap: m.canPay && !c.freeCard ? () => _toggle(pick) : null,
      children: [
        Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(text, style: TextStyle(fontSize: 11, color: picked != null ? Colors.white : color), overflow: TextOverflow.ellipsis),
        Text('${m.attendance} ${m.attendance == 1 ? 'day' : 'days'} came',
            style: TextStyle(fontSize: 11, color: picked != null ? Colors.white70 : AppColors.muted)),
        if (picked != null)
          Row(children: [
            SizedBox(
              height: 28,
              width: 28,
              child: Checkbox(
                value: picked.tute,
                onChanged: (v) => setState(() => _picked[pick.key] = picked.withTute(v ?? false)),
                side: const BorderSide(color: Colors.white),
              ),
            ),
            const Text('Give tute', style: TextStyle(fontSize: 11, color: Colors.white)),
          ])
        else if (m.status == FeeStatus.paid && m.tute)
          const Text('📘 Tute given', style: TextStyle(fontSize: 11)),
      ],
    );
  }

  Widget _dayTile(FeeClass c, FeeDay d) {
    final pick = FeePick(enrollmentId: c.enrollmentId, sessionId: d.sessionId, amount: c.amount, description: '${c.name} · ${d.label}');
    final picked = _picked.containsKey(pick.key);
    final color = picked ? AppColors.navy : (d.status == FeeStatus.paid ? AppColors.success : AppColors.warning);
    return _tile(
      width: 150,
      color: color,
      selected: picked,
      onTap: d.canPay && !c.freeCard ? () => _toggle(pick) : null,
      children: [
        Text(d.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(picked ? 'Paying now' : (d.status == FeeStatus.paid ? 'Paid ${d.receiptNo ?? ''}' : 'Not paid'),
            style: TextStyle(fontSize: 11, color: picked ? Colors.white : color)),
      ],
    );
  }

  Widget _tile({required double width, required Color color, required bool selected, VoidCallback? onTap, required List<Widget> children}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? AppColors.navy : color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.navy : color.withValues(alpha: 0.35)),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: selected ? Colors.white : AppColors.navy),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ),
    );
  }

  Widget _chip(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      );

  Widget _payBar() {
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
                    value: _method,
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Paid by', isDense: true),
                    items: [for (final e in paymentMethods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) => setState(() => _method = v ?? 'cash'),
                  ),
                ),
                if (_method != 'cash') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _reference,
                      decoration: const InputDecoration(labelText: 'Reference', isDense: true),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _busy ? null : _pay,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('Pay Rs. ${_rs.format(_total)}  (${_picked.length})'),
            ),
          ],
        ),
      ),
    );
  }
}
