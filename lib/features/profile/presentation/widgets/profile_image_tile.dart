import 'package:material_ui/material_ui.dart';
import 'package:nexora_tutor/core/theme/app_theme.dart';
import 'package:nexora_tutor/core/widgets/auth_image.dart';

/// Photo / logo box: tap to change.
class ProfileImageTile extends StatelessWidget {
  const ProfileImageTile({super.key, 
    required this.label,
    required this.url,
    required this.round,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final String? url;
  final bool round;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(round ? 60 : 20);

    return Column(
      children: [
        GestureDetector(
          onTap: busy ? null : onTap,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: radius,
                child: Container(
                  width: 104,
                  height: 104,
                  color: AppColors.cyanLight,
                  padding: round ? EdgeInsets.zero : const EdgeInsets.all(6),
                  child: AuthImage(
                    url: url,
                    fit: round ? BoxFit.cover : BoxFit.contain,
                    placeholder: Icon(
                      round ? Icons.person_outline : Icons.image_outlined,
                      size: 44,
                      color: AppColors.cyanDark,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                  child: busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.photo_camera, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
