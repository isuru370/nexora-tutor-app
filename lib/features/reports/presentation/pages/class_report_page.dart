import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/files/report_files.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/class_report_pdf.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/class_report_widgets.dart';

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
  List<_Pick> _classes = const [];
  bool _classesLoading = true;
  late final List<(String, String)> _months;
  int? _category;
  late String _month;

  ClassReport? _report;
  String? _error;
  bool _loading = false;
  bool _sharing = false;
  _Show _show = _Show.all;
  ClassSheet _part = ClassSheet.both;

  @override
  void initState() {
    super.initState();

    // This month and the 17 before it
    final now = DateTime.now();
    _months = [
      for (var i = 0; i < 18; i++)
        (DateFormat('yyyy-MM').format(DateTime(now.year, now.month - i)), DateFormat('MMMM yyyy').format(DateTime(now.year, now.month - i))),
    ];
    _month = _months.first.$1;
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
    setState(() => _category = widget.categoryId ?? _classes.firstOrNull?.id);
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
      final bytes = await buildClassReportPdf(r, tutor: context.read<AuthCubit>().state.session?.tenant.name, part: _part);
      final name = safeFileName('${_part == ClassSheet.both ? '' : _part == ClassSheet.fees ? 'Fees ' : 'Attendance '}${r.title} ${r.monthLabel}');
      debugPrint('REPORT FILE: class PDF ${bytes.length} bytes');
      // The spinner stops; the share / print screen stays as long as needed
      if (mounted) setState(() => _sharing = false);
      if (action == 'share') {
        await shareFile(bytes, '$name.pdf', 'application/pdf', text: '${r.title} · ${r.monthLabel}');
      } else if (action == 'image') {
        await sharePdfAsImages(bytes, name, text: '${r.title} · ${r.monthLabel}');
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
    // From the phone's copy (this page can be opened from any screen)
    final student = (await sl<GetStudents>()()).students.where((s) => s.id == row.studentId).firstOrNull;
    if (!mounted) return;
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
        title: Text(classSheetTitle(_part)),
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
                PopupMenuItem(value: 'image', child: ListTile(leading: Icon(Icons.image_outlined), title: Text('Share as picture'))),
                PopupMenuItem(value: 'save', child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Save / print PDF'))),
              ],
            ),
        ],
      ),
      body: _classesLoading
          ? const Center(child: CircularProgressIndicator())
          : _classes.isEmpty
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
                      const SizedBox(height: 10),
                      SegmentedButton<ClassSheet>(
                        segments: const [
                          ButtonSegment(value: ClassSheet.both, label: Text('Both')),
                          ButtonSegment(value: ClassSheet.attendance, label: Text('Attendance')),
                          ButtonSegment(value: ClassSheet.fees, label: Text('Fees')),
                        ],
                        selected: {_part},
                        showSelectedIcon: false,
                        onSelectionChanged: (s) => setState(() => (_part = s.first, _show = _Show.all)),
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
                        ReportSummary(report: r, part: _part),
                        const SizedBox(height: 14),
                        if (_part != ClassSheet.attendance)
                          SegmentedButton<_Show>(
                            segments: [
                              ButtonSegment(value: _Show.all, label: Text('All ${r.rows.length}')),
                              ButtonSegment(
                                value: _Show.unpaid,
                                label: Text('Unpaid ${(r.counts[ReportStatus.unpaid] ?? 0) + (r.counts[ReportStatus.part] ?? 0)}'),
                              ),
                              if (_part == ClassSheet.both) ButtonSegment(value: _Show.cameNotPaid, label: Text('Present, not paid ${r.alerts}')),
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
                          for (final row in rows) ReportStudentRow(row: row, days: r.days, part: _part, onPay: () => _pay(row)),
                      ],
                    ],
                  ),
                ),
    );
  }
}
