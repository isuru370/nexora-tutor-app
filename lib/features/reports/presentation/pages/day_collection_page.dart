import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/domain/usecases/reports_usecases.dart';
import 'package:nexora_tutor/features/reports/presentation/widgets/phone_report_widgets.dart';

const _methods = {
  'cash': 'Cash',
  'card': 'Card',
  'bank_transfer': 'Bank transfer',
  'online': 'Online',
  'cheque': 'Cheque',
};

/// Daily collection: the money taken on one day and its receipts (needs internet)
class DayCollectionPage extends StatefulWidget {
  const DayCollectionPage({super.key});

  @override
  State<DayCollectionPage> createState() => _DayCollectionPageState();
}

class _DayCollectionPageState extends State<DayCollectionPage> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DayCollection? _data;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => (_loading = true, _error = null));
    try {
      final d = await sl<GetDayCollection>()(_date);
      if (mounted) setState(() => _data = d);
    } on Failure catch (f) {
      if (mounted) {
        setState(() => (_data = null, _error = f.type == FailureType.network ? 'Connect to the internet to see this report.' : f.message));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      appBar: AppBar(title: const Text('Daily collection')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            ReportDateBar(
              date: _date,
              enabled: !_loading,
              onChanged: (v) {
                setState(() => _date = v);
                _load();
              },
            ),
            const SizedBox(height: 12),
            if (_loading && d == null)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              ReportNote(icon: Icons.wifi_off, text: _error!, onRetry: _load)
            else if (d != null) ...[
              ReportStats(items: [
                ('Rs. ${rsFormat.format(d.total)}', 'Collected'),
                ('${d.count}', 'Receipts'),
              ]),
              ReportBox(
                child: Column(children: [
                  _Line('Class fees', d.classFees),
                  _Line('Admissions', d.admissions),
                  if (d.cards > 0) _Line('Card replace', d.cards),
                  if (d.institute > 0) ...[
                    const Divider(height: 18),
                    _Line('Institute share', d.institute, color: AppColors.warning),
                    _Line('Your share', d.total - d.institute, color: AppColors.success, bold: true),
                  ],
                ]),
              ),
              if (d.byMethod.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final e in d.byMethod.entries)
                      CountChip(_methods[e.key] ?? e.key, 'Rs. ${rsFormat.format(e.value)}', AppColors.cyanDark),
                  ]),
                ),
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 18, 2, 0),
                child: Text('Receipts', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy, fontSize: 15)),
              ),
              if (d.receipts.isEmpty) const ReportNote(icon: Icons.receipt_long_outlined, text: 'No payments on this day.'),
              for (final r in d.receipts) _ReceiptTile(r),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.amount, {this.color = AppColors.navy, this.bold = false});

  final String label;
  final double amount;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Text('Rs. ${rsFormat.format(amount)}',
              style: TextStyle(color: color, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
        ]),
      );
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile(this.r);

  final CollectionReceipt r;

  @override
  Widget build(BuildContext context) {
    return ReportBox(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(r.student?.name ?? '-', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
          Text(
            'Rs. ${rsFormat.format(r.total)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: r.cancelled ? AppColors.muted : AppColors.success,
              decoration: r.cancelled ? TextDecoration.lineThrough : null,
            ),
          ),
        ]),
        Text(
          [timeText(r.time), r.receiptNo, _methods[r.method] ?? r.method, if (r.cancelled) 'Cancelled'].join(' · '),
          style: TextStyle(fontSize: 12, color: r.cancelled ? AppColors.danger : AppColors.muted),
        ),
        for (final item in r.items)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(item, style: const TextStyle(fontSize: 13, color: AppColors.navy)),
          ),
      ]),
    );
  }
}
