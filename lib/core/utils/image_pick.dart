import 'dart:convert';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/theme/app_theme.dart';

/// What the teacher chose in the photo sheet.
sealed class ImagePickResult {
  const ImagePickResult();
}

class ImagePicked extends ImagePickResult {
  const ImagePicked(this.base64);

  /// Small image, base64 (sent as it is to the server)
  final String base64;
}

class ImageRemoved extends ImagePickResult {
  const ImageRemoved();
}

/// Camera / gallery / remove sheet. The image is made small on the phone
/// ([maxSide] px) before it is sent.
Future<ImagePickResult?> pickImage(
  BuildContext context, {
  required bool canRemove,
  int maxSide = 480,
  bool allowCamera = true,
}) async {
  final choice = await showModalBottomSheet<Object>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (allowCamera)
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
          if (canRemove)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Remove', style: TextStyle(color: AppColors.danger)),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
        ],
      ),
    ),
  );

  if (choice == 'remove') return const ImageRemoved();
  if (choice is! ImageSource) return null;

  final file = await ImagePicker().pickImage(
    source: choice,
    maxWidth: maxSide.toDouble(),
    maxHeight: maxSide.toDouble(),
    imageQuality: 80,
  );
  if (file == null) return null;

  return ImagePicked(base64Encode(await file.readAsBytes()));
}
