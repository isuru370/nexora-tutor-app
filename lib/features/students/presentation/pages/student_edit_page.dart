import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/students/data/models/student_edit.dart';
import 'package:nexora_tutor/features/students/domain/usecases/student_usecases.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_avatar.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_photo_picker.dart';
import 'package:nexora_tutor/features/students/presentation/widgets/student_photo_sheet.dart';

/// Edit a student's details (needs internet). The card is not changed
/// here: use "Replace card". Returns the saved Student, or null.
class StudentEditPage extends StatefulWidget {
  const StudentEditPage({super.key, required this.student});

  final Student student;

  @override
  State<StudentEditPage> createState() => _StudentEditPageState();
}

class _StudentEditPageState extends State<StudentEditPage> {
  late final Student s = widget.student;
  late final _name = TextEditingController(text: s.initialName);
  late final _fullName = TextEditingController(text: s.fullName ?? '');
  late final _grade = TextEditingController(text: s.grade ?? '');
  late final _school = TextEditingController(text: s.school ?? '');
  late final _mobile = TextEditingController(text: s.guardianMobile);
  late final _whatsapp = TextEditingController(text: s.whatsappMobile ?? '');
  late final _address = TextEditingController(text: s.address ?? '');
  late Gender _gender = s.gender;
  late DateTime? _birthday = s.birthday;

  /// A new photo (base64), or the old one removed
  String? _photo;
  bool _removePhoto = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _fullName, _grade, _school, _mobile, _whatsapp, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _hasPhoto => _photo != null || (!_removePhoto && s.photoUrl != null);

  Future<void> _changePhoto() async {
    final choice = await showStudentPhotoSheet(context, hasPhoto: _hasPhoto);
    if (choice == null || !mounted) return;
    setState(() => switch (choice) {
          NewPhoto(:final base64) => (_photo = base64, _removePhoto = false),
          RemovePhoto() => (_photo = null, _removePhoto = true),
        });
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 15),
      firstDate: DateTime(now.year - 80),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthday = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final saved = await sl<UpdateStudent>()(
        s,
        StudentEdit(
          initialName: _name.text,
          gender: _gender,
          guardianMobile: _mobile.text,
          fullName: _fullName.text,
          grade: _grade.text,
          school: _school.text,
          whatsappMobile: _whatsapp.text,
          birthday: _birthday,
          address: _address.text,
          photo: _photo,
          removePhoto: _removePhoto && _photo == null,
        ),
      );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('${saved.initialName} saved.')));
      Navigator.pop(context, saved);
    } on Failure catch (f) {
      messenger.showSnackBar(SnackBar(content: Text(f.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')), LengthLimitingTextInputFormatter(15)];
    return Scaffold(
      appBar: AppBar(title: const Text('Edit student')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_photo != null || _removePhoto)
            StudentPhotoPicker(photo: _photo, onTap: _changePhoto)
          else
            Center(
              child: GestureDetector(
                key: const Key('edit-photo'),
                onTap: _changePhoto,
                child: StudentAvatar(student: s, size: 112),
              ),
            ),
          Center(child: TextButton(onPressed: _changePhoto, child: const Text('Change photo'))),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Card ${s.cardNumber} (use Replace card for a lost card)',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
          const SizedBox(height: 16),
          _field(_name, 'Name with initials', key: 'name'),
          _field(_fullName, 'Full name'),
          SegmentedButton<Gender>(
            segments: [for (final g in Gender.values) ButtonSegment(value: g, label: Text(g.label))],
            selected: {_gender},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _gender = v.first),
          ),
          const SizedBox(height: 16),
          _field(_grade, 'Grade'),
          _field(_school, 'School'),
          _field(_mobile, 'Parent mobile', key: 'mobile', phone: phone,
              helper: 'Fee receipts and reminders are sent by SMS to this number'),
          _field(_whatsapp, 'WhatsApp number (optional)', phone: phone),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cake_outlined),
            title: Text(_birthday == null ? 'Birthday (optional)' : _date(_birthday!)),
            trailing: _birthday == null
                ? const Icon(Icons.edit_calendar_outlined)
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: () => setState(() => _birthday = null),
                    icon: const Icon(Icons.close),
                  ),
            onTap: _pickBirthday,
          ),
          const SizedBox(height: 8),
          _field(_address, 'Address (optional)', lines: 2),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('save-student'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: _saving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save changes'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Needs internet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? key,
    String? helper,
    List<TextInputFormatter>? phone,
    int lines = 1,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          key: key == null ? null : Key(key),
          controller: c,
          maxLines: lines,
          keyboardType: phone != null ? TextInputType.phone : null,
          inputFormatters: phone,
          textCapitalization: phone != null ? TextCapitalization.none : TextCapitalization.words,
          decoration: InputDecoration(labelText: label, helperText: helper),
        ),
      );

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
