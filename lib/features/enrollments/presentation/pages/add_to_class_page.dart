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

final _rs = NumberFormat('#,##0.00');

/// Add a student to a class:
///   Grade -> Class -> Category -> Fee option (or Free card) -> Submit
/// One category at a time; then "Add another category" or Done.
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
    final addedHere = _enrolled.where((e) => _class != null && e.classId == _class!.id).toList();
    final allDone = _class != null && _categories.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('Add ${widget.student.initialName} to a class')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                if (_classes.isEmpty)
                  const Text('No classes yet. Make a class first (with internet).', style: TextStyle(color: AppColors.muted))
                else ...[
                  // 1. Grade
                  DropdownButtonFormField<String>(
                    initialValue: _grade,
                    decoration: const InputDecoration(labelText: 'Grade'),
                    items: [for (final g in grades) DropdownMenuItem(value: g, child: Text(g == _noGrade ? 'No grade' : 'Grade $g'))],
                    onChanged: (g) {
                      setState(() {
                        _grade = g;
                        _class = null;
                        _category = null;
                        _fee = null;
                      });
                      _autoPick();
                    },
                  ),
                  const SizedBox(height: 14),

                  // 2. Class
                  DropdownButtonFormField<TutorClass>(
                    key: ValueKey('class-$_grade'),
                    initialValue: _class,
                    decoration: const InputDecoration(labelText: 'Class'),
                    items: [for (final c in _classesInGrade) DropdownMenuItem(value: c, child: Text(c.name))],
                    onChanged: _grade == null
                        ? null
                        : (c) {
                            setState(() {
                              _class = c;
                              _category = null;
                              _fee = null;
                            });
                            _autoPick();
                          },
                  ),
                  const SizedBox(height: 14),

                  // 3. Category (only this class's, not the ones already joined)
                  if (allDone)
                    const Text('The student is in every category of this class.', style: TextStyle(color: AppColors.muted))
                  else ...[
                    DropdownButtonFormField<ClassCategory>(
                      key: ValueKey('category-${_class?.id}-${_enrolled.length}'),
                      initialValue: _category,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: [for (final c in _categories) DropdownMenuItem(value: c, child: Text(c.name))],
                      onChanged: _class == null
                          ? null
                          : (c) {
                              setState(() {
                                _category = c;
                                _fee = null;
                              });
                              _autoPick();
                            },
                    ),
                    const SizedBox(height: 14),

                    // 4. Fee option (hidden with a free card)
                    if (!_freeCard) ...[
                      DropdownButtonFormField<FeeOption>(
                        key: ValueKey('fee-${_category?.id}-${_enrolled.length}'),
                        initialValue: _fee,
                        decoration: const InputDecoration(labelText: 'Fee option'),
                        items: [
                          for (final o in _category?.feeOptions ?? const <FeeOption>[])
                            DropdownMenuItem(value: o, child: Text('${o.name} · Rs. ${_rs.format(o.amount)}')),
                        ],
                        onChanged: _category == null ? null : (o) => setState(() => _fee = o),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // 5. Free card
                    SwitchListTile(
                      value: _freeCard,
                      onChanged: (on) => setState(() => _freeCard = on),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Free card'),
                      subtitle: const Text('The student does not pay for this category'),
                    ),
                    const SizedBox(height: 8),
                    if (_error != null) ...[ErrorBox(_error!), const SizedBox(height: 12)],
                    LoadingButton(label: 'Submit', loading: _saving, onPressed: _submit),
                  ],
                ],

                // Already added in this class
                if (addedHere.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('In ${_class!.name}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  const SizedBox(height: 8),
                  for (final e in addedHere)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(e.isSynced ? Icons.check_circle : Icons.cloud_upload_outlined, color: AppColors.success),
                      title: Text(e.categoryName),
                      subtitle: Text(e.freeCard ? 'Free card' : '${e.feeOptionName ?? ''} · Rs. ${_rs.format(e.amount)}'),
                    ),
                ],

                const SizedBox(height: 16),
                OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
              ],
            ),
    );
  }
}
