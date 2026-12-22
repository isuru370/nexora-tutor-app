import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_report_share_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_history_tiles.dart';

/// On the student page: this month's attendance per class and payments,
/// with ‹ › to change the month (needs internet).
class StudentHistorySection extends StatefulWidget {
  const StudentHistorySection({super.key, required this.student});

  final Student student;

  @override
  State<StudentHistorySection> createState() => _StudentHistorySectionState();
}

class _StudentHistorySectionState extends State<StudentHistorySection> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  StudentHistory? _data;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool get _isThisMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  Future<void> _load() async {
    if (!widget.student.isSynced || widget.student.id == null) return;
    setState(() => (_loading = true, _error = null));
    try {
      final data = await sl<GetStudentHistory>()(widget.student, _month);
      if (mounted) setState(() => _data = data);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => _error = f.type == FailureType.network ? 'Connect to the internet to see attendance and payments.' : f.message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _move(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.student.isSynced || widget.student.id == null) return const SizedBox.shrink();
    final d = _data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Attendance & payments',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
            ),
            if (_data != null)
              TextButton.icon(
                key: const Key('history-share'),
                onPressed: _loading
                    ? null
                    : () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => StudentReportSharePage(student: widget.student, history: _data!),
                          ),
                        ),
                icon: const Icon(Icons.share_outlined, size: 18),
                label: const Text('Share'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        // ‹ Dec 2026 ›
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              IconButton(
                key: const Key('history-prev'),
                tooltip: 'Previous month',
                onPressed: _loading ? null : () => _move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(_label(_month),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: 15)),
              ),
              IconButton(
                key: const Key('history-next'),
                tooltip: 'Next month',
                onPressed: _loading || _isThisMonth ? null : () => _move(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (_loading && d == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          HistoryNote(icon: Icons.wifi_off, text: _error!, onRetry: _load)
        else if (d != null) ...[
          AnimatedOpacity(
            opacity: _loading ? 0.4 : 1,
            duration: const Duration(milliseconds: 150),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HistorySummary(history: d),
                const SizedBox(height: 12),
                if (d.classes.isEmpty)
                  const HistoryNote(icon: Icons.event_busy_outlined, text: 'No class days this month.')
                else
                  for (final c in d.classes) HistoryClassCard(item: c),
                const SizedBox(height: 8),
                const Text('Payments', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                const SizedBox(height: 8),
                if (d.payments.isEmpty)
                  const HistoryNote(icon: Icons.receipt_long_outlined, text: 'No payments this month.')
                else
                  for (final p in d.payments) HistoryPaymentTile(payment: p),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  static String _label(DateTime m) => '${_months[m.month - 1]} ${m.year}';
}
