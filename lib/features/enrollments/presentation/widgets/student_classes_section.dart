import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';
import 'package:nexora_tutor/features/classes/domain/usecases/class_usecases.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/domain/usecases/enrollment_usecases.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/change_fee_sheet.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

final _rs = NumberFormat('#,##0.00');

/// On the student page: the student's classes and fee, with "Change"
/// (another fee option or a free card, from today).
class StudentClassesSection extends StatefulWidget {
  const StudentClassesSection({super.key, required this.student, this.emptyText, this.title = 'Classes'});

  final Student student;

  /// Shown when the student is in no class (null = show nothing)
  final String? emptyText;
  final String title;

  @override
  State<StudentClassesSection> createState() => _StudentClassesSectionState();
}

class _StudentClassesSectionState extends State<StudentClassesSection> {
  List<Enrollment> _list = const [];
  List<TutorClass> _classes = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await sl<GetStudentEnrollments>()(widget.student);
      final classes = (await sl<GetClasses>()()).classes;
      if (mounted) setState(() => (_list = list, _classes = classes));
    } on Failure {
      // The page still works; the list stays empty
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The fee options of the enrollment's category (from the phone's classes)
  List<FeeOption> _options(Enrollment e) {
    final c = _classes.where((c) => c.id == e.classId).firstOrNull;
    final cat = c?.categories.where((k) => k.id == e.categoryId).firstOrNull;
    return cat?.feeOptions.where((o) => o.id != null).toList() ?? const [];
  }

  Future<void> _change(Enrollment e) async {
    final saved = await showChangeFeeSheet(context, e, _options(e));
    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${e.className}: ${saved.freeCard ? 'Free card' : saved.feeOptionName ?? 'fee'} from today.'),
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || (_list.isEmpty && widget.emptyText == null)) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
          child: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy)),
        ),
        if (_list.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(14)),
            child: Text(widget.emptyText!, style: const TextStyle(color: AppColors.muted)),
          ),
        for (final e in _list)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${e.className} · ${e.categoryName}',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  const SizedBox(height: 2),
                  Text(
                    e.freeCard ? 'Free card' : '${e.feeOptionName ?? 'Fee'} · Rs. ${_rs.format(e.amount)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: e.freeCard ? AppColors.success : AppColors.muted,
                      fontWeight: e.freeCard ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (!e.isSynced)
                    const Text('Waiting for internet', style: TextStyle(fontSize: 12, color: AppColors.warning)),
                ]),
              ),
              if (e.isSynced && e.id != null)
                TextButton(
                  key: Key('change-fee-${e.id}'),
                  onPressed: () => _change(e),
                  child: const Text('Change'),
                ),
            ]),
          ),
      ],
    );
  }
}
