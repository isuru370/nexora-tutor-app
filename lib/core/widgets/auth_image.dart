import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:nexora_tutor/core/di/injection.dart';
import 'package:nexora_tutor/core/storage/token_storage.dart';

/// An image from our server (needs the login token), a fresh pick from the
/// phone (base64), or [placeholder] when there is none.
class AuthImage extends StatelessWidget {
  const AuthImage({
    super.key,
    required this.placeholder,
    this.url,
    this.base64,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final String? base64;
  final Widget placeholder;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (base64 != null) {
      return Image.memory(base64Decode(base64!), fit: fit, gaplessPlayback: true);
    }
    if (url != null) {
      final token = sl<TokenStorage>().cachedToken;
      return Image.network(
        url!,
        fit: fit,
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
        errorBuilder: (context, error, stack) => placeholder,
      );
    }
    return placeholder;
  }
}
