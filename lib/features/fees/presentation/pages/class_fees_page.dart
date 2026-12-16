import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/receipt_page.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';
import 'package:nexora_tutor/features/fees/domain/usecases/fees_usecases.dart';
import 'package:nexora_tutor/features/fees/presentation/widgets/fee_sheets.dart';
import 'package:nexora_tutor/features/fees/presentation/widgets/fee_class_row.dart';
import 'package:nexora_tutor/features/fees/presentation/widgets/fee_pay_bar.dart';
import 'package:nexora_tutor/features/fees/presentation/widgets/fee_student_header.dart';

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
      final m = c.nextMonth;
      return m == null ? const [] : [_monthPick(c, m)];
    }
    final d = c.nextDay;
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
          : 'The last month of ${c.name} is paid.');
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
          ? FeeMonthSheet(klass: c, current: _picked[c.enrollmentId]?.firstOrNull, pick: _monthPick)
          : FeeDaySheet(klass: c, current: _picked[c.enrollmentId] ?? const [], pick: _dayPick),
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
            FeeStudentHeader(student: s),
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
              for (final c in fees.classes)
                FeeClassRow(
                  klass: c,
                  picks: _picked[c.enrollmentId],
                  now: _thisMonth(c),
                  onOpen: () => _openClass(c),
                  onTick: (on) => _tick(c, on),
                ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: _picked.isEmpty
          ? null
          : FeePayBar(
              method: _method,
              reference: _reference,
              busy: _busy,
              total: _total,
              classes: _picked.length,
              onMethod: (v) => setState(() => _method = v),
              onPay: _pay,
            ),
    );
  }
}
