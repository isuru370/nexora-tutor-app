import 'package:nexora_tutor/features/classes/data/models/tutor_class.dart';

/// JSON <-> TutorClass.
///
///  - fromJson / toJson: server response format (also the offline copy)
///  - toRequestJson: body for POST /classes
class TutorClassModel {
  TutorClassModel._();

  static TutorClass fromJson(Map<String, dynamic> json) => TutorClass(
        id: (json['id'] as num?)?.toInt(),
        clientUuid: (json['client_uuid'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        grade: json['grade'] as String?,
        subject: json['subject'] as String?,
        sessionsCount: (json['sessions_count'] as num?)?.toInt() ?? 0,
        nextSessionDate: DateTime.tryParse((json['next_session_date'] ?? '').toString()),
        isSynced: json['is_synced'] != false,
        tutorPercent: (json['tutor_percent'] as num?)?.toDouble() ?? 100,
        categories: [
          for (final c in (json['categories'] as List? ?? const []))
            if (c is Map<String, dynamic>) _category(c),
        ],
      );

  static ClassCategory _category(Map<String, dynamic> json) => ClassCategory(
        id: (json['id'] as num?)?.toInt(),
        name: (json['name'] ?? '').toString(),
        feeType: FeeType.parse(json['fee_type'] as String?),
        startMonth: parseMonth(json['start_month']),
        endMonth: parseMonth(json['end_month']),
        schedules: [
          for (final s in (json['schedules'] as List? ?? const []))
            if (s is Map<String, dynamic>) _schedule(s),
          // Older data: one day on the category itself
          if (json['schedules'] is! List && json['day_of_week'] != null) _schedule({...json, 'id': null}),
        ],
        feeOptions: [
          for (final o in (json['fee_options'] as List? ?? const []))
            if (o is Map<String, dynamic>)
              FeeOption(
                id: (o['id'] as num?)?.toInt(),
                name: (o['name'] ?? '').toString(),
                amount: (o['amount'] as num?)?.toDouble() ?? 0,
                isDefault: o['is_default'] == true,
              ),
        ],
      );

  static ClassSchedule _schedule(Map<String, dynamic> json) => ClassSchedule(
        id: (json['id'] as num?)?.toInt(),
        dayOfWeek: (json['day_of_week'] as num?)?.toInt() ?? 1,
        startTime: (json['start_time'] ?? '00:00').toString(),
        endTime: (json['end_time'] ?? '00:00').toString(),
        hall: json['hall'] as String?,
      );

  static Map<String, dynamic> toJson(TutorClass c) => {
        'id': c.id,
        'client_uuid': c.clientUuid,
        'name': c.name,
        'grade': c.grade,
        'subject': c.subject,
        'sessions_count': c.sessionsCount,
        'next_session_date': c.nextSessionDate?.toIso8601String().substring(0, 10),
        'is_synced': c.isSynced,
        'tutor_percent': c.tutorPercent,
        'categories': [for (final cat in c.categories) _categoryJson(cat, withIds: true)],
      };

  /// [withIds]: an edit (PUT): what already exists keeps its id, new parts have none
  static Map<String, dynamic> toRequestJson(TutorClass c, {bool withIds = false}) => {
        'client_uuid': c.clientUuid,
        'name': c.name.trim(),
        if (_filled(c.grade)) 'grade': c.grade!.trim(),
        if (_filled(c.subject)) 'subject': c.subject!.trim(),
        'tutor_percent': c.tutorPercent,
        'categories': [for (final cat in c.categories) _categoryJson(cat, withIds: withIds)],
      };

  static Map<String, dynamic> _categoryJson(ClassCategory c, {required bool withIds}) => {
        if (withIds) 'id': c.id,
        'name': c.name.trim(),
        'fee_type': c.feeType.name,
        'start_month': formatMonth(c.startMonth),
        'end_month': formatMonth(c.endMonth),
        'schedules': [
          for (final s in c.schedules)
            {
              if (withIds) 'id': s.id,
              'day_of_week': s.dayOfWeek,
              'start_time': s.startTime,
              'end_time': s.endTime,
              'hall': _filled(s.hall) ? s.hall!.trim() : null,
            },
        ],
        'fee_options': [
          for (final o in c.feeOptions)
            {
              if (withIds) 'id': o.id,
              'name': o.name.trim(),
              'amount': o.amount,
              'is_default': o.isDefault,
            },
        ],
      };

  /// "2027-01" -> 1 Jan 2027
  static DateTime parseMonth(Object? value) {
    final parts = (value ?? '').toString().split('-');
    final year = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
    return DateTime(year ?? DateTime.now().year, month ?? 1);
  }

  /// 1 Jan 2027 -> "2027-01"
  static String formatMonth(DateTime month) =>
      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

  static bool _filled(String? value) => value != null && value.trim().isNotEmpty;
}
