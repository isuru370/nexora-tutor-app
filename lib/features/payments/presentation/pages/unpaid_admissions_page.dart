import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../students/data/models/student_model.dart';
import '../../../students/presentation/pages/card_scanner_page.dart';
import '../../domain/entities/admission.dart';
import '../../domain/usecases/payment_usecases.dart';
import '../widgets/admission_popup.dart';
import 'receipt_page.dart';

final _rs = NumberFormat('#,##0.00');

/// Students who have not paid their admissions. Search or scan a card,
/// tap a student, tick what is paid now, get the receipt.
class UnpaidAdmissionsPage extends StatefulWidget {
  const UnpaidAdmissionsPage({super.key});

  @override
  State<UnpaidAdmissionsPage> createState() => _UnpaidAdmissionsPageState();
}

class _UnpaidAdmissionsPageState extends State<UnpaidAdmissionsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<UnpaidAdmissions> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await sl<GetUnpaidAdmissions>()(search: _search.text);
      if (mounted) setState(() => _rows = rows);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _scan() async {
    final number = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const CardScannerPage()));
    if (number == null || !mounted) return;
    _search.text = number;
    await _load();
    // One student found: open the payment right away
    if (mounted && _rows.length == 1) await _pay(_rows.first);
  }

  Future<void> _pay(UnpaidAdmissions row) async {
    final student = StudentModel.fromJson(row.studentJson);
    final receipt = await showAdmissionPopup(context, student);
    if (receipt == null || !mounted) return;
    await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReceiptPage(receipt: receipt)));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final total = _rows.fold<double>(0, (t, r) => t + r.total);

    return Scaffold(
      appBar: AppBar(title: const Text('Unpaid admissions')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Search name or card',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(tooltip: 'Scan card', icon: const Icon(Icons.qr_code_scanner), onPressed: _scan),
              ),
            ),
          ),

          // Summary
          if (!_loading && _error == null && _rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(gradient: AppColors.heroGradient, borderRadius: BorderRadius.circular(18)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_rows.length} student${_rows.length == 1 ? '' : 's'} not paid',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text('Rs. ${_rs.format(total)}',
                        style: const TextStyle(color: AppColors.cyan, fontSize: 18, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  if (_error != null)
                    Text(_error!, style: const TextStyle(color: AppColors.danger))
                  else if (!_loading && _rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 48),
                      child: Column(
                        children: [
                          Icon(Icons.verified_outlined, color: AppColors.success, size: 40),
                          SizedBox(height: 8),
                          Text('Everyone has paid their admissions.', style: TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                  for (final row in _rows) _Row(row: row, onTap: () => _pay(row)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.onTap});

  final UnpaidAdmissions row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = row.studentJson;
    final name = (s['initial_name'] ?? '').toString();
    final details = [
      (s['card_number'] ?? '').toString(),
      if (s['grade'] != null) 'Grade ${s['grade']}',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.cyanLight,
                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: const TextStyle(color: AppColors.cyanDark, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                      Text(details, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final a in row.admissions)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(a.name,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.warning)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Rs. ${_rs.format(row.total)}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
                    const SizedBox(height: 4),
                    const Text('Pay →', style: TextStyle(color: AppColors.cyanDark, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
