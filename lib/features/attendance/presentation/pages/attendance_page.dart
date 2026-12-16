import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/core/voice/attendance_voice.dart';
import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';
import 'package:nexora_tutor/features/enrollments/presentation/pages/add_to_class_page.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_form_page.dart';
import 'package:nexora_tutor/features/attendance/data/models/scan_result.dart';
import 'package:nexora_tutor/features/attendance/domain/usecases/attendance_usecases.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_error_card.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_class_block.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_issue_card.dart';
import 'package:nexora_tutor/features/attendance/presentation/widgets/attendance_result_card.dart';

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
  final Map<int, MarkOutcome> _outcomes = {};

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
      setState(() => _outcomes[klass.categoryId] = MarkOutcome(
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

  Future<void> _register(ScanIssue i) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => StudentFormPage(initialCard: i.card)));
    if (mounted) setState(() => _issue = null);
  }

  Future<void> _addToClass(ScanIssue i) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: i.student!)));
    // Back: check the card again
    if (mounted) {
      _lastCard = null;
      await _scan(i.card);
    }
  }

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
                if (_error != null) AttendanceErrorCard(_error!),
                if (_issue != null)
                  AttendanceIssueCard(
                    issue: _issue!,
                    onRegister: () => _register(_issue!),
                    onAddToClass: () => _addToClass(_issue!),
                  ),
                if (_result != null)
                  AttendanceResultCard(
                    result: _result!,
                    outcomes: _outcomes,
                    busy: _busy,
                    onMark: (c) => _mark(_result!.student, c),
                    onCollect: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: _result!.student, pickUnpaid: true)),
                    ),
                  ),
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
}
