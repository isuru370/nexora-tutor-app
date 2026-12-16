import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/classes/presentation/widgets/class_category_card.dart';
import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/classes/data/models/category_type.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_type_dialog.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_fields.dart';
import 'package:nexora_tutor/features/classes/presentation/widgets/class_form_drafts.dart';

/// The whole class on one page: class, categories, schedule, fee options.
/// Returns the saved TutorClass (isSynced = false when saved offline).
class ClassFormPage extends StatefulWidget {
  const ClassFormPage({super.key, this.subject});

  /// Teacher's subject, filled in for them
  final String? subject;

  @override
  State<ClassFormPage> createState() => _ClassFormPageState();
}

class _ClassFormPageState extends State<ClassFormPage> {
  /// The teacher's own category names (from the server / phone)
  List<CategoryType> _types = CategoryType.defaults;

  final _name = TextEditingController();
  final _grade = TextEditingController();
  late final _subject = TextEditingController(text: widget.subject);
  final List<ClassFormCategoryDraft> _categories = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categories.add(_newCategory(_types.first.name));
    _loadTypes();
  }

  Future<void> _loadTypes() async {
    try {
      final types = await sl<GetCategoryTypes>()();
      if (mounted && types.isNotEmpty) setState(() => _types = types);
    } on Failure {
      // Keep the list we have; the teacher can still type a name
    }
  }

  /// "+ New": add a name to the teacher's list and use it in [c]
  Future<void> _newType(ClassFormCategoryDraft c) async {
    final name = await showDialog<String>(context: context, builder: (_) => const ClassFormNewTypeDialog());
    if (name == null || name.trim().isEmpty || !mounted) return;

    try {
      final type = await sl<AddCategoryType>()(name);
      if (!mounted) return;
      setState(() {
        if (!_types.any((t) => t.name.toLowerCase() == type.name.toLowerCase())) {
          _types = [..._types, type];
        }
        c.name.text = type.name;
      });
    } on Failure catch (f) {
      _snack(f.message);
    }
  }

  /// Long press on a name: remove it from the list
  Future<void> _removeType(CategoryType type) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove "${type.name}"?'),
        content: const Text('It is removed from your list. Classes that already use it keep it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    try {
      await sl<RemoveCategoryType>()(type);
      if (mounted) setState(() => _types = _types.where((t) => t != type).toList());
    } on Failure catch (f) {
      _snack(f.message);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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

  ClassFormCategoryDraft _newCategory(String name) {
    final now = DateTime.now();
    return ClassFormCategoryDraft(
      name: name,
      startMonth: DateTime(now.year, now.month),
      endMonth: DateTime(now.year, now.month + 11),
    );
  }

  void _addCategory() {
    final used = _categories.map((c) => c.name.text).toSet();
    final next = _types.map((t) => t.name).firstWhere((s) => !used.contains(s), orElse: () => '');
    setState(() => _categories.add(_newCategory(next)));
  }

  void _removeCategory(ClassFormCategoryDraft c) {
    setState(() => _categories.remove(c));
    c.dispose();
  }

  void _removeOption(ClassFormCategoryDraft c, ClassFormOptionDraft o) {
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
          ClassFormSection(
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
            ClassCategoryCard(
              category: _categories[i],
              index: i,
              types: _types,
              onRemove: _categories.length > 1 ? () => _removeCategory(_categories[i]) : null,
              onNewType: () => _newType(_categories[i]),
              onRemoveType: _removeType,
              onRemoveOption: (o) => _removeOption(_categories[i], o),
              onChanged: () => setState(() {}),
            ),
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
}
