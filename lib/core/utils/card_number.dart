import 'dart:convert';

/// The number on a student ID card (same rules as the server).
///
/// The QR code on every Nexora Tutor card holds:
///   {"name":"nexora_tutor","qr_code":"ST001"}
///
///   " st001 "                                   -> ST001   (typed)
///   {"name":"nexora_tutor","qr_code":"ST001"}   -> ST001   (scanned)
///   any other JSON                              -> null    (not our card)
class CardNumber {
  CardNumber._();

  static const qrName = 'nexora_tutor';

  /// A scanned QR code: only our JSON is a card
  static String? fromQr(String? raw) {
    final text = (raw ?? '').trim();
    return text.startsWith('{') ? normalize(text) : null;
  }

  static String? normalize(String? value) {
    var text = (value ?? '').trim();
    if (text.isEmpty) return null;

    if (text.startsWith('{')) {
      try {
        final json = jsonDecode(text);
        if (json is! Map || json['name'] != qrName || json['qr_code'] == null) return null;
        text = json['qr_code'].toString();
      } catch (_) {
        return null;
      }
    }

    text = text.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return text.isEmpty ? null : text;
  }
}
