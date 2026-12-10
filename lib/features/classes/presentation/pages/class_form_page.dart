import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/uuid.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../domain/entities/tutor_class.dart';
import '../../domain/usecases/class_usecases.dart';
import '../widgets/month_picker.dart';

/// The whole class on one page: class, categories, schedule, fee options.
/// Returns the saved TutorClass (isSynced = false when saved offline).
class ClassFormPage extends StatefulWidget {
  const ClassFormPage({super.key, this.subject});

  /// Teacher's subject, filled in for them
  final String? subject;

  @override
  State<ClassFormPage> createState() => _ClassFormPageState();
}

class _OptionDraft {
  _OptionDraft({String name = '', String amount = '', this.isDefault = false})
      : name = TextEditingController(text: name),
        amount = TextEditingController(text: amount);

  final Key key = UniqueKey();
  final TextEditingController name;
  final TextEditingController amount;
  bool isDefault;

  void dispose() {
    name.dispose();
    amount.dispose();
  }
}

/// One day a week: Saturday 08:00-10:00, Hall A
class _DayDraft {
  _DayDraft({
    this.day = 6, // Saturday
    this.start = const TimeOfDay(hour: 8, minute: 0),
    this.end = const TimeOfDay(hour: 10, minute: 0),
    String hall = '',
  }) : hall = TextEditingController(text: hall);

  final Key key = UniqueKey();
  int day;
  TimeOfDay start;
  TimeOfDay end;
  final TextEditingController hall;

  void dispose() => hall.dispose();
}

class _CategoryDraft {
  _CategoryDraft({required String name, required this.startMonth, required this.endMonth})
      : name = TextEditingController(text: name),
        days = [_DayDraft()],
        options = [_OptionDraft(name: 'Normal', isDefault: true)];

  final Key key = UniqueKey();
  final TextEditingController name;
  FeeType feeType = FeeType.monthly;
  DateTime startMonth;
  DateTime endMonth;
  final List<_DayDraft> days;
  final List<_OptionDraft> options;

  void dispose() {
    name.dispose();
    for (final d in days) {
      d.dispose();
    }
    for (final o in options) {
      o.dispose();
    }
  }
}

class _ClassFormPageState extends State<ClassFormPage> {
  static const _suggestions = ['Theory', 'Revision', 'Paper class'];

  final _name = TextEditingController();
  final _grade = TextEditingController();
  late final _subject = TextEditingController(text: widget.subject);
  final List<_CategoryDraft> _categories = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categories.add(_newCategory('Theory'));
  }

  @override
  void dispose() {
    _name.dispose();
    _grade.dispose();
    _subject.dispose();
    for (final c in _categories) {
      c.dispose();
    }
    super.dispose();
  }

  _CategoryDraft _newCategory(String name) {
    final now = DateTime.now();
    return _CategoryDraft(
      name: name,
      startMonth: DateTime(now.year, now.month),
      endMonth: DateTime(now.year, now.month + 11),
    );
  }

  void _addCategory() {
    final used = _categories.map((c) => c.name.text).toSet();
    final next = _suggestions.firstWhere((s) => !used.contains(s), orElse: () => '');
    setState(() => _categories.add(_newCategory(next)));
  }

  void _removeCategory(_CategoryDraft c) {
    setState(() => _categories.remove(c));
    c.dispose();
  }

  void _removeOption(_CategoryDraft c, _OptionDraft o) {
    setState(() {
      c.options.remove(o);
      if (o.isDefault && c.options.isNotEmpty) c.options.first.isDefault = true;
    });
    o.dispose();
  }

  static String _hhmm(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  TutorClass _build() => TutorClass(
        clientUuid: newUuid(),
        name: _name.text.trim(),
        grade: _grade.text.trim(),
        subject: _subject.text.trim(),
        categories: [
          for (final c in _categories)
            ClassCategory(
              name: c.name.text.trim(),
              feeType: c.feeType,
              startMonth: c.startMonth,
              endMonth: c.endMonth,
              schedules: [
                for (final d in c.days)
                  ClassSchedule(
                    dayOfWeek: d.day,
                    startTime: _hhmm(d.start),
                    endTime: _hhmm(d.end),
                    hall: d.hall.text.trim(),
                  ),
              ],
              feeOptions: [
                for (final o in c.options)
                  FeeOption(
                    name: o.name.text.trim(),
                    amount: double.tryParse(o.amount.text.trim()) ?? -1,
                    isDefault: o.isDefault,
                  ),
              ],
            ),
        ],
      );

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    // Empty amount -> clear message instead of "less than 0"
    for (final c in _categories) {
      for (final o in c.options) {
        if (o.amount.text.trim().isEmpty) {
          setState(() => _error = '${c.name.text.trim().isEmpty ? 'A category' : c.name.text.trim()}: enter every fee amount.');
          return;
        }
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final saved = await sl<CreateClass>()(_build());
      if (!mounted) return;
      Navigator.pop(context, saved);
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = f.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New class')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          _Section(
            title: 'Class',
            children: [
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Class name', hintText: 'Grade 11 Maths'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _grade,
                      decoration: const InputDecoration(labelText: 'Grade', hintText: '11'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _subject,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Subject', hintText: 'Maths'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          for (var i = 0; i < _categories.length; i++)
            _categoryCard(context, _categories[i], i),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _addCategory,
            icon: const Icon(Icons.add),
            label: const Text('Add category (Revision, Paper class ...)'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.navy,
              side: const BorderSide(color: AppColors.border, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                ErrorBox(_error!),
                const SizedBox(height: 8),
              ],
              LoadingButton(label: 'Save class', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCard(BuildContext context, _CategoryDraft c, int index) {
    final monthFormat = DateFormat('MMM yyyy');

    return _Section(
      key: c.key,
      title: c.name.text.trim().isEmpty ? 'Category ${index + 1}' : c.name.text.trim(),
      action: _categories.length > 1
          ? TextButton(
              onPressed: () => _removeCategory(c),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Remove'),
            )
          : null,
      children: [
        // Name
        Wrap(
          spacing: 8,
          children: [
            for (final s in _suggestions)
              ChoiceChip(
                label: Text(s),
                selected: c.name.text == s,
                onSelected: (_) => setState(() => c.name.text = s),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: c.name,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Category name'),
        ),
        const SizedBox(height: 16),

        // Months
        Row(
          children: [
            Expanded(
              child: _PickerField(
                label: 'From month',
                value: monthFormat.format(c.startMonth),
                icon: Icons.calendar_month_outlined,
                onTap: () async {
                  final picked = await showMonthPicker(context, initial: c.startMonth);
                  if (picked == null) return;
                  setState(() {
                    c.startMonth = picked;
                    if (c.endMonth.isBefore(picked)) c.endMonth = picked;
                  });
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'To month',
                value: monthFormat.format(c.endMonth),
                icon: Icons.calendar_month_outlined,
                onTap: () async {
                  final picked = await showMonthPicker(context, initial: c.endMonth, first: c.startMonth);
                  if (picked != null) setState(() => c.endMonth = picked);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Days (one or more a week)
        const Text('Days and times', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const Text(
          'Add every day this category meets in a week.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        for (final d in c.days) _dayRow(context, c, d),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              final last = c.days.isEmpty ? null : c.days.last;
              c.days.add(_DayDraft(
                day: last == null ? 6 : (last.day % 7) + 1,
                start: last?.start ?? const TimeOfDay(hour: 8, minute: 0),
                end: last?.end ?? const TimeOfDay(hour: 10, minute: 0),
                hall: last?.hall.text ?? '',
              ));
            }),
            icon: const Icon(Icons.add),
            label: const Text('Add another day'),
          ),
        ),
        const SizedBox(height: 8),

        // Fee type
        const Text('How students pay', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final type in FeeType.values) ...[
              Expanded(
                child: _FeeTypeButton(
                  type: type,
                  selected: c.feeType == type,
                  onTap: () => setState(() => c.feeType = type),
                ),
              ),
              if (type != FeeType.values.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),

        // Fee options
        const Text('Fee options', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy)),
        const Text(
          'E.g. Normal 2000, 50% discount 1000, With theory 1800. Tap the circle to pick the default.',
          style: TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 8),
        for (final o in c.options)
          Padding(
            key: o.key,
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Default',
                  onPressed: () => setState(() {
                    for (final other in c.options) {
                      other.isDefault = identical(other, o);
                    }
                  }),
                  icon: Icon(
                    o.isDefault ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: o.isDefault ? AppColors.cyan : AppColors.border,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: o.name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Normal', isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: o.amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    decoration: const InputDecoration(prefixText: 'Rs. ', hintText: '2000', isDense: true),
                  ),
                ),
                if (c.options.length > 1)
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: () => _removeOption(c, o),
                    icon: const Icon(Icons.close, color: AppColors.muted),
                  ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => c.options.add(_OptionDraft())),
            icon: const Icon(Icons.add),
            label: const Text('Add fee option'),
          ),
        ),
      ],
    );
  }

  /// One day row inside a category card.
  Widget _dayRow(BuildContext context, _CategoryDraft c, _DayDraft d) {
    return Container(
      key: d.key,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: d.day,
                  decoration: const InputDecoration(labelText: 'Day', isDense: true),
                  items: [
                    for (var day = 1; day <= 7; day++)
                      DropdownMenuItem(value: day, child: Text(ClassSchedule.dayNames[day - 1])),
                  ],
                  onChanged: (value) => setState(() => d.day = value ?? d.day),
                ),
              ),
              if (c.days.length > 1)
                IconButton(
                  tooltip: 'Remove day',
                  onPressed: () {
                    setState(() => c.days.remove(d));
                    d.dispose();
                  },
                  icon: const Icon(Icons.close, color: AppColors.muted),
                )
              else
                const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Expanded(
                  child: _PickerField(
                    label: 'Start',
                    value: d.start.format(context),
                    icon: Icons.schedule,
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: d.start);
                          if (picked != null) setState(() => d.start = picked);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _PickerField(
                    label: 'End',
                    value: d.end.format(context),
                    icon: Icons.schedule,
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: d.end);
                          if (picked != null) setState(() => d.end = picked);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextField(
              controller: d.hall,
              decoration: const InputDecoration(labelText: 'Hall (optional)', hintText: 'Hall A', isDense: true),
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with a title.
class _Section extends StatelessWidget {
  const _Section({super.key, required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Looks like a text field, opens a picker.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon, size: 20)),
        child: Text(value),
      ),
    );
  }
}

class _FeeTypeButton extends StatelessWidget {
  const _FeeTypeButton({required this.type, required this.selected, required this.onTap});

  final FeeType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: selected ? AppColors.navy : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? AppColors.navy : AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                type.label,
                style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.navy),
              ),
              Text(
                type.hint,
                style: TextStyle(fontSize: 12, color: selected ? Colors.white70 : AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
