import 'package:equatable/equatable.dart';

enum Gender {
  male,
  female;

  String get label => this == male ? 'Male' : 'Female';

  static Gender parse(String? value) => value == 'female' ? female : male;
}

/// A student. The phone adds the short form; the web has every detail.
class Student extends Equatable {
  const Student({
    required this.clientUuid,
    required this.cardNumber,
    required this.initialName,
    required this.gender,
    required this.guardianMobile,
    this.id,
    this.grade,
    this.fullName,
    this.school,
    this.photoUrl,
    this.localPhoto,
    this.isSynced = true,
    this.isActive = true,
    this.inactiveAt,
    this.inactiveReason,
    this.birthday,
    this.whatsappMobile,
    this.address,
  });

  /// null until the server has it (added offline)
  final int? id;
  final String clientUuid;

  /// Number on the printed QR card
  final String cardNumber;

  /// S. Perera
  final String initialName;
  final Gender gender;
  final String? grade;

  /// Parent mobile, 94XXXXXXXXX (SMS go here)
  final String guardianMobile;

  final String? fullName;
  final String? school;

  /// Server photo (needs the login token)
  final String? photoUrl;

  /// Photo taken offline, base64 JPEG, sent with the student
  final String? localPhoto;

  /// false = saved on this phone, waiting for internet
  final bool isSynced;

  /// Inactive: switched off, or 60 days with no attendance (never deleted)
  final bool isActive;
  final DateTime? inactiveAt;

  /// manual | no_attendance
  final String? inactiveReason;

  /// More details (edited on the phone or the web)
  final DateTime? birthday;
  final String? whatsappMobile;
  final String? address;

  bool get hasPhoto => photoUrl != null || localPhoto != null;

  /// "S. Perera" -> "P"
  /// For the round picture: "A. Bandaranayake" -> "AB", "H. K. Perera" -> "HP",
  /// "Kasun" -> "K"
  String get initial {
    final parts = initialName.split(RegExp(r'[\s.]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props =>
      [id, clientUuid, cardNumber, initialName, gender, grade, guardianMobile, fullName, school, photoUrl, localPhoto, isSynced, isActive, inactiveAt, inactiveReason, birthday, whatsappMobile, address];
}
