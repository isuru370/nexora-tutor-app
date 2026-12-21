import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';

class EnrollmentModel {
  EnrollmentModel._();

  static Enrollment fromJson(Map<String, dynamic> json, {bool isSynced = true}) => Enrollment(
        id: _int(json['id']),
        clientUuid: (json['client_uuid'] ?? '').toString(),
        studentId: _int(json['student_id']),
        studentClientUuid: (json['student_client_uuid'] ?? '').toString(),
        classId: _int(json['class_id']) ?? 0,
        className: (json['class_name'] ?? '').toString(),
        categoryId: _int(json['category_id']) ?? 0,
        categoryName: (json['category_name'] ?? '').toString(),
        feeOptionId: _int(json['fee_option_id']),
        feeOptionName: json['fee_option_name'] as String?,
        amount: (json['amount'] is num) ? (json['amount'] as num).toDouble() : double.tryParse('${json['amount']}') ?? 0,
        freeCard: json['free_card'] == true,
        isSynced: json['is_synced'] is bool ? json['is_synced'] as bool : isSynced,
        feeFrom: DateTime.tryParse('${json['fee_from'] ?? ''}'),
      );

  static Map<String, dynamic> toJson(Enrollment e) => {
        'id': e.id,
        'client_uuid': e.clientUuid,
        'student_id': e.studentId,
        'student_client_uuid': e.studentClientUuid,
        'class_id': e.classId,
        'class_name': e.className,
        'category_id': e.categoryId,
        'category_name': e.categoryName,
        'fee_option_id': e.feeOptionId,
        'fee_option_name': e.feeOptionName,
        'amount': e.amount,
        'free_card': e.freeCard,
        'is_synced': e.isSynced,
        'fee_from': e.feeFrom?.toIso8601String().substring(0, 10),
      };

  static Map<String, dynamic> toRequestJson(Enrollment e) => {
        'client_uuid': e.clientUuid,
        if (e.studentId != null) 'student_id': e.studentId else 'student_client_uuid': e.studentClientUuid,
        'class_category_id': e.categoryId,
        if (!e.freeCard) 'fee_option_id': e.feeOptionId,
        'free_card': e.freeCard,
      };

  static int? _int(Object? v) => v is int ? v : int.tryParse(v?.toString() ?? '');
}
