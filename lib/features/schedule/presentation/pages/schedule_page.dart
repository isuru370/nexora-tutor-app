import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/schedule.dart';
import 'class_day_form_page.dart';

/// Schedule: a week at a time. Tap a day, then a class to edit, cancel or
/// undo a cancel. Days before today are read only. "+" adds an extra day.
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final _today = dateOnly(DateTime.now());
  late DateTime _weekStart = _today.subtract(Duration(days: _today.weekday - 1)); // Monday
  late DateTime _selected = _today;
  List<ClassDay> _days = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final days = await sl<GetClassDays>()(_weekStart, _weekStart.add(const Duration(days: 6)));
      if (mounted) setState(() => _days = days);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _moveWeek(int weeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * weeks));
      _selected = _weekStart;
    });
    _load();
  }

  Future<void> _run(Future<ClassDay> Function() action, String done) async {
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
      await _load();
    } on Failure catch (f) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
    }
  }

  Future<void> _actions(ClassDay day) async {
    if (!day.editable) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Past class days cannot be changed.')));
      return;
    }

    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('${day.className} · ${day.categoryName}'),
              subtitle: Text('${DateFormat('EEE d MMM').format(day.date)} · ${_t(day.startTime)} - ${_t(day.endTime)}'),
            ),
            const Divider(),
            if (!day.isCancelled)
              ListTile(
                leading: const Icon(Icons.edit_calendar_outlined),
                title: const Text('Edit (day, time, hall)'),
                onTap: () => Navigator.pop(context, 'edit'),
              ),
            if (!day.isCancelled)
              ListTile(
                leading: const Icon(Icons.event_busy_outlined, color: AppColors.danger),
                title: const Text('Cancel this day', style: TextStyle(color: AppColors.danger)),
                onTap: () => Navigator.pop(context, 'cancel'),
              ),
            if (day.isCancelled)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text('Undo cancel'),
                onTap: () => Navigator.pop(context, 'restore'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;

    switch (choice) {
      case 'edit':
        final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ClassDayFormPage(day: day)));
        if (changed == true) await _load();
      case 'cancel':
        final reason = await _askReason();
        if (reason != null) await _run(() => sl<CancelClassDay>()(day, reason), 'Class day cancelled.');
      case 'restore':
        await _run(() => sl<RestoreClassDay>()(day), 'Cancel undone.');
    }
  }

  /// null = the tutor closed it
  Future<String?> _askReason() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this class day?'),
        content: TextField(
          controller: controller,
          maxLength: 255,
          decoration: const InputDecoration(labelText: 'Reason (optional)', hintText: 'e.g. Poya day'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger, minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Cancel day'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dayList = _days.where((d) => dateOnly(d.date) == _selected).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => ClassDayFormPage(initialDate: _selected.isBefore(_today) ? _today : _selected)),
          );
          if (added == true) await _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add a day'),
      ),
      body: Column(
        children: [
          // Week strip
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
            child: Row(
              children: [
                IconButton(onPressed: () => _moveWeek(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(
                  child: Text(
                    '${DateFormat('d MMM').format(_weekStart)} - ${DateFormat('d MMM y').format(_weekStart.add(const Duration(days: 6)))}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                ),
                IconButton(onPressed: () => _moveWeek(1), icon: const Icon(Icons.chevron_right)),
              ],
            ),
          ),
          SizedBox(
            height: 78,
            child: Row(
              children: [
                for (var i = 0; i < 7; i++) _dayChip(_weekStart.add(Duration(days: i))),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: AppColors.danger))
                  else if (!_loading && dayList.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(child: Text('No classes on this day.', style: TextStyle(color: AppColors.muted))),
                    ),
                  for (final d in dayList) _DayTile(day: d, onTap: () => _actions(d)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(DateTime day) {
    final selected = day == _selected;
    final isToday = day == _today;
    final count = _days.where((d) => dateOnly(d.date) == day && !d.isCancelled).length;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selected = day),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: selected ? AppColors.navy : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isToday && !selected ? AppColors.cyan : AppColors.border, width: isToday ? 2 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                DateFormat('E').format(day),
                style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : AppColors.muted),
              ),
              Text(
                '${day.day}',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: selected ? Colors.white : AppColors.navy),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: count > 0 ? AppColors.cyan : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _t(String hhmm) {
  final p = hhmm.split(':');
  final h = int.tryParse(p.first) ?? 0;
  final m = p.length > 1 ? p[1] : '00';
  return '${h % 12 == 0 ? 12 : h % 12}:$m ${h < 12 ? 'AM' : 'PM'}';
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.onTap});

  final ClassDay day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cancelled = day.isCancelled;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cancelled ? AppColors.danger.withValues(alpha: 0.3) : AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 70,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: cancelled ? AppColors.navyLight : AppColors.navy,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(_t(day.startTime),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: cancelled ? AppColors.muted : Colors.white)),
                      Text(_t(day.endTime), style: TextStyle(fontSize: 11, color: cancelled ? AppColors.muted : Colors.white60)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.className,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cancelled ? AppColors.muted : AppColors.navy,
                          decoration: cancelled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      Text(
                        [day.categoryName, if ((day.hall ?? '').isNotEmpty) day.hall!].join(' · '),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (cancelled || day.isCompleted || day.isExtra || (day.note ?? '').isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (cancelled) _Tag(day.autoCancelled ? 'No attendance' : 'Cancelled', AppColors.danger),
                            if (day.isCompleted) const _Tag('Completed', AppColors.success),
                            if (day.isExtra) const _Tag('Extra day', AppColors.cyanDark),
                            if ((day.note ?? '').isNotEmpty && !day.autoCancelled) _Tag(day.note!, AppColors.muted),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(day.editable ? Icons.more_vert : Icons.lock_outline, color: AppColors.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
