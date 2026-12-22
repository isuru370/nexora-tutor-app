import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/phone_report_widgets.dart';

enum _Range { thisMonth, lastMonth, custom }

/// Class attendance: one class, a month or a date range; students with
/// the most days present first (needs internet).
class ClassAttendancePage extends StatefulWidget {
  const ClassAttendancePage({super.key});

  @override
  State<ClassAttendancePage> createState() => _ClassAttendancePageState();
}

class _ClassAttendancePageState extends State<ClassAttendancePage> {
  List<({int id, String name})> _classes = const [];
  bool _classesLoading = true;
  int? _category;
  _Range _range = _Range.thisMonth;
  late DateTimeRange _dates = _month(0);
  ClassAttendance? _data;
  String? _error;
  bool _loading = false;

  static DateTimeRange _month(int back) {
    final now = DateTime.now();
    return DateTimeRange(start: DateTime(now.year, now.month - back), end: DateTime(now.year, now.month - back + 1, 0));
  }

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  /// The classes from the phone (works from any page, also offline)
  Future<void> _loadClasses() async {
    try {
      final list = (await sl<GetClasses>()()).classes;
      if (!mounted) return;
      setState(() => _classes = [
            for (final c in list)
              for (final cat in c.categories)
                if (cat.id != null) (id: cat.id!, name: '${c.name} · ${cat.name}'),
          ]..sort((a, b) => a.name.compareTo(b.name)));
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _classesLoading = false);
    }
    if (!mounted) return;
    setState(() => _category = _classes.firstOrNull?.id);
    _load();
  }

  Future<void> _load() async {
    final category = _category;
    if (category == null) return;
    setState(() => (_loading = true, _error = null));
    try {
      final d = await sl<GetClassAttendance>()(category, _dates.start, _dates.end);
      if (mounted) setState(() => _data = d);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => (_data = null, _error = f.type == FailureType.network ? 'Connect to the internet to see this report.' : f.message));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickRange(_Range r) async {
    if (r == _Range.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 3),
        lastDate: DateTime(now.year, now.month + 1, 0),
        initialDateRange: _dates,
      );
      if (picked == null) return;
      _dates = picked;
    } else {
      _dates = _month(r == _Range.thisMonth ? 0 : 1);
    }
    setState(() => _range = r);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final f = DateFormat('d MMM yyyy');
    return Scaffold(
      appBar: AppBar(title: const Text('Class attendance')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (_classesLoading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_classes.isEmpty)
              const ReportNote(icon: Icons.class_outlined, text: 'Add a class first.')
            else ...[
              DropdownButtonFormField<int>(
                key: const Key('class-pick'),
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Class'),
                items: [for (final c in _classes) DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis))],
                onChanged: _loading
                    ? null
                    : (v) {
                        setState(() => _category = v);
                        _load();
                      },
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (final (r, label) in [(_Range.thisMonth, 'This month'), (_Range.lastMonth, 'Last month'), (_Range.custom, 'Dates…')])
                  ChoiceChip(
                    key: Key('range-${r.name}'),
                    label: Text(label),
                    selected: _range == r,
                    onSelected: _loading ? null : (_) => _pickRange(r),
                  ),
              ]),
              const SizedBox(height: 4),
              Text('${f.format(_dates.start)} - ${f.format(_dates.end)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              const SizedBox(height: 10),
              if (_loading && d == null)
                const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
              else if (_error != null)
                ReportNote(icon: Icons.wifi_off, text: _error!, onRetry: _load)
              else if (d != null) ...[
                ReportStats(items: [
                  ('${d.days}', 'Class days'),
                  ('${d.rows.length}', 'Students'),
                  (pctText(d.average), 'Average'),
                ]),
                if (d.rows.isEmpty) const ReportNote(icon: Icons.groups_outlined, text: 'No students in this class.'),
                for (var i = 0; i < d.rows.length; i++) _RowTile(rank: i + 1, row: d.rows[i]),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// #1  K. Perera  ███████░░  8 / 10  80%
class _RowTile extends StatelessWidget {
  const _RowTile({required this.rank, required this.row});

  final int rank;
  final AttendanceRow row;

  @override
  Widget build(BuildContext context) {
    final p = (row.percent ?? 0) / 100;
    final color = p >= 0.75 ? AppColors.success : (p >= 0.5 ? AppColors.warning : AppColors.danger);
    return ReportBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      child: Row(children: [
        SizedBox(
          width: 30,
          child: Text('$rank', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.muted)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row.student.name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: p.clamp(0, 1).toDouble(),
                minHeight: 6,
                backgroundColor: AppColors.navyLight,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text('${row.student.cardNumber} · present ${row.present} of ${row.held} · absent ${row.absent}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(width: 12),
        Text(pctText(row.percent), style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 16)),
      ]),
    );
  }
}
