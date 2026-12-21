import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/cards/presentation/pages/replace_card_page.dart';
import 'package:nexora_tutor/features/enrollments/presentation/pages/add_to_class_page.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/receipt_page.dart';
import 'package:nexora_tutor/features/payments/presentation/widgets/admission_popup.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/student_classes_section.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_edit_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_history_section.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

/// A student, with "Replace card" for a lost card.
/// Returns the changed Student (or null when nothing changed).
class StudentDetailPage extends StatefulWidget {
  const StudentDetailPage({super.key, required this.student});

  final Student student;

  @override
  State<StudentDetailPage> createState() => _StudentDetailPageState();
}

class _StudentDetailPageState extends State<StudentDetailPage> {
  late Student _student = widget.student;
  bool _changed = false;
  bool _busy = false;
  /// Made bigger after "Add to class": the class list loads again
  int _classesVersion = 0;

  /// The Replace card page: reason + fee (or free)
  Future<void> _replaceCard() async {
    final updated = await Navigator.push<Student>(
      context,
      MaterialPageRoute(builder: (_) => ReplaceCardPage(oldCard: _student.cardNumber)),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _student = updated;
      _changed = true;
    });
  }

  /// Edit the details (needs internet)
  Future<void> _edit() async {
    final saved = await Navigator.push<Student>(
      context,
      MaterialPageRoute(builder: (_) => StudentEditPage(student: _student)),
    );
    if (saved == null || !mounted) return;
    setState(() => (_student = saved, _changed = true));
  }

  /// Make active / inactive (never deleted)
  Future<void> _setActive(bool active) async {
    if (!active) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Make ${_student.initialName} inactive?'),
          content: const Text('Nothing is deleted. Scanning the card makes the student active again.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Make inactive')),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final saved = await sl<SetStudentActive>()(_student, active);
      if (!mounted) return;
      setState(() => (_student = saved, _changed = true));
      messenger.showSnackBar(SnackBar(content: Text(active ? '${saved.initialName} is active again.' : '${saved.initialName} is now inactive.')));
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _student;
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed ? _student : null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Student'),
          actions: [
            if (s.isSynced && s.id != null)
              IconButton(
                key: const Key('edit-student'),
                tooltip: 'Edit',
                onPressed: _busy ? null : _edit,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: StudentAvatar(student: s, size: 112)),
            const SizedBox(height: 12),
            Center(child: Text(s.initialName, style: text.headlineSmall)),
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppColors.navyLight, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  s.cardNumber,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
              ),
            ),
            if (!s.isActive) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
                ),
                child: Row(children: [
                  const Icon(Icons.person_off_outlined, color: AppColors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.inactiveReason == 'no_attendance'
                          ? 'Inactive: no attendance for 60 days. Scanning the card makes the student active again.'
                          : 'Inactive (switched off). Scanning the card makes the student active again.',
                      style: const TextStyle(color: AppColors.navy, fontSize: 13),
                    ),
                  ),
                  TextButton(onPressed: _busy ? null : () => _setActive(true), child: const Text('Make active')),
                ]),
              ),
            ],
            const SizedBox(height: 24),
            _Row('Gender', s.gender.label),
            if (s.grade != null) _Row('Grade', s.grade!),
            _Row('Parent mobile', Phone.display(s.guardianMobile)),
            if (s.fullName != null && s.fullName!.isNotEmpty) _Row('Full name', s.fullName!),
            if (s.school != null && s.school!.isNotEmpty) _Row('School', s.school!),
            if (s.whatsappMobile != null && s.whatsappMobile!.isNotEmpty) _Row('WhatsApp', Phone.display(s.whatsappMobile!)),
            if (s.birthday != null) _Row('Birthday', s.birthday!.toIso8601String().substring(0, 10)),
            if (s.address != null && s.address!.isNotEmpty) _Row('Address', s.address!),
            if (!s.isSynced) ...[
              const SizedBox(height: 12),
              const Text(
                'Saved on this phone, waiting for internet.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 24),
            StudentClassesSection(key: ValueKey('classes-$_classesVersion'), student: s),
            const SizedBox(height: 12),
            StudentHistorySection(key: ValueKey(s.id), student: s),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: s)));
                if (mounted) setState(() => _classesVersion++);
              },
              icon: const Icon(Icons.class_outlined),
              label: const Text('Add to class'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s))),
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Pay class fees'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final receipt = await showAdmissionPopup(context, s);
                if (receipt != null && context.mounted) {
                  await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReceiptPage(receipt: receipt)));
                }
              },
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Pay admission'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.border, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy || !s.isSynced ? null : _replaceCard,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.credit_card),
              label: const Text('Replace card (lost card)'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: AppColors.navy,
                side: const BorderSide(color: AppColors.border, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            if (s.isActive && s.isSynced) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _busy ? null : () => _setActive(false),
                icon: const Icon(Icons.person_off_outlined, size: 18),
                label: const Text('Make inactive'),
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.navy)),
          ),
        ],
      ),
    );
  }
}
