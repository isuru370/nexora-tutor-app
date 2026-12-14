import 'package:equatable/equatable.dart';

/// What the tutor fills in on the profile page.
class ProfileForm extends Equatable {
  const ProfileForm({
    required this.name,
    required this.businessName,
    required this.email,
    this.whatsapp,
    this.address,
    this.town,
    this.subjects = const [],
    this.grades = const [],
  });

  final String name;
  final String businessName;
  final String email;
  final String? whatsapp;
  final String? address;
  final String? town;
  final List<String> subjects;
  final List<String> grades;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'business_name': businessName.trim(),
        'email': email.trim(),
        if ((whatsapp ?? '').trim().isNotEmpty) 'whatsapp': whatsapp!.trim(),
        if ((address ?? '').trim().isNotEmpty) 'address': address!.trim(),
        if ((town ?? '').trim().isNotEmpty) 'town': town!.trim(),
        'subjects': subjects,
        'grades': grades,
      };

  @override
  List<Object?> get props => [name, businessName, email, whatsapp, address, town, subjects, grades];
}
