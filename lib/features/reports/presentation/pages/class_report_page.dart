import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/files/report_files.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_cubit.dart';
import '../../../classes/presentation/bloc/classes_cubit.dart';
import '../../../fees/presentation/pages/class_fees_page.dart';
import '../../../students/presentation/bloc/students_cubit.dart';
import '../../domain/class_report.dart';
import '../class_report_pdf.dart';

final _rs = NumberFormat('#,##0.00');

/// One class + category the tutor can pick
typedef _Pick = ({int id, String name});

enum _Show { all, unpaid, cameNotPaid }

/// Class attendance & fees: pick the class and the month, see each
/// student (days came, paid or not), share it as a PDF.
class ClassReportPage extends StatefulWidget {
  const ClassReportPage({super.key, this.categoryId});

  /// Open this class first
  final int? categoryId;

  @override
  State<ClassReportPage> createState() => _ClassReportPageState();
}

class _ClassReportPageState extends State<ClassReportPage> {
  late final List<_Pick> _classes;
  late final List<(String, String)> _months;
  int? _category;
  late String _month;

  ClassReport? _report;
  String? _error;
  bool _loading = false;
  bool _sharing = false;
  _Show _show = _Show.all;

  @override
  void initState() {
    super.initState();
    _classes = [
      for (final c in context.read<ClassesCubit>().state.classes)
        for (final cat in c.categories)
          if (cat.id != null) (id: cat.id!, name: '${c.name} · ${cat.name}'),
    ]..sort((a, b) => a.name.compareTo(b.name));

    // This month and the 17 before it
    final now = DateTime.now();
    _months = [
      for (var i = 0; i < 18; i++)
        (DateFormat('yyyy-MM').format(DateTime(now.year, now.month - i)), DateFormat('MMMM yyyy').format(DateTime(now.year, now.month - i))),
    ];
    _month = _months.first.$1;
    _category = widget.categoryId ?? _classes.firstOrNull?.id;
    if (_category != null) _load();
  }

  Future<void> _load() async {
    final category = _category;
    if (category == null) return;
    setState(() => (_loading = true, _error = null));
    try {
      final r = await sl<GetClassReport>()(category, _month);
      if (mounted) setState(() => _report = r);
    } on Failure catch (f) {
      if (mounted) setState(() => (_error = f.message, _report = null));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _share(String action) async {
    final r = _report;
    if (r == null) return;
    setState(() => _sharing = true);
    try {
      final bytes = await buildClassReportPdf(r, tutor: context.read<AuthCubit>().state.session?.tenant.name);
      final name = safeFileName('${r.title} ${r.monthLabel}');
      debugPrint('REPORT FILE: class PDF ${bytes.length} bytes');
      // The spinner stops; the share / print screen stays as long as needed
      if (mounted) setState(() => _sharing = false);
      if (action == 'share') {
        await shareFile(bytes, '$name.pdf', 'application/pdf', text: '${r.title} · ${r.monthLabel}');
      } else {
        await printOrSavePdf(bytes, name);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not make the PDF: $e')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _pay(ReportRow row) async {
    final student = context.read<StudentsCubit>().state.students.where((s) => s.id == row.studentId).firstOrNull;
    if (student == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${row.name} is not on this phone yet.')));
      return;
    }
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: student, pickUnpaid: true)));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final r = _report;
    final rows = r == null
        ? const <ReportRow>[]
        : switch (_show) {
            _Show.all => r.rows,
            _Show.unpaid => r.rows.where((x) => x.status == ReportStatus.unpaid || x.status == ReportStatus.part).toList(),
            _Show.cameNotPaid => r.rows.where((x) => x.alert).toList(),
          };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Class attendance & fees'),
        actions: [
          if (_sharing)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            PopupMenuButton<String>(
              tooltip: 'Share / save',
              enabled: r != null,
              icon: const Icon(Icons.ios_share),
              onSelected: _share,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'share', child: ListTile(leading: Icon(Icons.picture_as_pdf_outlined), title: Text('Share PDF'))),
                PopupMenuItem(value: 'save', child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Save / print PDF'))),
              ],
            ),
        ],
      ),
      body: _classes.isEmpty
          ? const Center(child: Text('No classes yet.', style: TextStyle(color: AppColors.muted)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  DropdownButtonFormField<int>(
                    value: _category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Class', prefixIcon: Icon(Icons.class_outlined)),
                    items: [for (final c in _classes) DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) {
                      setState(() => _category = v);
                      _load();
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _month,
                    decoration: const InputDecoration(labelText: 'Month', prefixIcon: Icon(Icons.calendar_month_outlined)),
                    items: [for (final m in _months) DropdownMenuItem(value: m.$1, child: Text(m.$2))],
                    onChanged: (v) {
                      setState(() => _month = v ?? _month);
                      _load();
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_loading && r == null)
                    const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator()))
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Column(children: [
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
                        TextButton(onPressed: _load, child: const Text('Try again')),
                      ]),
                    )
                  else if (r != null) ...[
                    if (r.offline)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text('No internet: the copy saved when you last opened this.',
                            style: TextStyle(fontSize: 12, color: AppColors.warning)),
                      ),
                    if (_loading) const LinearProgressIndicator(minHeight: 2),
                    _Summary(report: r),
                    const SizedBox(height: 14),
                    SegmentedButton<_Show>(
                      segments: [
                        ButtonSegment(value: _Show.all, label: Text('All ${r.rows.length}')),
                        ButtonSegment(
                          value: _Show.unpaid,
                          label: Text('Unpaid ${(r.counts[ReportStatus.unpaid] ?? 0) + (r.counts[ReportStatus.part] ?? 0)}'),
                        ),
                        ButtonSegment(value: _Show.cameNotPaid, label: Text('Present, not paid ${r.alerts}')),
                      ],
                      selected: {_show},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => setState(() => _show = s.first),
                    ),
                    const SizedBox(height: 10),
                    if (rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 24),
                        child: Text('Nobody here.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                      )
                    else
                      for (final row in rows) _StudentRow(row: row, days: r.days, onPay: () => _pay(row)),
                  ],
                ],
              ),
            ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.report});

  final ClassReport report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    Widget tile(String value, String label, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              FittedBox(child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: color))),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ]),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          Text('${r.monthLabel} · ${r.days.length} class days · ${r.monthly ? 'Monthly' : 'Per class day'}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r.percent.toStringAsFixed(1)}%',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                Text('${r.came} present · ${r.absent} absent', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Rs. ${_rs.format(r.collected)}', style: const TextStyle(color: AppColors.cyan, fontSize: 18, fontWeight: FontWeight.w800)),
              const Text('Collected', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              tile('${r.counts[ReportStatus.paid] ?? 0}', 'Paid', AppColors.success),
              const SizedBox(width: 6),
              tile('${(r.counts[ReportStatus.unpaid] ?? 0) + (r.counts[ReportStatus.part] ?? 0)}', 'Unpaid', AppColors.danger),
              const SizedBox(width: 6),
              tile('${r.counts[ReportStatus.free] ?? 0}', 'Free card', AppColors.cyanDark),
              const SizedBox(width: 6),
              tile('${r.alerts}', 'Present, not paid', AppColors.danger),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.row, required this.days, required this.onPay});

  final ReportRow row;
  final List<ReportDay> days;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final color = switch (row.status) {
      ReportStatus.paid => AppColors.success,
      ReportStatus.unpaid || ReportStatus.part => AppColors.danger,
      ReportStatus.free => AppColors.cyanDark,
      _ => AppColors.muted,
    };
    final canPay = row.status == ReportStatus.unpaid || row.status == ReportStatus.part;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: row.alert ? AppColors.danger.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: row.alert ? AppColors.danger.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(row.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: 15)),
                ),
                if (row.isNew)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: AppColors.cyanLight, borderRadius: BorderRadius.circular(6)),
                    child: const Text('NEW', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.cyanDark)),
                  ),
              ]),
              Text(row.card, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: Text(statusText(row.status).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
          ),
        ]),
        const SizedBox(height: 10),
        // One dot per class day: green came, red absent, grey not in the class yet
        if (days.isNotEmpty)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < days.length; i++)
              _Dot(day: days[i], mark: i < row.marks.length ? row.marks[i] : null),
          ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text('Present ${row.came} · Absent ${row.absent} · ${row.percent.toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.navyMid)),
          ),
          if (row.paid > 0)
            Text('Rs. ${_rs.format(row.paid)}${row.paidOn != null ? ' · ${row.paidOn}' : ''}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success))
          else if (canPay)
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: onPay,
              child: const Text('Pay →'),
            ),
        ]),
      ]),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.day, required this.mark});

  final ReportDay day;
  final bool? mark;

  @override
  Widget build(BuildContext context) {
    final color = mark == null ? AppColors.border : (mark! ? AppColors.success : AppColors.danger);
    return Tooltip(
      message: '${day.weekday} ${day.label}: ${mark == null ? 'not in the class yet' : (mark! ? 'present' : 'absent')}',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: mark == null ? 0.5 : 0.15), shape: BoxShape.circle),
          child: Icon(mark == null ? Icons.remove : (mark! ? Icons.check : Icons.close), size: 13, color: mark == null ? AppColors.muted : color),
        ),
        const SizedBox(height: 2),
        Text(day.label.split(' ').first, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
      ]),
    );
  }
}
