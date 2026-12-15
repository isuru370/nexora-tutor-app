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

/// One student's classes (Nexora style):
///   header: photo, name, ID, grade
///   each class: this month PAID / UNPAID, last paid, a tick box
///   tap a class: popup with the month (last paid + 1, can change) and its
///   attendance, or the unpaid days; then one Pay for all ticked classes.
class ClassFeesPage extends StatefulWidget {
  const ClassFeesPage({super.key, required this.student, this.pickUnpaid = false});

  final Student student;

  /// From attendance: tick the classes not paid this month
  final bool pickUnpaid;

  @override
  State<ClassFeesPage> createState() => _ClassFeesPageState();
}

class _ClassFeesPageState extends State<ClassFeesPage> {
  StudentFees? _fees;
  String? _error;
  bool _busy = false;
  bool _autoPicked = false;

  /// enrollmentId -> what is paid now (one month, or days)
  final Map<int, List<FeePick>> _picked = {};
  String _method = 'cash';
  final _reference = TextEditingController();

  List<FeePick> get _all => [for (final l in _picked.values) ...l];
  double get _total => _all.fold(0.0, (t, p) => t + p.amount);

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
      if (!mounted) return;
      setState(() {
        _fees = fees;
        if (widget.pickUnpaid && !_autoPicked) {
          _autoPicked = true;
          for (final c in fees.classes) {
            if (_thisMonth(c) == false) {
              final p = _defaultPicks(c);
              if (p.isNotEmpty) _picked[c.enrollmentId] = p;
            }
          }
        }
      });
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    }
  }

  // ----- picks -------------------------------------------------------------

  FeePick _monthPick(FeeClass c, FeeMonth m, {bool tute = false}) =>
      FeePick(enrollmentId: c.enrollmentId, month: m.month, amount: c.amount, description: '${c.name} · ${m.label}', tute: tute);

  FeePick _dayPick(FeeClass c, FeeDay d) =>
      FeePick(enrollmentId: c.enrollmentId, sessionId: d.sessionId, amount: c.amount, description: '${c.name} · ${d.label}');

  /// Ticked without the popup: the next month / the first unpaid day
  List<FeePick> _defaultPicks(FeeClass c) {
    if (c.freeCard) return const [];
    if (c.monthly) {
      final m = c.nextMonth(early: false);
      return m == null ? const [] : [_monthPick(c, m)];
    }
    final d = c.unpaidDays.firstOrNull;
    return d == null ? const [] : [_dayPick(c, d)];
  }

  void _tick(FeeClass c, bool on) {
    if (!on) {
      setState(() => _picked.remove(c.enrollmentId));
      return;
    }
    final p = _defaultPicks(c);
    if (p.isEmpty) {
      _snack(c.freeCard
          ? 'Free card: nothing to pay.'
          : 'This month is paid for ${c.name}. Tap the class to pay a later month early.');
      return;
    }
    setState(() => _picked[c.enrollmentId] = p);
  }

  /// true = paid this month / no day left, false = not paid, null = nothing to show
  bool? _thisMonth(FeeClass c) {
    if (c.freeCard) return null;
    if (c.monthly) {
      final m = c.monthOf(DateTime.now());
      if (m == null) return null;
      return m.status == FeeStatus.paid;
    }
    if (c.days.isEmpty) return null;
    return c.unpaidDays.isEmpty;
  }

  // ----- popup -------------------------------------------------------------

  Future<void> _openClass(FeeClass c) async {
    if (c.freeCard) {
      _snack('Free card: nothing to pay.');
      return;
    }
    final result = await showModalBottomSheet<List<FeePick>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => c.monthly
          ? _MonthSheet(klass: c, current: _picked[c.enrollmentId]?.firstOrNull, pick: _monthPick)
          : _DaySheet(klass: c, current: _picked[c.enrollmentId] ?? const [], pick: _dayPick),
    );
    if (result == null || !mounted) return;
    setState(() => result.isEmpty ? _picked.remove(c.enrollmentId) : _picked[c.enrollmentId] = result);
  }

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      final receipt = await sl<PayClassFees>()(widget.student, _all, method: _method, reference: _reference.text);
      if (!mounted) return;
      _picked.clear();
      _reference.clear();
      await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReceiptPage(receipt: receipt)));
      await _load();
    } on Failure catch (f) {
      _snack(f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ----- page --------------------------------------------------------------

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
            _header(s),
            if (fees?.offline == true)
              const Padding(
                padding: EdgeInsets.only(top: 10),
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
            else ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 18, 4, 2),
                child: Text('Classes', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.navy)),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 0, 4, 4),
                child: Text('Tick to pay. Tap a class to change the month.', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
              for (final c in fees.classes) _classRow(c),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _picked.isEmpty ? null : _payBar(),
    );
  }

  Widget _header(Student s) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            StudentAvatar(student: s, size: 64),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.initialName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text('ID: ${s.cardNumber}', style: const TextStyle(color: AppColors.cyanLight, fontWeight: FontWeight.w600)),
                  if ((s.grade ?? '').isNotEmpty) Text('Grade ${s.grade}', style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _classRow(FeeClass c) {
    final picks = _picked[c.enrollmentId];
    final on = picks != null;
    final now = _thisMonth(c);
    final (String chip, Color color) = c.freeCard
        ? ('FREE CARD', AppColors.cyanDark)
        : now == null
            ? ('—', AppColors.muted)
            : now
                ? (c.monthly ? 'PAID' : 'ALL PAID', AppColors.success)
                : (c.monthly ? 'UNPAID' : '${c.unpaidDays.length} UNPAID', AppColors.danger);

    return Card(
      margin: const EdgeInsets.only(top: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: on ? AppColors.navy : AppColors.border, width: on ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openClass(c),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(value: on, onChanged: c.freeCard ? null : (v) => _tick(c, v ?? false)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.navy)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                          child: Text(chip, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        c.monthly ? 'Monthly' : 'Per class day',
                        if (!c.freeCard) 'Rs. ${_rs.format(c.amount)}',
                      ].join('  •  '),
                      style: const TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                    if (!c.freeCard) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.history, size: 15, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Text('Last paid: ${c.lastPaidLabel ?? 'Never'}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navyMid)),
                        ],
                      ),
                    ],
                    if (on)
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          children: [
                            const Icon(Icons.payments_outlined, size: 16, color: AppColors.navy),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Paying: ${_pickText(c, picks)}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navy),
                              ),
                            ),
                            Text('Rs. ${_rs.format(picks.fold(0.0, (t, p) => t + p.amount))}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.navy)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _pickText(FeeClass c, List<FeePick> picks) {
    if (c.monthly) {
      final p = picks.first;
      final m = c.months.where((m) => m.month == p.month).firstOrNull;
      return '${m?.label ?? p.month}${p.tute ? ' + tute' : ''}';
    }
    return picks.length == 1
        ? (c.days.where((d) => d.sessionId == picks.first.sessionId).firstOrNull?.label ?? '1 day')
        : '${picks.length} days';
  }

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
                    child: TextField(controller: _reference, decoration: const InputDecoration(labelText: 'Reference', isDense: true)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _busy ? null : _pay,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                backgroundColor: AppColors.navy,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              icon: _busy
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.payments_outlined),
              label: Text(
                'Pay Rs. ${_rs.format(_total)}  (${_picked.length} ${_picked.length == 1 ? 'class' : 'classes'})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Monthly class: one month (last paid + 1 at first), its attendance, tute.
class _MonthSheet extends StatefulWidget {
  const _MonthSheet({required this.klass, required this.current, required this.pick});

  final FeeClass klass;
  final FeePick? current;
  final FeePick Function(FeeClass c, FeeMonth m, {bool tute}) pick;

  @override
  State<_MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends State<_MonthSheet> {
  late FeeMonth? _month;
  late bool _tute;

  FeeClass get c => widget.klass;

  @override
  void initState() {
    super.initState();
    final cur = widget.current;
    _month = (cur != null ? c.months.where((m) => m.month == cur.month).firstOrNull : null) ??
        c.nextMonth() ??
        c.months.lastOrNull;
    _tute = cur?.tute ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final m = _month;
    return _Sheet(
      title: c.name,
      subtitle: 'Last paid: ${c.lastPaidLabel ?? 'Never'}  •  Rs. ${_rs.format(c.amount)} a month',
      children: [
        if (c.months.isEmpty)
          const Text('This class has no months yet.', style: TextStyle(color: AppColors.muted))
        else ...[
          DropdownButtonFormField<String>(
            value: m?.month,
            decoration: const InputDecoration(labelText: 'Month', prefixIcon: Icon(Icons.calendar_month_outlined)),
            items: [
              for (final x in c.months)
                DropdownMenuItem(
                  value: x.month,
                  child: Text(
                      switch (x.status) {
                        FeeStatus.paid => '${x.label}  (paid)',
                        FeeStatus.early => '${x.label}  (early)',
                        _ => x.label,
                      },
                      style: TextStyle(color: x.status == FeeStatus.paid ? AppColors.muted : AppColors.navy)),
                ),
            ],
            onChanged: (v) => setState(() => _month = c.months.firstWhere((x) => x.month == v)),
          ),
          if (m != null) ...[
            const SizedBox(height: 14),
            _attendanceBox(m),
            const SizedBox(height: 10),
            if (m.status == FeeStatus.paid)
              _note(Icons.block, AppColors.danger, 'Already paid${m.receiptNo != null ? ' (${m.receiptNo})' : ''}.')
            else if (m.status == FeeStatus.noAttendance || m.attendance == 0 && m.status == FeeStatus.due)
              _note(Icons.warning_amber_rounded, AppColors.warning, 'No attendance in ${m.label}. You can still take the fee.')
            else if (m.status == FeeStatus.early)
              _note(Icons.fast_forward_outlined, AppColors.cyanDark, 'Early payment: ${m.label} has not started yet.'),
            if (m.canPay)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _tute,
                onChanged: (v) => setState(() => _tute = v ?? false),
                title: Text('Give ${m.label} tute'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        ],
      ],
      onRemove: widget.current == null ? null : () => Navigator.pop(context, const <FeePick>[]),
      onOk: m != null && m.canPay ? () => Navigator.pop(context, [widget.pick(c, m, tute: _tute)]) : null,
      okText: m == null ? 'Select' : 'Pay ${m.label} · Rs. ${_rs.format(c.amount)}',
    );
  }

  Widget _attendanceBox(FeeMonth m) {
    final color = m.attendance > 0 ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.how_to_reg_outlined, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text('Attendance in ${m.label}', style: const TextStyle(fontWeight: FontWeight.w600))),
          Text('${m.attendance} ${m.attendance == 1 ? 'day' : 'days'}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

/// Per class day: tick the days that are not paid.
class _DaySheet extends StatefulWidget {
  const _DaySheet({required this.klass, required this.current, required this.pick});

  final FeeClass klass;
  final List<FeePick> current;
  final FeePick Function(FeeClass c, FeeDay d) pick;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late final Set<int> _on;

  FeeClass get c => widget.klass;

  @override
  void initState() {
    super.initState();
    _on = widget.current.isNotEmpty
        ? {for (final p in widget.current) p.sessionId!}
        : {if (c.unpaidDays.firstOrNull case final d?) d.sessionId};
  }

  @override
  Widget build(BuildContext context) {
    final unpaid = c.unpaidDays;
    return _Sheet(
      title: c.name,
      subtitle: 'Last paid: ${c.lastPaidLabel ?? 'Never'}  •  Rs. ${_rs.format(c.amount)} a day',
      children: [
        if (unpaid.isEmpty)
          _note(Icons.check_circle_outline, AppColors.success, 'All class days the student came are paid.')
        else ...[
          Text('Days came, not paid (${unpaid.length})', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          for (final d in unpaid)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _on.contains(d.sessionId),
              onChanged: (v) => setState(() => v == true ? _on.add(d.sessionId) : _on.remove(d.sessionId)),
              title: Text(d.label),
              controlAffinity: ListTileControlAffinity.leading,
            ),
        ],
      ],
      onRemove: widget.current.isEmpty ? null : () => Navigator.pop(context, const <FeePick>[]),
      onOk: _on.isEmpty ? null : () => Navigator.pop(context, [for (final d in unpaid) if (_on.contains(d.sessionId)) widget.pick(c, d)]),
      okText: 'Pay ${_on.length} ${_on.length == 1 ? 'day' : 'days'} · Rs. ${_rs.format(_on.length * c.amount)}',
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.title, required this.subtitle, required this.children, required this.okText, this.onOk, this.onRemove});

  final String title;
  final String subtitle;
  final List<Widget> children;
  final String okText;
  final VoidCallback? onOk;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 16),
              ...children,
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onOk,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: AppColors.navy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(okText, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (onRemove != null)
                TextButton(onPressed: onRemove, child: const Text('Remove from this payment', style: TextStyle(color: AppColors.danger))),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _note(IconData icon, Color color, String text) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
        ],
      ),
    );
