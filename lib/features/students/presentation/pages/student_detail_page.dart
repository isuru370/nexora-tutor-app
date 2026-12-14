import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/phone.dart';
import '../../../enrollments/presentation/pages/add_to_class_page.dart';
import '../../../payments/presentation/pages/receipt_page.dart';
import '../../../payments/presentation/widgets/admission_popup.dart';
import '../../domain/entities/student.dart';
import '../../domain/usecases/student_usecases.dart';
import '../widgets/student_avatar.dart';
import 'card_scanner_page.dart';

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

  Future<void> _replaceCard() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace card?'),
        content: Text(
          'Scan the new card. The old card ${_student.cardNumber} will stop working for good.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Scan new card')),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    final number = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CardScannerPage()),
    );
    if (number == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final updated = await sl<ReplaceCard>()(_student, number);
      if (!mounted) return;
      setState(() {
        _student = updated;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('New card ${updated.cardNumber} given. The old card no longer works.')),
      );
    } on Failure catch (f) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(f.message)));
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
        appBar: AppBar(title: const Text('Student')),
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
            const SizedBox(height: 24),
            _Row('Gender', s.gender.label),
            if (s.grade != null) _Row('Grade', s.grade!),
            _Row('Parent mobile', Phone.display(s.guardianMobile)),
            if (s.fullName != null && s.fullName!.isNotEmpty) _Row('Full name', s.fullName!),
            if (s.school != null && s.school!.isNotEmpty) _Row('School', s.school!),
            if (!s.isSynced) ...[
              const SizedBox(height: 12),
              const Text(
                'Saved on this phone, waiting for internet.',
                style: TextStyle(color: AppColors.muted),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: s))),
              icon: const Icon(Icons.class_outlined),
              label: const Text('Add to class'),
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
            const SizedBox(height: 8),
            const Text(
              'Other details are changed on the web.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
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
