import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/fees/data/models/student_fees.dart';

final _rs = NumberFormat('#,##0.00');

Widget _note(IconData icon, Color color, String text) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
        ],
      ),
    );

/// Monthly class: one month (last paid + 1 at first), its attendance, tute.
class FeeMonthSheet extends StatefulWidget {
  const FeeMonthSheet({super.key, required this.klass, required this.current, required this.pick});

  final FeeClass klass;
  final FeePick? current;
  final FeePick Function(FeeClass c, FeeMonth m, {bool tute}) pick;

  @override
  State<FeeMonthSheet> createState() => _FeeMonthSheetState();
}

class _FeeMonthSheetState extends State<FeeMonthSheet> {
  late FeeMonth? _month;
  late bool _tute;

  FeeClass get c => widget.klass;

  @override
  void initState() {
    super.initState();
    final cur = widget.current;
    _month = (cur != null ? c.months.where((m) => m.month == cur.month).firstOrNull : null) ??
        c.nextMonth ??
        c.months.lastOrNull;
    _tute = cur?.tute ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final m = _month;
    return FeeSheet(
      title: c.name,
      subtitle: 'Last paid: ${c.lastPaidLabel ?? 'Never'}  •  Rs. ${_rs.format(c.amount)} a month',
      children: [
        if (c.months.isEmpty)
          const Text('This class has no months yet.', style: TextStyle(color: AppColors.muted))
        else ...[
          DropdownButtonFormField<String>(
            value: m?.month,
            decoration: const InputDecoration(labelText: 'Month', prefixIcon: Icon(Icons.calendar_month_outlined)),
            items: [
              for (final x in c.months)
                DropdownMenuItem(
                  value: x.month,
                  child: Text(
                      switch (x.status) {
                        FeeStatus.paid => '${x.label}  (paid)',
                        FeeStatus.early => '${x.label}  (early)',
                        _ => x.label,
                      },
                      style: TextStyle(color: x.status == FeeStatus.paid ? AppColors.muted : AppColors.navy)),
                ),
            ],
            onChanged: (v) => setState(() => _month = c.months.firstWhere((x) => x.month == v)),
          ),
          if (m != null) ...[
            const SizedBox(height: 14),
            _attendanceBox(m),
            const SizedBox(height: 10),
            if (m.status == FeeStatus.paid)
              _note(Icons.block, AppColors.danger, 'Already paid${m.receiptNo != null ? ' (${m.receiptNo})' : ''}.')
            else if (m.status == FeeStatus.noAttendance || m.attendance == 0 && m.status == FeeStatus.due)
              _note(Icons.warning_amber_rounded, AppColors.warning, 'No attendance in ${m.label}. You can still take the fee.')
            else if (m.status == FeeStatus.early)
              _note(Icons.fast_forward_outlined, AppColors.cyanDark, 'Early payment: ${m.label} has not started yet.'),
            if (m.canPay)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _tute,
                onChanged: (v) => setState(() => _tute = v ?? false),
                title: Text('Give ${m.label} tute'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
          ],
        ],
      ],
      onRemove: widget.current == null ? null : () => Navigator.pop(context, const <FeePick>[]),
      onOk: m != null && m.canPay ? () => Navigator.pop(context, [widget.pick(c, m, tute: _tute)]) : null,
      okText: m == null ? 'Select' : 'Pay ${m.label} · Rs. ${_rs.format(c.amount)}',
    );
  }

  Widget _attendanceBox(FeeMonth m) {
    final color = m.attendance > 0 ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.how_to_reg_outlined, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text('Attendance in ${m.label}', style: const TextStyle(fontWeight: FontWeight.w600))),
          Text('${m.attendance} ${m.attendance == 1 ? 'day' : 'days'}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

/// Per class day: tick the days that are not paid.
class FeeDaySheet extends StatefulWidget {
  const FeeDaySheet({super.key, required this.klass, required this.current, required this.pick});

  final FeeClass klass;
  final List<FeePick> current;
  final FeePick Function(FeeClass c, FeeDay d) pick;

  @override
  State<FeeDaySheet> createState() => _FeeDaySheetState();
}

class _FeeDaySheetState extends State<FeeDaySheet> {
  late final Set<int> _on;

  FeeClass get c => widget.klass;

  @override
  void initState() {
    super.initState();
    _on = widget.current.isNotEmpty
        ? {for (final p in widget.current) p.sessionId!}
        : {if (c.nextDay case final d?) d.sessionId};
  }

  @override
  Widget build(BuildContext context) {
    final unpaid = c.unpaidDays;
    return FeeSheet(
      title: c.name,
      subtitle: 'Last paid: ${c.lastPaidLabel ?? 'Never'}  •  Rs. ${_rs.format(c.amount)} a day',
      children: [
        if (unpaid.isEmpty)
          _note(Icons.check_circle_outline, AppColors.success, 'All class days the student was present are paid.')
        else ...[
          Text('Days present, not paid (${unpaid.length})', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          for (final d in unpaid)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              value: _on.contains(d.sessionId),
              onChanged: (v) => setState(() => v == true ? _on.add(d.sessionId) : _on.remove(d.sessionId)),
              title: Text(d.label),
              controlAffinity: ListTileControlAffinity.leading,
            ),
        ],
      ],
      onRemove: widget.current.isEmpty ? null : () => Navigator.pop(context, const <FeePick>[]),
      onOk: _on.isEmpty ? null : () => Navigator.pop(context, [for (final d in unpaid) if (_on.contains(d.sessionId)) widget.pick(c, d)]),
      okText: 'Pay ${_on.length} ${_on.length == 1 ? 'day' : 'days'} · Rs. ${_rs.format(_on.length * c.amount)}',
    );
  }
}

class FeeSheet extends StatelessWidget {
  const FeeSheet({super.key, required this.title, required this.subtitle, required this.children, required this.okText, this.onOk, this.onRemove});

  final String title;
  final String subtitle;
  final List<Widget> children;
  final String okText;
  final VoidCallback? onOk;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 16),
              ...children,
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onOk,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: AppColors.navy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(okText, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (onRemove != null)
                TextButton(onPressed: onRemove, child: const Text('Remove from this payment', style: TextStyle(color: AppColors.danger))),
            ],
          ),
        ),
      ),
    );
  }
}
