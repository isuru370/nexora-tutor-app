import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/phone_report_widgets.dart';

/// Daily attendance: pick a day, see each class: total, present, absent,
/// % and the names of who came and who did not (needs internet).
class DayAttendancePage extends StatefulWidget {
  const DayAttendancePage({super.key});

  @override
  State<DayAttendancePage> createState() => _DayAttendancePageState();
}

class _DayAttendancePageState extends State<DayAttendancePage> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DayAttendance? _data;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => (_loading = true, _error = null));
    try {
      final d = await sl<GetDayAttendance>()(_date);
      if (mounted) setState(() => _data = d);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => (_data = null, _error = f.type == FailureType.network ? 'Connect to the internet to see this report.' : f.message));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily attendance')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            ReportDateBar(
              date: _date,
              enabled: !_loading,
              onChanged: (v) {
                setState(() => _date = v);
                _load();
              },
            ),
            const SizedBox(height: 12),
            if (_loading && d == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              ReportNote(icon: Icons.wifi_off, text: _error!, onRetry: _load)
            else if (d != null) ...[
              ReportStats(items: [
                ('${d.classes.length}', 'Classes'),
                ('${d.total}', 'Students'),
                ('${d.present}', 'Present'),
                ('${d.absent}', 'Absent'),
              ]),
              if (d.classes.isEmpty) const ReportNote(icon: Icons.event_busy_outlined, text: 'No class on this day.'),
              for (final c in d.classes) _ClassCard(c),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClassCard extends StatefulWidget {
  const _ClassCard(this.c);

  final DayClass c;

  @override
  State<_ClassCard> createState() => _ClassCardState();
}

class _ClassCardState extends State<_ClassCard> {
  /// null = names hidden
  bool? _showPresent;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final names = _showPresent == null ? const <ReportStudent>[] : (_showPresent! ? c.presentStudents : c.absentStudents);
    return ReportBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text([c.className, if (c.categoryName.isNotEmpty) c.categoryName].join(' · '),
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
          ),
          Text(pctText(c.percent), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.cyanDark, fontSize: 18)),
        ]),
        Text(
          '${timeText(c.startTime)} - ${timeText(c.endTime)}${(c.hall ?? '').isEmpty ? '' : ' · ${c.hall}'}',
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          CountChip('Total', '${c.total}', AppColors.navy),
          _Toggle('Present', c.present, AppColors.success, _showPresent == true,
              () => setState(() => _showPresent = _showPresent == true ? null : true)),
          _Toggle('Absent', c.absent, AppColors.danger, _showPresent == false,
              () => setState(() => _showPresent = _showPresent == false ? null : false)),
        ]),
        if (_showPresent != null) ...[
          const SizedBox(height: 8),
          if (names.isEmpty)
            Text(_showPresent! ? 'Nobody came.' : 'Everybody came.', style: const TextStyle(color: AppColors.muted)),
          for (final s in names)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Icon(_showPresent! ? Icons.check_circle : Icons.cancel,
                    size: 18, color: _showPresent! ? AppColors.success : AppColors.danger),
                const SizedBox(width: 8),
                Expanded(child: Text(s.name, style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w500))),
                Text(s.time ?? s.cardNumber, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
        ],
      ]),
    );
  }
}

/// Present / Absent count you can tap to see the names
class _Toggle extends StatelessWidget {
  const _Toggle(this.label, this.count, this.color, this.selected, this.onTap);

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        key: Key('show-${label.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? color : color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('$label $count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? Colors.white : color)),
            Icon(selected ? Icons.expand_less : Icons.expand_more, size: 16, color: selected ? Colors.white : color),
          ]),
        ),
      );
}
