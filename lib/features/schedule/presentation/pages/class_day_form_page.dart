import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_rules.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_usecases.dart';

/// Edit a class day ([day] given) or add an extra day (class + category).
/// Only today or later can be chosen. Pops true when saved.
class ClassDayFormPage extends StatefulWidget {
  const ClassDayFormPage({super.key, this.day, this.initialDate});

  final ClassDay? day;
  final DateTime? initialDate;

  @override
  State<ClassDayFormPage> createState() => _ClassDayFormPageState();
}

class _ClassDayFormPageState extends State<ClassDayFormPage> {
  late DateTime _date = widget.day?.date ?? widget.initialDate ?? dateOnly(DateTime.now());
  late TimeOfDay _start = _parse(widget.day?.startTime ?? '08:00');
  late TimeOfDay _end = _parse(widget.day?.endTime ?? '10:00');
  late final _hall = TextEditingController(text: widget.day?.hall);
  late final _note = TextEditingController(text: widget.day?.note);

  // Add mode
  List<TutorClass> _classes = const [];
  TutorClass? _class;
  ClassCategory? _category;

  bool _saving = false;
  String? _error;

  bool get _adding => widget.day == null;

  @override
  void initState() {
    super.initState();
    if (_adding) _loadClasses();
  }

  @override
  void dispose() {
    _hall.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    try {
      final list = await sl<GetClasses>()();
      if (mounted) setState(() => _classes = list.classes.where((c) => c.id != null).toList());
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    }
  }

  static TimeOfDay _parse(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.tryParse(p.first) ?? 8, minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  static String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  /// A category's usual time and hall, as a start
  void _useCategoryTimes(ClassCategory c) {
    if (c.schedules.isEmpty) return;
    final s = c.schedules.first;
    _start = _parse(s.startTime);
    _end = _parse(s.endTime);
    if ((s.hall ?? '').isNotEmpty && _hall.text.isEmpty) _hall.text = s.hall!;
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today, // nothing before today
      lastDate: today.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = ClassDayInput(
      date: _date,
      startTime: _hhmm(_start),
      endTime: _hhmm(_end),
      hall: _hall.text,
      note: _note.text,
    );
    try {
      if (_adding) {
        await sl<AddClassDay>()(_category?.id, input);
      } else {
        await sl<ChangeClassDay>()(widget.day!, input);
      }
      if (mounted) Navigator.pop(context, true);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_adding ? 'Add a class day' : 'Edit class day')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (_adding) ...[
            DropdownButtonFormField<TutorClass>(
              initialValue: _class,
              decoration: const InputDecoration(labelText: 'Class'),
              items: [for (final c in _classes) DropdownMenuItem(value: c, child: Text(c.name))],
              onChanged: (c) => setState(() {
                _class = c;
                _category = (c?.categories.length ?? 0) == 1 ? c!.categories.first : null;
                if (_category != null) _useCategoryTimes(_category!);
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<ClassCategory>(
              key: ValueKey('cat-${_class?.id}'),
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [for (final c in _class?.categories ?? const <ClassCategory>[]) DropdownMenuItem(value: c, child: Text(c.name))],
              onChanged: _class == null
                  ? null
                  : (c) => setState(() {
                        _category = c;
                        if (c != null) _useCategoryTimes(c);
                      }),
            ),
            const SizedBox(height: 14),
          ] else
            Card(
              margin: const EdgeInsets.only(bottom: 14),
              child: ListTile(
                title: Text(widget.day!.className),
                subtitle: Text(widget.day!.categoryName),
              ),
            ),
          _PickerTile(
            icon: Icons.event_outlined,
            label: 'Day',
            value: DateFormat('EEEE, d MMMM y').format(_date),
            onTap: _pickDate,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _PickerTile(icon: Icons.schedule, label: 'Starts', value: _start.format(context), onTap: () => _pickTime(true))),
              const SizedBox(width: 10),
              Expanded(child: _PickerTile(icon: Icons.schedule, label: 'Ends', value: _end.format(context), onTap: () => _pickTime(false))),
            ],
          ),
          const SizedBox(height: 14),
          TextField(controller: _hall, decoration: const InputDecoration(labelText: 'Hall (optional)')),
          const SizedBox(height: 14),
          TextField(controller: _note, maxLength: 255, decoration: const InputDecoration(labelText: 'Note (optional)')),
          const SizedBox(height: 8),
          if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 12)],
          LoadingButton(label: _adding ? 'Add day' : 'Save', loading: _saving, onPressed: _save),
          const SizedBox(height: 8),
          const Text(
            'Only today or a later day can be chosen. Needs internet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({required this.icon, required this.label, required this.value, required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Row(
            children: [
              Icon(icon, color: AppColors.cyanDark, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                    Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
