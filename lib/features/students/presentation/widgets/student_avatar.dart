import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/storage/token_storage.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

/// Round photo, or the first letter when there is no photo.
/// Server photos need the login token; offline photos come from the phone.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({super.key, required this.student, this.size = 44});

  final Student student;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = Center(
      child: Text(
        student.initial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
          color: AppColors.cyanDark,
        ),
      ),
    );

    Widget? image;
    if (student.localPhoto != null) {
      image = Image.memory(base64Decode(student.localPhoto!), fit: BoxFit.cover, gaplessPlayback: true);
    } else if (student.photoUrl != null) {
      final token = sl<TokenStorage>().cachedToken;
      image = Image.network(
        student.photoUrl!,
        fit: BoxFit.cover,
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
        errorBuilder: (context, error, stack) => letter,
      );
    }

    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: AppColors.cyanLight,
        child: image ?? letter,
      ),
    );
  }
}
