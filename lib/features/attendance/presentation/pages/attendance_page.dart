import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/card_number.dart';
import '../../../../core/voice/attendance_voice.dart';
import '../../../fees/presentation/pages/class_fees_page.dart';
import '../../../enrollments/presentation/pages/add_to_class_page.dart';
import '../../../students/domain/entities/student.dart';
import '../../../students/presentation/pages/student_form_page.dart';
import '../../../students/presentation/widgets/student_avatar.dart';
import '../../domain/attendance.dart';

/// QR attendance: the camera keeps scanning, one card after another.
///   one open class  -> marked at once + voice
///   two open classes -> the tutor taps the class
///   not open / already marked -> shown + voice
class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  final _voice = AttendanceVoice.instance;

  bool _busy = false;
  String? _lastCard;
  DateTime? _lastAt;
  DateTime? _warnedAt;

  ScanResult? _result;
  ScanIssue? _issue;
  String? _error;

  /// What happened to each class of [_result] (categoryId -> text)
  final Map<int, _Outcome> _outcomes = {};

  @override
  void dispose() {
    _camera.dispose();
    _voice.stop();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      final raw = b.rawValue ?? '';
      final card = CardNumber.fromQr(raw);
      if (card == null) {
        final now = DateTime.now();
        if (raw.trim().isNotEmpty && (_warnedAt == null || now.difference(_warnedAt!).inSeconds >= 3)) {
          _warnedAt = now;
          _snack('මෙය Nexora Tutor කාඩ්පතක් නොවේ. (Not a Nexora Tutor card)');
        }
        continue;
      }
      // The same card stays in front of the camera: once in 4 seconds
      final now = DateTime.now();
      if (card == _lastCard && _lastAt != null && now.difference(_lastAt!).inSeconds < 4) return;
      _lastCard = card;
      _lastAt = now;
      _scan(card);
      return;
    }
  }

  Future<void> _scan(String card) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _issue = null;
      _result = null;
      _outcomes.clear();
    });

    try {
      final result = await sl<ScanCard>()(card);
      if (!mounted) return;
      setState(() => _result = result);

      final toMark = result.openToMark;
      if (toMark.length == 1) {
        await _mark(result.student, toMark.single);
      } else if (toMark.isEmpty) {
        // Nothing to mark: already marked, or not open now
        final already = result.classes.where((c) => c.alreadyMarked).firstOrNull;
        final first = already ?? result.classes.first;
        _voice.announce(
          name: result.student.initialName,
          className: first.className,
          alreadyMarked: already != null,
          notOpen: already == null,
        );
      }
      // Two or more open: the tutor taps one
    } on ScanIssue catch (i) {
      if (!mounted) return;
      setState(() => _issue = i);
      final (en, si) = switch (i.reason) {
        ScanReason.notFound => ('This card is not in the system.', 'මෙම කාඩ්පත පද්ධතියේ නැත.'),
        ScanReason.inactive => ('Not active.', 'සක්‍රීය නැත.'),
        ScanReason.notEnrolled => ('Not in any class.', 'පන්තියකට ඇතුළත් කර නැත.'),
        ScanReason.noClass => ('No class today.', 'අද පන්තියක් නැත.'),
        ScanReason.cancelled => ('Today\'s class is cancelled.', 'අද පන්තිය අවලංගුයි.'),
      };
      _voice.problem(name: i.student?.initialName ?? '', english: en, sinhala: si);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mark(Student student, ScanClass klass) async {
    try {
      final r = await sl<MarkAttendance>()(student, klass);
      if (!mounted) return;
      setState(() => _outcomes[klass.categoryId] = _Outcome(
            already: r.alreadyMarked,
            offline: !r.isSynced,
            monthCount: r.monthCount,
          ));
      _voice.announce(
        name: student.initialName,
        className: klass.className,
        alreadyMarked: r.alreadyMarked,
        freeCard: klass.freeCard,
      );
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    }
  }

  Future<void> _typeCard() async {
    final controller = TextEditingController();
    final card = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Type the card number'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'ST001'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Check')),
        ],
      ),
    );
    final number = CardNumber.normalize(card);
    if (number != null) {
      _lastCard = number;
      _lastAt = DateTime.now();
      await _scan(number);
    }
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            tooltip: 'Torch',
            onPressed: () => _camera.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
          IconButton(
            tooltip: 'Type the card',
            onPressed: _busy ? null : _typeCard,
            icon: const Icon(Icons.keyboard_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          // Camera
          SizedBox(
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(controller: _camera, onDetect: _onDetect),
                Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.cyan, width: 3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                if (_busy) const CircularProgressIndicator(color: Colors.white),
              ],
            ),
          ),

          // Result
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                if (_error != null) _ErrorCard(_error!),
                if (_issue != null) _issueCard(_issue!),
                if (_result != null) _resultCard(_result!),
                if (_error == null && _issue == null && _result == null && !_busy)
                  const Padding(
                    padding: EdgeInsets.only(top: 24),
                    child: Text(
                      'Show the student\'s QR card to the camera.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _studentHeader(Student s) => Row(
        children: [
          StudentAvatar(student: s, size: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.initialName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 2),
                Text(
                  ['ID: ${s.cardNumber}', if ((s.grade ?? '').isNotEmpty) 'Grade ${s.grade}'].join('  •  '),
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _resultCard(ScanResult r) {
    final s = r.student;
    final unpaid = r.classes.where((c) => c.feePaid == false).toList();
    final toPay = unpaid.fold<double>(0, (t, c) => t + (c.feeAmount ?? 0));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _studentHeader(s),
            if (r.reactivated)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                child: const Row(children: [
                  Icon(Icons.person_add_alt_1_outlined, color: AppColors.success, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('Welcome back: this student was inactive and is active again.',
                        style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13)),
                  ),
                ]),
              ),
            if (r.offline)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('No internet: checked on this phone, sent later. Fees are shown when online.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning)),
              ),
            for (final c in r.classes) _classBlock(s, c),
            if (unpaid.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s, pickUnpaid: true))),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text('Collect payment · Rs. ${_money(toPay)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _classBlock(Student s, ScanClass c) {
    final outcome = _outcomes[c.categoryId];
    final marked = outcome != null || c.alreadyMarked;
    final canMark = !marked && c.open && !_busy;

    final (Color color, IconData icon, String status) = switch ((outcome, c)) {
      (_Outcome(already: false, offline: true), _) => (AppColors.warning, Icons.cloud_off, 'Attendance marked (sent later)'),
      (_Outcome(already: false), _) => (AppColors.success, Icons.check_circle, 'Attendance marked'),
      _ when marked => (AppColors.cyanDark, Icons.check_circle_outline, 'Already marked'),
      _ when !c.open => (AppColors.muted, Icons.schedule, 'Attendance not open now'),
      _ => (AppColors.navy, Icons.touch_app_outlined, 'Tap here to mark'),
    };

    final present = outcome?.monthCount ?? c.monthCount;
    final days = c.monthDays;
    final absent = (days != null && present != null) ? (days - present).clamp(0, days) : null;

    // This month's fee
    final (String payValue, Color payColor) = c.freeCard
        ? ('FREE', AppColors.cyanDark)
        : c.feePaid == null
            ? ('—', AppColors.muted)
            : c.feePaid!
                ? ('PAID', AppColors.success)
                : ('UNPAID', AppColors.danger);
    final feeMonth = c.feeMonth ?? DateFormat('MMMM').format(c.date);

    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status strip (tap to mark)
          Material(
            color: color.withValues(alpha: 0.10),
            child: InkWell(
              onTap: canMark ? () => _mark(s, c) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(icon, color: color),
                    const SizedBox(width: 10),
                    Expanded(child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15))),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${c.className} • ${c.categoryName}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.navy)),
                Text(
                  [
                    '${_time(c.startTime)} - ${_time(c.endTime)}',
                    if ((c.feeOptionName ?? '').isNotEmpty && !c.freeCard) c.feeOptionName!,
                  ].join('  •  '),
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _tile(Icons.credit_card, payValue, '$feeMonth fee', payColor),
                    const SizedBox(width: 8),
                    _tile(Icons.event_available_outlined, c.freeCard ? '—' : (c.lastPaid ?? (c.feePaid == null ? '—' : 'Never')),
                        'Last paid', AppColors.navy, small: true),
                    const SizedBox(width: 8),
                    _tile(Icons.payments_outlined, c.freeCard ? 'Rs. 0' : (c.feeAmount == null ? '—' : 'Rs. ${_money(c.feeAmount!)}'),
                        'Fee', AppColors.cyanDark, small: true),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _tile(Icons.calendar_month_outlined, days?.toString() ?? '—', 'Classes ($feeMonth)', AppColors.navy),
                    const SizedBox(width: 8),
                    _tile(Icons.how_to_reg_outlined, present?.toString() ?? '—', 'Present', AppColors.success),
                    const SizedBox(width: 8),
                    _tile(Icons.person_off_outlined, absent?.toString() ?? '—', 'Absent', AppColors.danger),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String value, String label, Color color, {bool small = false}) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 6),
              Text(value,
                  maxLines: 2,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: small ? 13 : 17, color: color)),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
      );

  /// Not in the system / not in a class / no class today / cancelled
  Widget _issueCard(ScanIssue i) {
    final s = i.student;
    final (IconData icon, Color color, String title, String text) = switch (i.reason) {
      ScanReason.notFound => (Icons.person_search_outlined, AppColors.danger, 'Not in the system',
          'No student has the card ${i.card}. Register the student first.'),
      ScanReason.inactive => (Icons.block, AppColors.muted, 'Not active', 'This student is switched off.'),
      ScanReason.notEnrolled => (Icons.class_outlined, AppColors.warning, 'Not in any class',
          'Add the student to a class to mark attendance.'),
      ScanReason.noClass => (Icons.event_busy_outlined, AppColors.cyanDark, 'No class today',
          'This student has no class today.'),
      ScanReason.cancelled => (Icons.cancel_outlined, AppColors.danger, 'Class cancelled', 'Today\'s class is cancelled.'),
    };
    final next = i.next;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s != null) ...[_studentHeader(s), const SizedBox(height: 18)],
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
                child: Icon(icon, size: 36, color: color),
              ),
            ),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            if (next != null && (i.reason == ScanReason.noClass || i.reason == ScanReason.cancelled)) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.upcoming_outlined, color: AppColors.navy),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Next class: ${next.className} • ${next.categoryName}\n'
                        '${DateFormat('EEE d MMM').format(next.date)}, ${_time(next.startTime)}',
                        style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (i.reason == ScanReason.notFound) ...[
              const SizedBox(height: 18),
              _bigButton(Icons.person_add_alt_1_outlined, 'Register student', () async {
                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentFormPage(initialCard: i.card)));
                if (mounted) setState(() => _issue = null);
              }),
            ],
            if (i.reason == ScanReason.notEnrolled && s != null) ...[
              const SizedBox(height: 18),
              _bigButton(Icons.add_circle_outline, 'Add to class', () async {
                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: s)));
                // Back: check the card again
                if (mounted) {
                  _lastCard = null;
                  await _scan(i.card);
                }
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _bigButton(IconData icon, String text, VoidCallback onPressed) => SizedBox(
        height: 54,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navy,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );

  static String _money(double v) => NumberFormat('#,##0.00').format(v);

  static String _time(String hhmm) {
    final p = hhmm.split(':');
    if (p.length < 2) return hhmm;
    return DateFormat('h:mm a').format(DateTime(2000, 1, 1, int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 0));
  }
}

class _Outcome {
  const _Outcome({required this.already, required this.offline, this.monthCount});

  final bool already;
  final bool offline;
  final int? monthCount;
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.danger.withValues(alpha: 0.06),
        child: ListTile(
          leading: const Icon(Icons.error_outline, color: AppColors.danger),
          title: Text(message, style: const TextStyle(color: AppColors.danger)),
        ),
      );
}
