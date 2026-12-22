import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/storage/token_storage.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

/// Round photo, or the initials ("AB") when there is no photo.
/// Server photos need the login token; offline photos come from the phone.
class StudentAvatar extends StatelessWidget {
  const StudentAvatar({super.key, required this.student, this.size = 44});

  final Student student;
  final double size;

  @override
  Widget build(BuildContext context) {
    // The same soft colour for a student every time (from the name)
    final (bg, fg) = _colors[student.initialName.codeUnits.fold(0, (a, b) => a + b) % _colors.length];
    final letter = Container(
      color: bg,
      alignment: Alignment.center,
      child: Text(
        student.initial,
        style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, color: fg, letterSpacing: 0.5),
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
        color: AppColors.navyLight,
        child: image ?? letter,
      ),
    );
  }
}

const _colors = [
  (Color(0xFFD9F4F8), Color(0xFF1D87A2)), // cyan
  (Color(0xFFE3E9FB), Color(0xFF3B5BBA)), // blue
  (Color(0xFFDDF3E8), Color(0xFF1F8A5B)), // green
  (Color(0xFFFBEBD9), Color(0xFFB4630E)), // orange
  (Color(0xFFF1E4F7), Color(0xFF8443A8)), // purple
  (Color(0xFFF9E1E4), Color(0xFFB83A4B)), // rose
];
