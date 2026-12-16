import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';

/// The round photo on the new student form (tap to take / pick one)
class StudentPhotoPicker extends StatelessWidget {
  const StudentPhotoPicker({super.key, required this.photo, required this.onTap});

  /// base64 JPEG, or null
  final String? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Center(
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
            ClipOval(
              child: Container(
                width: 112,
                height: 112,
                color: AppColors.cyanLight,
                child: photo == null
                    ? const Icon(Icons.person_outline, size: 56, color: AppColors.cyanDark)
                    : Image.memory(base64Decode(photo!), fit: BoxFit.cover),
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
    );
}
