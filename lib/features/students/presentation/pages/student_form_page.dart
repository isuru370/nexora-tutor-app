import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/uuid.dart';
import '../../../../core/widgets/brand_header.dart';
import '../../../enrollments/presentation/pages/add_to_class_page.dart';
import '../../../payments/presentation/widgets/admission_popup.dart';
import '../../domain/entities/student.dart';
import '../../domain/usecases/student_usecases.dart';
import 'card_scanner_page.dart';

/// Quick add on the phone: card, name, photo (optional), grade, gender,
/// parent mobile. Every other detail is added on the web.
///
/// After Save the page stays open: the admissions popup comes, then
/// Add to class, or Cancel = an empty form for the next student.
class StudentFormPage extends StatefulWidget {
  const StudentFormPage({super.key, this.grades = const [], this.existing = const [], this.onSaved, this.initialCard});

  /// A scanned card that is not in the system yet
  final String? initialCard;

  /// Each saved student (isSynced = false when saved offline)
  final ValueChanged<Student>? onSaved;

  /// Grades already used, shown as quick picks
  final List<String> grades;

  /// Students on the phone (to catch a card number used twice offline)
  final List<Student> existing;

  @override
  State<StudentFormPage> createState() => _StudentFormPageState();
}

class _StudentFormPageState extends State<StudentFormPage> {
  final _card = TextEditingController();
  final _name = TextEditingController();
  final _grade = TextEditingController();
  final _mobile = TextEditingController();

  Gender _gender = Gender.male;

  /// Saved on this page (so a card is not used twice in a row offline)
  final _added = <Student>[];

  /// Empty form for the next student
  void _clear() {
    _card.clear();
    _name.clear();
    _mobile.clear();
    setState(() {
      _photo = null;
      _gender = Gender.male;
      _error = null;
    });
  }
  String? _photo; // base64 JPEG
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.initialCard != null) _card.text = widget.initialCard!;
  }

  @override
  void dispose() {
    _card.dispose();
    _name.dispose();
    _grade.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final number = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CardScannerPage()),
    );
    if (number != null && mounted) setState(() => _card.text = number);
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            if (_photo != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _photo = null);
                },
              ),
          ],
        ),
      ),
    );
    if (source == null) return;

    // Small on the phone already (works offline): max 480 px, JPEG ~70%
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 480,
      maxHeight: 480,
      imageQuality: 70,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _photo = base64Encode(bytes));
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final saved = await sl<AddStudent>()(
        Student(
          clientUuid: newUuid(),
          cardNumber: _card.text,
          initialName: _name.text,
          gender: _gender,
          grade: _grade.text,
          guardianMobile: _mobile.text,
          localPhoto: _photo,
        ),
        existing: [...widget.existing, ..._added],
      );
      if (!mounted) return;
      widget.onSaved?.call(saved);
      _added.add(saved);
      setState(() => _saving = false);

      final action = await showAfterStudentSaved(context, saved);
      if (!mounted) return;

      if (action == AfterSaveAction.addToClass) {
        await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => AddToClassPage(student: saved)));
        // Back here: an empty form for the next student
        if (!mounted) return;
      }
      _clear();
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = f.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New student')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // Photo (optional)
          Center(
            child: GestureDetector(
              onTap: _pickPhoto,
              child: Stack(
                children: [
                  ClipOval(
                    child: Container(
                      width: 112,
                      height: 112,
                      color: AppColors.cyanLight,
                      child: _photo == null
                          ? const Icon(Icons.person_outline, size: 56, color: AppColors.cyanDark)
                          : Image.memory(base64Decode(_photo!), fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                      child: const Icon(Icons.photo_camera, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(child: Text('Photo (optional)', style: TextStyle(color: AppColors.muted, fontSize: 12))),
          const SizedBox(height: 20),

          // Card number: scan or type
          TextField(
            controller: _card,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600, letterSpacing: 1),
            decoration: InputDecoration(
              labelText: 'ID card number',
              hintText: 'Scan the QR card',
              suffixIcon: IconButton(
                tooltip: 'Scan',
                onPressed: _scan,
                icon: const Icon(Icons.qr_code_scanner, color: AppColors.cyanDark),
              ),
            ),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Name with initials', hintText: 'S. Perera'),
          ),
          const SizedBox(height: 14),

          // Grade
          TextField(
            controller: _grade,
            decoration: const InputDecoration(labelText: 'Grade', hintText: '11'),
          ),
          if (widget.grades.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final g in widget.grades)
                  ChoiceChip(
                    label: Text('Grade $g'),
                    selected: _grade.text == g,
                    onSelected: (_) => setState(() => _grade.text = g),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),

          // Gender
          SegmentedButton<Gender>(
            segments: [
              for (final g in Gender.values) ButtonSegment(value: g, label: Text(g.label)),
            ],
            selected: {_gender},
            showSelectedIcon: false,
            onSelectionChanged: (value) => setState(() => _gender = value.first),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _mobile,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              LengthLimitingTextInputFormatter(15),
            ],
            decoration: const InputDecoration(
              labelText: 'Parent mobile',
              hintText: '077 123 4567',
              helperText: 'Fee receipts and reminders are sent by SMS to this number',
              prefixIcon: Icon(Icons.phone_iphone),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Add more details (birthday, school, address ...) on the web.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                ErrorBox(_error!),
                const SizedBox(height: 8),
              ],
              LoadingButton(label: 'Save student', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
