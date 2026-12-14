/// What the phone says after an attendance scan (text only, so it can be tested).
///
///   English voice : "K. Perera. Grade 11 Maths."     (the name is in English letters)
///   Sinhala voice : "පැමිණීම සටහන් කළා."  /  "දැනටමත් ලකුණු කර ඇත."  (+ "නොමිලේ." for a free card)
///
/// Without the Sinhala voice on the phone the second part is said in English.
class AttendanceSpeech {
  AttendanceSpeech._();

  static const markedSinhala = 'පැමිණීම සටහන් කළා.';
  static const alreadySinhala = 'දැනටමත් ලකුණු කර ඇත.';
  static const freeSinhala = 'නොමිලේ.';
  static const notOpenSinhala = 'පැමිණීම සටහන් කළ නොහැක.';

  static const markedEnglish = 'Marked.';
  static const alreadyEnglish = 'Already marked.';
  static const freeEnglish = 'Free card.';
  static const notOpenEnglish = 'Not marked.';

  /// "K. Perera. Grade 11 Maths."
  static String namePart({required String name, String className = ''}) {
    final parts = <String>[];
    final n = _titleCase(_clean(name));
    if (n.isNotEmpty) parts.add(n.endsWith('.') ? n : '$n.');
    final c = _titleCase(_clean(className));
    if (c.isNotEmpty) parts.add(c.endsWith('.') ? c : '$c.');
    return parts.join(' ');
  }

  /// The result, in Sinhala (or English when the phone has no Sinhala voice)
  static String resultPart({
    required bool alreadyMarked,
    bool freeCard = false,
    bool notOpen = false,
    required bool sinhala,
  }) {
    final words = <String>[
      if (notOpen)
        sinhala ? notOpenSinhala : notOpenEnglish
      else if (alreadyMarked)
        sinhala ? alreadySinhala : alreadyEnglish
      else
        sinhala ? markedSinhala : markedEnglish,
      if (freeCard && !notOpen) sinhala ? freeSinhala : freeEnglish,
    ];
    return words.join(' ');
  }

  static String _clean(String v) => v.replaceAll(RegExp(r'\s+'), ' ').trim();

  /// "K. PERERA" -> "K. Perera" (some voices spell upper-case words)
  static String _titleCase(String v) => v.split(' ').map((w) {
        if (RegExp(r'^[A-Z]{4,}[.,]?$').hasMatch(w)) return w[0] + w.substring(1).toLowerCase();
        return w;
      }).join(' ');
}
