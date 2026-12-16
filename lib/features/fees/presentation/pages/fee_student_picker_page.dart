import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/pages/card_scanner_page.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';

import 'package:nexora_tutor/features/fees/presentation/pages/class_fees_page.dart';

/// Drawer "Class fees": find the student (search or scan), then pay.
class FeeStudentPickerPage extends StatefulWidget {
  const FeeStudentPickerPage({super.key});

  @override
  State<FeeStudentPickerPage> createState() => _FeeStudentPickerPageState();
}

class _FeeStudentPickerPageState extends State<FeeStudentPickerPage> {
  List<Student> _all = const [];
  String _query = '';
  bool _loading = true;
  String? _error;
  late final Future<void> _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = _load();
    // Payments start with the camera: scan the card first, search only if needed
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _load() async {
    try {
      final list = await sl<GetStudents>()();
      if (mounted) setState(() => (_all = list.students, _loading = false));
    } on Failure catch (f) {
      if (mounted) setState(() => (_error = f.message, _loading = false));
    }
  }

  List<Student> get _shown {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _all;
    final digits = q.replaceAll(RegExp(r'\D'), '');
    return _all.where((s) {
      return s.initialName.toLowerCase().contains(q) ||
          s.cardNumber.toLowerCase().contains(q) ||
          (digits.length >= 3 && s.guardianMobile.contains(digits.startsWith('0') ? digits.substring(1) : digits));
    }).toList();
  }

  Future<void> _scan() async {
    final number = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const CardScannerPage()));
    final card = CardNumber.normalize(number);
    if (card == null || !mounted) return;
    await _loaded;
    if (!mounted) return;
    final found = _all.where((s) => s.cardNumber == card).firstOrNull;
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No student has $card.')));
      return;
    }
    _open(found);
  }

  void _open(Student s) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ClassFeesPage(student: s)));

  @override
  Widget build(BuildContext context) {
    final list = _shown;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class fees'),
        actions: [IconButton(tooltip: 'Scan the card', onPressed: _scan, icon: const Icon(Icons.qr_code_scanner))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name, card or parent\'s mobile'),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final s = list[i];
                          return ListTile(
                            leading: StudentAvatar(student: s, size: 40),
                            title: Text(s.initialName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text([s.cardNumber, if ((s.grade ?? '').isNotEmpty) 'Grade ${s.grade}'].join('  •  ')),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open(s),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
