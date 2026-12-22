import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/brand_header.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/class_pick_widgets.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/student_classes_section.dart';

final _rs = NumberFormat('#,##0.00');

/// The student's classes:
///   top: the classes now, "Change" for the fee or a free card
///   below: add to a new class: Grade + Class -> Category -> Fee (or Free card)
class AddToClassPage extends StatefulWidget {
  const AddToClassPage({super.key, required this.student});

  final Student student;

  @override
  State<AddToClassPage> createState() => _AddToClassPageState();
}

const _noGrade = '—';

class _AddToClassPageState extends State<AddToClassPage> {
  List<TutorClass> _classes = const [];
  List<Enrollment> _enrolled = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  String? _grade;
  TutorClass? _class;
  ClassCategory? _category;
  FeeOption? _fee;
  bool _freeCard = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await sl<GetClasses>()();
      final enrolled = await sl<GetStudentEnrollments>()(widget.student);
      if (!mounted) return;

      // Only classes the server has (a class made offline needs internet first)
      final classes = list.classes.where((c) => c.id != null).toList();
      final grades = _gradesOf(classes);
      setState(() {
        _classes = classes;
        _enrolled = enrolled;
        // The student's own grade first
        _grade = grades.contains(widget.student.grade) ? widget.student.grade : (grades.length == 1 ? grades.first : null);
        _loading = false;
      });
      _autoPick();
    } on Failure catch (f) {
      if (mounted) {
        setState(() {
          _error = f.message;
          _loading = false;
        });
      }
    }
  }

  static List<String> _gradesOf(List<TutorClass> classes) =>
      {for (final c in classes) (c.grade == null || c.grade!.trim().isEmpty) ? _noGrade : c.grade!}.toList()..sort();

  List<TutorClass> get _classesInGrade => _classes.where((c) => (c.grade == null || c.grade!.trim().isEmpty ? _noGrade : c.grade) == _grade).toList();

  /// Categories of the class the student is not in yet
  List<ClassCategory> get _categories =>
      (_class?.categories ?? const <ClassCategory>[]).where((c) => !_enrolled.any((e) => e.categoryId == c.id)).toList();

  /// One choice only: choose it
  void _autoPick() {
    setState(() {
      if (_class == null && _classesInGrade.length == 1) _class = _classesInGrade.first;
      if (_category == null && _categories.length == 1) _category = _categories.first;
      if (_category != null && _fee == null && _category!.feeOptions.isNotEmpty) {
        _fee = _category!.feeOptions.firstWhere((o) => o.isDefault, orElse: () => _category!.feeOptions.first);
      }
    });
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await sl<EnrollStudent>()(
        student: widget.student,
        tutorClass: _class,
        category: _category,
        feeOption: _fee,
        freeCard: _freeCard,
        already: _enrolled,
      );
      if (!mounted) return;
      setState(() {
        _enrolled = [saved, ..._enrolled];
        _category = null;
        _fee = null;
        _freeCard = false;
      });
      _autoPick();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved.isSynced
            ? 'Added to ${saved.className} - ${saved.categoryName}.'
            : 'Saved on this phone. It will be sent when you are online.'),
      ));
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grades = _gradesOf(_classes);
    final allDone = _class != null && _categories.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Classes')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                StudentStrip(student: widget.student),

                // The classes now: Change = another fee option or a free card
                StudentClassesSection(
                  key: ValueKey('now-${_enrolled.length}'),
                  student: widget.student,
                  title: 'In these classes',
                  emptyText: 'Not in a class yet.',
                ),

                const SizedBox(height: 22),
                const Text('Add to a new class',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
                const SizedBox(height: 10),
                Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  child: _classes.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('No classes yet. Make a class first (with internet).',
                              style: TextStyle(color: AppColors.muted)),
                        )
                      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          const StepLabel(1, 'Class'),
                          Row(children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<String>(
                                initialValue: _grade,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Grade'),
                                items: [
                                  for (final g in grades)
                                    DropdownMenuItem(value: g, child: Text(g == _noGrade ? 'None' : g)),
                                ],
                                onChanged: (g) {
                                  setState(() => (_grade = g, _class = null, _category = null, _fee = null));
                                  _autoPick();
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 5,
                              child: DropdownButtonFormField<TutorClass>(
                                key: ValueKey('class-$_grade'),
                                initialValue: _class,
                                isExpanded: true,
                                decoration: const InputDecoration(labelText: 'Class'),
                                items: [
                                  for (final c in _classesInGrade)
                                    DropdownMenuItem(value: c, child: Text(c.name, overflow: TextOverflow.ellipsis)),
                                ],
                                onChanged: _grade == null
                                    ? null
                                    : (c) {
                                        setState(() => (_class = c, _category = null, _fee = null));
                                        _autoPick();
                                      },
                              ),
                            ),
                          ]),
                          if (allDone)
                            const Padding(
                              padding: EdgeInsets.only(top: 14),
                              child: Text('Already in every category of this class. Use "Change" above for the fee.',
                                  style: TextStyle(color: AppColors.muted)),
                            )
                          else if (_class != null) ...[
                            const StepLabel(2, 'Category'),
                            for (final c in _categories)
                              PickTile(
                                key: Key('category-${c.id}'),
                                title: c.name,
                                subtitle: c.feeType == FeeType.monthly ? 'Monthly fee' : 'Fee per class day',
                                selected: _category == c,
                                onTap: () {
                                  setState(() => (_category = c, _fee = null));
                                  _autoPick();
                                },
                              ),
                            if (_category != null) ...[
                              const StepLabel(3, 'Fee'),
                              SwitchListTile(
                                key: const Key('add-free-card'),
                                value: _freeCard,
                                onChanged: (on) => setState(() => _freeCard = on),
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Free card', style: TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: const Text('Nothing to pay for this category'),
                              ),
                              if (!_freeCard)
                                for (final o in _category!.feeOptions)
                                  PickTile(
                                    key: Key('fee-${o.id}'),
                                    title: o.name,
                                    trailing: 'Rs. ${_rs.format(o.amount)}',
                                    selected: _fee == o,
                                    onTap: () => setState(() => _fee = o),
                                  ),
                            ],
                            const SizedBox(height: 12),
                            if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 12)],
                            LoadingButton(label: 'Add to this class', loading: _saving, onPressed: _submit),
                          ],
                        ]),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
              ],
            ),
    );
  }
}
