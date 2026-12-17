import 'package:nexora_tutor/features/students/data/models/student.dart';

/// JSON <-> Student.
///  - fromJson / toJson: server format (also the offline copy)
///  - toRequestJson: body for POST /students
class StudentModel {
  StudentModel._();

  static Student fromJson(Map<String, dynamic> json) => Student(
        id: (json['id'] as num?)?.toInt(),
        clientUuid: (json['client_uuid'] ?? '').toString(),
        cardNumber: (json['card_number'] ?? '').toString(),
        initialName: (json['initial_name'] ?? '').toString(),
        gender: Gender.parse(json['gender'] as String?),
        grade: json['grade'] as String?,
        guardianMobile: (json['guardian_mobile'] ?? '').toString(),
        fullName: json['full_name'] as String?,
        school: json['school'] as String?,
        photoUrl: json['photo_url'] as String?,
        localPhoto: json['local_photo'] as String?,
        isSynced: json['is_synced'] != false,
        isActive: json['is_active'] != false,
        inactiveAt: DateTime.tryParse((json['inactive_at'] ?? '').toString())?.toLocal(),
        inactiveReason: json['inactive_reason'] as String?,
        birthday: DateTime.tryParse((json['birthday'] ?? '').toString()),
        whatsappMobile: json['whatsapp_mobile'] as String?,
        address: json['address'] as String?,
      );

  static Map<String, dynamic> toJson(Student s) => {
        'id': s.id,
        'client_uuid': s.clientUuid,
        'card_number': s.cardNumber,
        'initial_name': s.initialName,
        'gender': s.gender.name,
        'grade': s.grade,
        'guardian_mobile': s.guardianMobile,
        'full_name': s.fullName,
        'school': s.school,
        'photo_url': s.photoUrl,
        if (s.localPhoto != null) 'local_photo': s.localPhoto,
        'is_synced': s.isSynced,
        'is_active': s.isActive,
        'inactive_at': s.inactiveAt?.toUtc().toIso8601String(),
        'inactive_reason': s.inactiveReason,
        'birthday': s.birthday?.toIso8601String().substring(0, 10),
        'whatsapp_mobile': s.whatsappMobile,
        'address': s.address,
      };

  static Map<String, dynamic> toRequestJson(Student s) => {
        'client_uuid': s.clientUuid,
        'card_number': s.cardNumber,
        'initial_name': s.initialName,
        'gender': s.gender.name,
        if (s.grade != null) 'grade': s.grade,
        'guardian_mobile': s.guardianMobile,
        if (s.localPhoto != null) 'photo': s.localPhoto,
      };
}
