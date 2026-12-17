import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// What the tutor chose in the photo sheet
sealed class PhotoChoice {
  const PhotoChoice();
}

/// A new photo (base64 JPEG, small)
class NewPhoto extends PhotoChoice {
  const NewPhoto(this.base64);
  final String base64;
}

/// Remove the photo
class RemovePhoto extends PhotoChoice {
  const RemovePhoto();
}

/// Take a photo / choose from gallery / remove. Null = nothing changed.
Future<PhotoChoice?> showStudentPhotoSheet(BuildContext context, {required bool hasPhoto}) async {
  final source = await showModalBottomSheet<Object>(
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
          if (hasPhoto)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Remove photo', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(context, const RemovePhoto()),
            ),
        ],
      ),
    ),
  );
  if (source is RemovePhoto) return source;
  if (source is! ImageSource) return null;

  // Small: max 480 px, JPEG ~70%
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 480,
    maxHeight: 480,
    imageQuality: 70,
    preferredCameraDevice: CameraDevice.rear,
  );
  if (file == null) return null;
  return NewPhoto(base64Encode(await file.readAsBytes()));
}
