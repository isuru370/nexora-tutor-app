import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_history.dart';

final _rs = NumberFormat('#,##0.00');

/// The month's report for a parent, made into a picture (WhatsApp).
/// A fixed 420 wide card: the same picture on every phone.
class StudentReportCard extends StatelessWidget {
  const StudentReportCard({super.key, required this.student, required this.history, this.className});

  final Student student;
  final StudentHistory history;

  /// The tutor's class name (top of the card)
  final String? className;

  static const width = 420.0;

  @override
  Widget build(BuildContext context) {
    final h = history;
    return Container(
      width: width,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ((className ?? '').isNotEmpty)
                Text(className!, style: const TextStyle(color: AppColors.cyanLight, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('Student report · ${h.monthLabel}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 10),
              Text(student.initialName,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                [student.cardNumber, if ((student.grade ?? '').isNotEmpty) 'Grade ${student.grade}'].join('  ·  '),
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Row(children: [
                _Big(h.percent == null ? '-' : '${h.percent!.round()}%', 'Attendance'),
                _Big('${h.present} / ${h.held}', 'Days came'),
                _Big('Rs. ${_rs.format(h.paid)}', 'Paid'),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (h.classes.isEmpty) const _Muted('No class days this month.'),
              for (final c in h.classes) _ClassBlock(c),
              const SizedBox(height: 6),
              const Text('Payments', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
              const SizedBox(height: 6),
              if (h.payments.where((p) => !p.cancelled).isEmpty) const _Muted('No payments this month.'),
              for (final p in h.payments.where((p) => !p.cancelled))
                for (final (text, amount) in p.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(
                        width: 54,
                        child: Text(p.paidAt == null ? '' : DateFormat('d MMM').format(p.paidAt!),
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ),
                      Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.navy))),
                      Text('Rs. ${_rs.format(amount)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.success)),
                    ]),
                  ),
            ]),
          ),
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: AppColors.navyLight,
            child: Text(
              'Made on ${DateFormat('d MMM yyyy').format(DateTime.now())} · Nexora Tutor',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Big extends StatelessWidget {
  const _Big(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ]),
    );
  }
}

/// One class: name, counts, a box per class day (tick came, cross absent)
class _ClassBlock extends StatelessWidget {
  const _ClassBlock(this.c);

  final HistoryClass c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text([c.className, if (c.categoryName.isNotEmpty) c.categoryName].join(' · '),
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
          ),
          Text(c.percent == null ? '-' : '${c.percent!.round()}%',
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.cyanDark, fontSize: 15)),
        ]),
        const SizedBox(height: 2),
        Text('Came ${c.present} of ${c.held} class days · Absent ${c.absent}',
            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        if (c.days.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 5, runSpacing: 5, children: [
            for (final d in c.days)
              Container(
                width: 44,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: (d.present ? AppColors.success : AppColors.danger).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(children: [
                  Text(DateFormat('d MMM').format(d.date),
                      style: const TextStyle(fontSize: 10, color: AppColors.navy, fontWeight: FontWeight.w600)),
                  Icon(d.present ? Icons.check_rounded : Icons.close_rounded,
                      size: 16, color: d.present ? AppColors.success : AppColors.danger),
                ]),
              ),
          ]),
        ],
      ]),
    );
  }
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(text, style: const TextStyle(color: AppColors.muted)));
}
