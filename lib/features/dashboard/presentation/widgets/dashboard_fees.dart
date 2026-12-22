import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';

final _rs = NumberFormat('#,##0');

/// Dashboard: class fees of a month. What the registered students should
/// pay, what came in and what is still to come, for all classes and each
/// class. ‹ › changes the month (needs internet).
class DashFeeSummary extends StatefulWidget {
  const DashFeeSummary({super.key});

  @override
  State<DashFeeSummary> createState() => _DashFeeSummaryState();
}

class _DashFeeSummaryState extends State<DashFeeSummary> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  FeeSummary? _data;
  String? _error;
  bool _loading = false;
  bool _all = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => (_loading = true, _error = null));
    try {
      final d = await sl<GetFeeSummary>()(_month);
      if (mounted) setState(() => _data = d);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => (_data = null, _error = f.type == FailureType.network ? 'Connect to the internet to see class fees.' : f.message));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _move(int months) {
    setState(() => (_month = DateTime(_month.year, _month.month + months), _all = false));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    final now = DateTime.now();
    // Up to next month (fees to come)
    final last = !_month.isBefore(DateTime(now.year, now.month + 1));
    final classes = d?.classes ?? const <ClassFees>[];
    final shown = _all ? classes : classes.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text('Class fees', style: Theme.of(context).textTheme.titleMedium)),
          _Arrow(Icons.chevron_left, 'Previous month', _loading ? null : () => _move(-1), key: const Key('fees-prev')),
          SizedBox(
            width: 92,
            child: Text(DateFormat('MMM yyyy').format(_month),
                textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          _Arrow(Icons.chevron_right, 'Next month', _loading || last ? null : () => _move(1), key: const Key('fees-next')),
        ]),
        const SizedBox(height: 8),
        if (_loading && d == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          _Note(icon: Icons.cloud_off, text: _error!, onRetry: _load)
        else if (d != null)
          AnimatedOpacity(
            opacity: _loading ? 0.4 : 1,
            duration: const Duration(milliseconds: 150),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _Totals(d),
              const SizedBox(height: 10),
              if (classes.isEmpty)
                const _Note(icon: Icons.class_outlined, text: 'No students in a class this month.')
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      _ClassRow(shown[i]),
                    ],
                    if (classes.length > 4)
                      TextButton(
                        key: const Key('fees-all'),
                        onPressed: () => setState(() => _all = !_all),
                        child: Text(_all ? 'Show less' : 'Show all ${classes.length} classes'),
                      ),
                  ]),
                ),
            ]),
          ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow(this.icon, this.tooltip, this.onTap, {super.key});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon),
      );
}

/// The dark card: to come / collected / due, and a bar
class _Totals extends StatelessWidget {
  const _Totals(this.d);

  final FeeSummary d;

  @override
  Widget build(BuildContext context) {
    Widget big(String label, double v, Color color) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Rs. ${_rs.format(v)}', style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
            ),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          big('To come', d.expected, Colors.white),
          big('Collected', d.collected, const Color(0xFF6EE7B7)),
          big('Due', d.due, const Color(0xFFFCA5A5)),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: d.progress,
            minHeight: 8,
            backgroundColor: Colors.white24,
            color: const Color(0xFF6EE7B7),
          ),
        ),
        const SizedBox(height: 6),
        Text('${(d.progress * 100).round()}% collected · ${d.students} students in classes',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    );
  }
}

/// One class: name, collected of to come, bar, due
class _ClassRow extends StatelessWidget {
  const _ClassRow(this.c);

  final ClassFees c;

  @override
  Widget build(BuildContext context) {
    final done = c.due <= 0 && c.expected > 0;
    final color = done ? AppColors.success : (c.progress >= 0.5 ? AppColors.cyanDark : AppColors.warning);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          Text(
            done ? 'All paid' : 'Due Rs. ${_rs.format(c.due)}',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: done ? AppColors.success : AppColors.danger),
          ),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: c.progress, minHeight: 6, backgroundColor: AppColors.navyLight, color: color),
        ),
        const SizedBox(height: 5),
        Text(
          [
            'Rs. ${_rs.format(c.collected)} of ${_rs.format(c.expected)}',
            '${c.paidStudents}/${c.students - c.free} paid',
            if (c.free > 0) '${c.free} free',
            if (!c.monthly) 'per class day',
          ].join(' · '),
          style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
        ),
      ]),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(icon, color: AppColors.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
          if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Try again')),
        ]),
      );
}
