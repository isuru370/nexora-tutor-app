import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/cards/presentation/pages/replace_card_page.dart';
import 'package:nexora_tutor/features/enrollments/presentation/pages/add_to_class_page.dart';
import 'package:nexora_tutor/features/payments/presentation/pages/receipt_page.dart';
import 'package:nexora_tutor/features/payments/presentation/widgets/admission_popup.dart';
import 'package:nexora_tutor/features/enrollments/presentation/widgets/student_classes_section.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/pages/student_edit_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_history_section.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_profile_widgets.dart';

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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            StudentProfileHeader(student: s),
            const SizedBox(height: 10),
            Row(children: [
              QuickAction(
                key: const Key('quick-fees'),
                icon: Icons.payments_outlined,
                label: 'Pay fees',
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s))),
              ),
              QuickAction(
                icon: Icons.receipt_long_outlined,
                label: 'Admission',
                color: AppColors.navyMid,
                onTap: () async {
                  final receipt = await showAdmissionPopup(context, s);
                  if (receipt != null && context.mounted) {
                    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReceiptPage(receipt: receipt)));
                  }
                },
              ),
              QuickAction(
                icon: Icons.call_outlined,
                label: 'Call parent',
                color: AppColors.success,
                onTap: () => callNumber(s.guardianMobile),
              ),
              QuickAction(
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                color: const Color(0xFF1FA855),
                onTap: () => openWhatsApp((s.whatsappMobile ?? '').isNotEmpty ? s.whatsappMobile! : s.guardianMobile),
              ),
            ]),
            if (!s.isActive) ...[
              const SizedBox(height: 12),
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
            if (!s.isSynced)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Saved on this phone, waiting for internet.', style: TextStyle(color: AppColors.muted)),
              ),
            const ProfileHeading('Details'),
            StudentInfoCard(student: s),
            const SizedBox(height: 8),
            StudentClassesSection(key: ValueKey('classes-$_classesVersion'), student: s),
            FilledButton.tonalIcon(
              key: const Key('add-to-class'),
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: s)));
                if (mounted) setState(() => _classesVersion++);
              },
              icon: const Icon(Icons.add),
              label: const Text('Add to a class'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
            const SizedBox(height: 22),
            StudentHistorySection(key: ValueKey(s.id), student: s),
            const ProfileHeading('More'),
            Card(
              margin: EdgeInsets.zero,
              child: Column(children: [
                ProfileActionTile(
                  icon: Icons.credit_card,
                  text: 'Replace card (lost card)',
                  onTap: _busy || !s.isSynced ? null : _replaceCard,
                ),
                if (s.isActive && s.isSynced) ...[
                  const Divider(height: 1),
                  ProfileActionTile(
                    icon: Icons.person_off_outlined,
                    text: 'Make inactive',
                    color: AppColors.muted,
                    onTap: _busy ? null : () => _setActive(false),
                  ),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

