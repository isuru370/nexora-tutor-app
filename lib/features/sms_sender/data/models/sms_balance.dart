import 'package:equatable/equatable.dart';

/// The tutor's SMS: how many are left, the price, top-ups and history
/// (GET /me/sms)
class SmsBalance extends Equatable {
  const SmsBalance({
    required this.balance,
    required this.rate,
    required this.min,
    required this.low,
    required this.canTopUp,
    required this.pending,
    required this.bank,
    required this.topups,
    required this.history,
  });

  /// SMS left
  final int balance;

  /// Rs. for one SMS
  final double rate;

  /// Smallest top-up, Rs.
  final double min;
  final bool low;
  final bool canTopUp;

  /// A receipt is still with Nexora
  final bool pending;
  final SmsBank bank;
  final List<SmsTopupItem> topups;
  final List<SmsHistoryItem> history;

  /// SMS a payment buys: Rs. 1000 at Rs. 0.70 -> 1428 (same as the server)
  int smsFor(double amount) => rate <= 0 ? 0 : ((amount / rate) + 0.000001).floor();

  factory SmsBalance.fromJson(Map<String, dynamic> j) => SmsBalance(
        balance: (j['balance'] as num? ?? 0).toInt(),
        rate: (j['rate'] as num? ?? 0).toDouble(),
        min: (j['min'] as num? ?? 0).toDouble(),
        low: j['low'] == true,
        canTopUp: j['can_top_up'] == true,
        pending: j['pending'] == true,
        bank: SmsBank.fromJson(Map<String, dynamic>.from(j['bank'] as Map? ?? const {})),
        topups: [
          for (final t in (j['topups'] as List? ?? const []))
            if (t is Map) SmsTopupItem.fromJson(Map<String, dynamic>.from(t)),
        ],
        history: [
          for (final h in (j['history'] as List? ?? const []))
            if (h is Map) SmsHistoryItem.fromJson(Map<String, dynamic>.from(h)),
        ],
      );

  @override
  List<Object?> get props => [balance, rate, min, low, canTopUp, pending, bank, topups, history];
}

class SmsBank extends Equatable {
  const SmsBank({this.bankName, this.branch, this.accountName, this.accountNumber});

  final String? bankName;
  final String? branch;
  final String? accountName;
  final String? accountNumber;

  factory SmsBank.fromJson(Map<String, dynamic> j) => SmsBank(
        bankName: j['bank_name'] as String?,
        branch: j['branch'] as String?,
        accountName: j['account_name'] as String?,
        accountNumber: j['account_number'] as String?,
      );

  @override
  List<Object?> get props => [bankName, branch, accountName, accountNumber];
}

/// A receipt sent for SMS (pending / approved / rejected)
class SmsTopupItem extends Equatable {
  const SmsTopupItem({required this.amount, required this.sms, required this.status, this.note, this.uploadedAt});

  final double amount;
  final int sms;
  final String status;
  final String? note;
  final DateTime? uploadedAt;

  factory SmsTopupItem.fromJson(Map<String, dynamic> j) => SmsTopupItem(
        amount: (j['amount'] as num? ?? 0).toDouble(),
        sms: (j['sms'] as num? ?? 0).toInt(),
        status: (j['status'] ?? 'pending').toString(),
        note: j['note'] as String?,
        uploadedAt: DateTime.tryParse((j['uploaded_at'] ?? '').toString())?.toLocal(),
      );

  @override
  List<Object?> get props => [amount, sms, status, note, uploadedAt];
}

/// One change of the balance: + top-up, - an SMS sent
class SmsHistoryItem extends Equatable {
  const SmsHistoryItem({required this.type, required this.sms, required this.balance, this.what, this.reference, this.at});

  /// topup | send | refund | adjust
  final String type;
  final int sms;
  final int balance;

  /// receipt | attendance | schedule
  final String? what;
  final String? reference;
  final DateTime? at;

  String get label => switch (type) {
        'topup' => 'Top-up',
        'refund' => 'Not sent (back)',
        'adjust' => 'Changed by Nexora',
        _ => switch (what) {
            'receipt' => 'Receipt SMS',
            'attendance' => 'Attendance SMS',
            'schedule' => 'Class day SMS',
            _ => 'SMS',
          },
      };

  factory SmsHistoryItem.fromJson(Map<String, dynamic> j) => SmsHistoryItem(
        type: (j['type'] ?? '').toString(),
        sms: (j['sms'] as num? ?? 0).toInt(),
        balance: (j['balance'] as num? ?? 0).toInt(),
        what: j['what'] as String?,
        reference: j['reference'] as String?,
        at: DateTime.tryParse((j['at'] ?? '').toString())?.toLocal(),
      );

  @override
  List<Object?> get props => [type, sms, balance, what, reference, at];
}
