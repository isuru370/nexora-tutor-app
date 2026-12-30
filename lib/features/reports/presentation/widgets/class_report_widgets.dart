import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/class_report_pdf.dart';

final _rs = NumberFormat('#,##0.00');

class ReportSummary extends StatelessWidget {
  const ReportSummary({super.key, required this.report, this.part = ClassSheet.both});

  final ClassReport report;
  final ClassSheet part;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final att = part != ClassSheet.fees;
    final fee = part != ClassSheet.attendance;
    Widget tile(String value, String label, Color color) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              FittedBox(child: Text(value, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: color))),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ]),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          Text('${r.monthLabel} · ${r.days.length} class days · ${r.monthly ? 'Monthly' : 'Per class day'}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(children: [
            if (att)
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r.percent.toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                  Text('${r.came} present · ${r.absent} absent', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            if (fee)
              Column(crossAxisAlignment: att ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                Text('Rs. ${_rs.format(r.collected)}', style: const TextStyle(color: AppColors.cyan, fontSize: 18, fontWeight: FontWeight.w800)),
                const Text('Collected', style: TextStyle(color: Colors.white70, fontSize: 12)),
                if (r.institute > 0)
                  Text('You Rs. ${_rs.format(r.yourShare)} · Institute Rs. ${_rs.format(r.institute)}',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ]),
          ]),
          const SizedBox(height: 12),
          if (fee)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                tile('${r.counts[ReportStatus.paid] ?? 0}', 'Paid', AppColors.success),
                const SizedBox(width: 6),
                tile('${(r.counts[ReportStatus.unpaid] ?? 0) + (r.counts[ReportStatus.part] ?? 0)}', 'Unpaid', AppColors.danger),
                const SizedBox(width: 6),
                tile('${r.counts[ReportStatus.free] ?? 0}', 'Free card', AppColors.cyanDark),
                if (att) ...[
                  const SizedBox(width: 6),
                  tile('${r.alerts}', 'Present, not paid', AppColors.danger),
                ],
              ]),
            ),
        ],
      ),
    );
  }
}

class ReportStudentRow extends StatelessWidget {
  const ReportStudentRow({super.key, required this.row, required this.days, required this.onPay, this.part = ClassSheet.both});

  final ReportRow row;
  final ClassSheet part;
  final List<ReportDay> days;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final color = switch (row.status) {
      ReportStatus.paid => AppColors.success,
      ReportStatus.unpaid || ReportStatus.part => AppColors.danger,
      ReportStatus.free => AppColors.cyanDark,
      _ => AppColors.muted,
    };
    final att = part != ClassSheet.fees;
    final fee = part != ClassSheet.attendance;
    final canPay = row.status == ReportStatus.unpaid || row.status == ReportStatus.part;
    final alert = fee && row.alert;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: alert ? AppColors.danger.withValues(alpha: 0.04) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: alert ? AppColors.danger.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(row.name,
                      overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy, fontSize: 15)),
                ),
                if (row.isNew)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(color: AppColors.cyanLight, borderRadius: BorderRadius.circular(6)),
                    child: const Text('NEW', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.cyanDark)),
                  ),
              ]),
              Text(row.card, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
          if (fee)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(statusText(row.status).toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
            ),
        ]),
        const SizedBox(height: 10),
        // One dot per class day: green came, red absent, grey not in the class yet
        if (att && days.isNotEmpty)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < days.length; i++) ReportDot(day: days[i], mark: i < row.marks.length ? row.marks[i] : null),
          ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: !att
                ? const SizedBox()
                : Text('Present ${row.came} · Absent ${row.absent} · ${row.percent.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.navyMid)),
          ),
          if (!fee)
            const SizedBox()
          else if (row.paid > 0)
            Text('Rs. ${_rs.format(row.paid)}${row.paidOn != null ? ' · ${row.paidOn}' : ''}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.success))
          else if (canPay)
            TextButton(
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              onPressed: onPay,
              child: const Text('Pay →'),
            ),
        ]),
      ]),
    );
  }
}

class ReportDot extends StatelessWidget {
  const ReportDot({super.key, required this.day, required this.mark});

  final ReportDay day;
  final bool? mark;

  @override
  Widget build(BuildContext context) {
    final color = mark == null ? AppColors.border : (mark! ? AppColors.success : AppColors.danger);
    return Tooltip(
      message: '${day.weekday} ${day.label}: ${mark == null ? 'not in the class yet' : (mark! ? 'present' : 'absent')}',
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color.withValues(alpha: mark == null ? 0.5 : 0.15), shape: BoxShape.circle),
          child: Icon(mark == null ? Icons.remove : (mark! ? Icons.check : Icons.close), size: 13, color: mark == null ? AppColors.muted : color),
        ),
        const SizedBox(height: 2),
        Text(day.label.split(' ').first, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
      ]),
    );
  }
}
