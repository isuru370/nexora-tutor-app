import 'package:nexora_tutor/features/students/data/models/student.dart';

/// What the tutor changed on the edit page (PUT /students/{id}).
/// The card number never changes here: use Replace card.
class StudentEdit {
  const StudentEdit({
    required this.initialName,
    required this.gender,
    required this.guardianMobile,
    this.fullName,
    this.grade,
    this.school,
    this.whatsappMobile,
    this.birthday,
    this.address,
    this.photo,
    this.removePhoto = false,
  });

  final String initialName;
  final Gender gender;
  final String guardianMobile;
  final String? fullName;
  final String? grade;
  final String? school;
  final String? whatsappMobile;
  final DateTime? birthday;
  final String? address;

  /// New photo, base64 JPEG
  final String? photo;
  final bool removePhoto;

  Map<String, dynamic> toJson() => {
        'initial_name': initialName.trim(),
        'gender': gender.name,
        'guardian_mobile': guardianMobile,
        'full_name': _or(fullName),
        'grade': _or(grade),
        'school': _or(school),
        'whatsapp_mobile': _or(whatsappMobile),
        'birthday': birthday?.toIso8601String().substring(0, 10),
        'address': _or(address),
        if (photo != null) 'photo': photo,
        if (removePhoto) 'remove_photo': true,
      };

  static String? _or(String? v) => (v ?? '').trim().isEmpty ? null : v!.trim();
}
