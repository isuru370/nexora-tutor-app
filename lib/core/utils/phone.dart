/// Sri Lankan mobile numbers (same rules as the server's Phone class).
class Phone {
  Phone._();

  /// 0771234567 / 771234567 / +94 77 123 4567 -> 94771234567, or null
  static String? normalize(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');

    if (digits.length == 10 && digits.startsWith('0')) {
      digits = '94${digits.substring(1)}';
    } else if (digits.length == 9 && digits.startsWith('7')) {
      digits = '94$digits';
    }

    return RegExp(r'^947\d{8}$').hasMatch(digits) ? digits : null;
  }

  /// 94771234567 -> 077 123 4567
  static String display(String normalized) {
    if (normalized.length != 11) return normalized;
    final local = '0${normalized.substring(2)}';
    return '${local.substring(0, 3)} ${local.substring(3, 6)} ${local.substring(6)}';
  }
}
