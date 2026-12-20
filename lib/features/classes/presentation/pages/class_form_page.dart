import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/classes/presentation/widgets/class_share_field.dart';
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
/// With [existing]: edits that class (needs internet).
class ClassFormPage extends StatefulWidget {
  const ClassFormPage({super.key, this.subject, this.existing});

  /// Teacher's subject, filled in for them
  final String? subject;

  /// The class to edit (null: a new class)
  final TutorClass? existing;

  @override
  State<ClassFormPage> createState() => _ClassFormPageState();
}

class _ClassFormPageState extends State<ClassFormPage> {
  /// The teacher's own category names (from the server / phone)
  List<CategoryType> _types = CategoryType.defaults;

  late final _name = TextEditingController(text: widget.existing?.name);
  late final _grade = TextEditingController(text: widget.existing?.grade);
  late final _subject = TextEditingController(text: widget.existing?.subject ?? widget.subject);
  late final _share = TextEditingController(text: ClassShareField.text(widget.existing?.tutorPercent ?? 100));
  final List<ClassFormCategoryDraft> _categories = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _categories.addAll(existing.categories.map(ClassFormCategoryDraft.from));
    } else {
      _categories.add(_newCategory(_types.first.name));
    }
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
    _share.dispose();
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

  TutorClass _build() => TutorClass(
        id: widget.existing?.id,
        clientUuid: widget.existing?.clientUuid ?? newUuid(),
        name: _name.text.trim(),
        grade: _grade.text.trim(),
        subject: _subject.text.trim(),
        tutorPercent: ClassShareField.parse(_share.text),
        categories: [for (final c in _categories) c.toCategory()],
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
      final saved = widget.existing == null ? await sl<CreateClass>()(_build()) : await sl<UpdateClass>()(_build());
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
      appBar: AppBar(title: Text(widget.existing == null ? 'New class' : 'Edit class')),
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
              const SizedBox(height: 12),
              ClassShareField(controller: _share),
            ],
          ),
          if (widget.existing != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'A new fee or share counts from now. Changed days start from today: days already held stay. '
                'A removed category is hidden; its payments and attendance stay.',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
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
              LoadingButton(label: widget.existing == null ? 'Save class' : 'Save changes', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
