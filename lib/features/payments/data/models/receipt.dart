import 'package:equatable/equatable.dart';

/// One payment. RCE-00001 from the server; OFF-A7K2-0001 when made offline
/// (the server gives the RCE number when it is sent).
class Receipt extends Equatable {
  const Receipt({
    required this.clientUuid,
    required this.total,
    required this.paidAt,
    required this.studentName,
    required this.items,
    this.id,
    this.receiptNo,
    this.offlineReceiptNo,
    this.studentId,
    this.studentClientUuid,
    this.cardNumber,
    this.tutorName,
    this.cancelled = false,
    this.isSynced = true,
    this.paymentMethod = 'cash',
    this.referenceNo,
  });

  /// cash | card | bank_transfer | online | cheque
  final String paymentMethod;
  final String? referenceNo;

  final int? id;
  final String clientUuid;

  /// RCE-00001 (null until the server has it)
  final String? receiptNo;

  /// OFF-A7K2-0001 (made on this phone without internet)
  final String? offlineReceiptNo;

  final double total;
  final DateTime paidAt;
  final int? studentId;
  final String? studentClientUuid;
  final String studentName;
  final String? cardNumber;
  final String? tutorName;
  final List<ReceiptLine> items;
  final bool cancelled;

  /// false = on this phone, waiting for internet
  final bool isSynced;

  /// What to print / show as the number
  String get displayNo => switch ((receiptNo, offlineReceiptNo)) {
        (final String r, final String o) => '$r ($o)',
        (final String r, null) => r,
        (null, final String o) => o,
        _ => '—',
      };

  bool get hasDuplicate => items.any((i) => i.duplicate);

  @override
  List<Object?> get props => [
        id, clientUuid, receiptNo, offlineReceiptNo, total, paidAt, studentId, studentClientUuid,
        studentName, cardNumber, tutorName, items, cancelled, isSynced, paymentMethod, referenceNo,
      ];
}

class ReceiptLine extends Equatable {
  const ReceiptLine({required this.description, required this.amount, this.admissionId, this.duplicate = false});

  final String description;
  final double amount;
  final int? admissionId;

  /// The same student paid this on another receipt
  final bool duplicate;

  @override
  List<Object?> get props => [description, amount, admissionId, duplicate];
}
