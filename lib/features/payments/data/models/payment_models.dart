import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';

/// JSON <-> admissions and receipts (server answers and the offline copies).
class AdmissionModel {
  AdmissionModel._();

  static Admission fromJson(Map<String, dynamic> json) => Admission(
        id: _int(json['id']),
        name: (json['name'] ?? '').toString(),
        amount: _double(json['amount']) ?? 0,
        type: AdmissionType.parse(json['type'] as String?),
        isActive: json['is_active'] != false,
        paid: json['paid'] == true,
        receiptNo: json['receipt_no'] as String?,
      );

  static Map<String, dynamic> toJson(Admission a) => {
        'id': a.id,
        'name': a.name,
        'amount': a.amount,
        'type': a.type.value,
        'is_active': a.isActive,
        'paid': a.paid,
        'receipt_no': a.receiptNo,
      };

  static Map<String, dynamic> toRequestJson(Admission a) =>
      {'name': a.name, 'amount': a.amount, 'type': a.type.value, 'is_active': a.isActive};
}

class ReceiptModel {
  ReceiptModel._();

  static Receipt fromJson(Map<String, dynamic> json, {bool isSynced = true}) {
    final student = json['student'] is Map<String, dynamic> ? json['student'] as Map<String, dynamic> : const <String, dynamic>{};
    final tutor = json['tutor'] is Map<String, dynamic> ? json['tutor'] as Map<String, dynamic> : const <String, dynamic>{};

    return Receipt(
      id: _int(json['id']),
      clientUuid: (json['client_uuid'] ?? '').toString(),
      receiptNo: json['receipt_no'] as String?,
      offlineReceiptNo: json['offline_receipt_no'] as String?,
      total: _double(json['total']) ?? 0,
      paidAt: DateTime.tryParse((json['paid_at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      studentId: _int(student['id']),
      studentClientUuid: student['client_uuid'] as String?,
      studentName: (student['name'] ?? '').toString(),
      cardNumber: student['card_number'] as String?,
      tutorName: tutor['name'] as String?,
      cancelled: json['cancelled'] == true,
      isSynced: json['is_synced'] is bool ? json['is_synced'] as bool : isSynced,
      paymentMethod: (json['payment_method'] ?? 'cash').toString(),
      referenceNo: json['reference_no'] as String?,
      items: [
        for (final i in (json['items'] is List ? json['items'] as List : const []))
          if (i is Map<String, dynamic>)
            ReceiptLine(
              description: (i['description'] ?? '').toString(),
              amount: _double(i['amount']) ?? 0,
              admissionId: _int(i['admission_id']),
              duplicate: i['duplicate'] == true,
            ),
      ],
    );
  }

  static Map<String, dynamic> toJson(Receipt r) => {
        'id': r.id,
        'client_uuid': r.clientUuid,
        'receipt_no': r.receiptNo,
        'offline_receipt_no': r.offlineReceiptNo,
        'total': r.total,
        'paid_at': r.paidAt.toUtc().toIso8601String(),
        'cancelled': r.cancelled,
        'is_synced': r.isSynced,
        'payment_method': r.paymentMethod,
        'reference_no': r.referenceNo,
        'student': {
          'id': r.studentId,
          'client_uuid': r.studentClientUuid,
          'name': r.studentName,
          'card_number': r.cardNumber,
        },
        'tutor': {'name': r.tutorName},
        'items': [
          for (final i in r.items)
            {'description': i.description, 'amount': i.amount, 'admission_id': i.admissionId, 'duplicate': i.duplicate},
        ],
      };

  /// What the server needs to save an (offline) receipt
  static Map<String, dynamic> toRequestJson(Receipt r) => {
        'client_uuid': r.clientUuid,
        if (r.studentId != null) 'student_id': r.studentId else 'student_client_uuid': r.studentClientUuid,
        'items': [
          for (final i in r.items) {'admission_id': i.admissionId, 'amount': i.amount},
        ],
        if (r.offlineReceiptNo != null) 'offline_receipt_no': r.offlineReceiptNo,
        'paid_at': r.paidAt.toUtc().toIso8601String(),
      };
}

int? _int(Object? v) => v is int ? v : int.tryParse(v?.toString() ?? '');

double? _double(Object? v) => v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
