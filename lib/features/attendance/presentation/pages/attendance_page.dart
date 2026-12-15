import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/card_number.dart';
import '../../../../core/voice/attendance_voice.dart';
import '../../../fees/presentation/pages/class_fees_page.dart';
import '../../../students/domain/entities/student.dart';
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
                if (_result != null) _resultCard(_result!),
                if (_error == null && _result == null && !_busy)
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

  Widget _resultCard(ScanResult r) {
    final s = r.student;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StudentAvatar(student: s, size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.initialName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
                      Text(
                        [s.cardNumber, if ((s.grade ?? '').isNotEmpty) 'Grade ${s.grade}'].join('  •  '),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (r.offline)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text('No internet: checked on this phone, sent later.',
                    style: TextStyle(fontSize: 12, color: AppColors.warning)),
              ),
            const SizedBox(height: 12),
            for (final c in r.classes) _classTile(s, c),
            if (r.classes.any((c) => c.feePaid == false))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: FilledButton.tonalIcon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s))),
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Pay class fees'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _classTile(Student s, ScanClass c) {
    final outcome = _outcomes[c.categoryId];
    final marked = outcome != null || c.alreadyMarked;
    final time = '${_time(c.startTime)} - ${_time(c.endTime)}';

    final (Color color, IconData icon, String status) = switch ((outcome, c)) {
      (_Outcome(already: false, offline: true), _) => (AppColors.warning, Icons.cloud_off, 'Marked (sent later)'),
      (_Outcome(already: false), _) => (AppColors.success, Icons.check_circle, 'Marked'),
      _ when marked => (AppColors.cyanDark, Icons.check_circle_outline, 'Already marked'),
      _ when !c.open => (AppColors.muted, Icons.schedule, 'Not open now'),
      _ => (AppColors.navy, Icons.touch_app_outlined, 'Tap to mark'),
    };

    final count = outcome?.monthCount ?? c.monthCount;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: ListTile(
        onTap: !marked && c.open && !_busy ? () => _mark(s, c) : null,
        leading: Icon(icon, color: color),
        title: Text('${c.className} • ${c.categoryName}', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text([
              time,
              if (c.freeCard) 'Free card' else if ((c.feeOptionName ?? '').isNotEmpty) c.feeOptionName!,
              if (count != null) 'This month: $count',
            ].join('  •  ')),
            if (c.feePaid != null)
              Text(
                c.feePaid! ? '✓ ${c.feeLabel}' : '⚠ ${c.feeLabel} · Rs. ${(c.feeAmount ?? 0).toStringAsFixed(2)}',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: c.feePaid! ? AppColors.success : AppColors.danger),
              ),
          ],
        ),
        trailing: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      ),
    );
  }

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
