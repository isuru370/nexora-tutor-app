import 'dart:convert';

/// The number on a printed student QR card (same rules as the server).
///
///   " sa-11045 "           -> SA-11045
///   {"std_ID":"SA11045"}   -> SA11045   (old Nexora cards)
class CardNumber {
  CardNumber._();

  static String? normalize(String? value) {
    var text = (value ?? '').trim();
    if (text.isEmpty) return null;

    if (text.startsWith('{')) {
      try {
        final json = jsonDecode(text);
        if (json is Map && json.isNotEmpty) {
          text = (json['std_ID'] ?? json['card'] ?? json['id'] ?? json.values.first).toString();
        }
      } catch (_) {
        // not JSON: use as it is
      }
    }

    text = text.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return text.isEmpty ? null : text;
  }
}
