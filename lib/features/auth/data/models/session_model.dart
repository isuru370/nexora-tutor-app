import '../../domain/entities/session.dart';

/// JSON <-> [Session] (server responses and the offline copy on the phone).
class SessionModel extends Session {
  const SessionModel({
    required super.stage,
    required super.user,
    required super.tenant,
    super.stageMessage,
    super.smsPricing,
    super.notices,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    final user = _map(json['user']);
    final tenant = _map(json['tenant']);
    final sender = _map(tenant['sms_sender']);
    final pricing = _map(json['sms_pricing']);

    // Older answers had only needs_onboarding
    final stage = json['stage'] != null
        ? TutorStage.parse(json['stage'] as String?)
        : (json['needs_onboarding'] == true ? TutorStage.profile : TutorStage.ready);

    return SessionModel(
      stage: stage,
      stageMessage: json['stage_message'] as String?,
      user: SessionUser(
        id: _int(user['id']),
        name: user['name'] as String?,
        mobile: (user['mobile'] ?? '').toString(),
        role: (user['role'] ?? 'owner').toString(),
        email: user['email'] as String?,
        emailVerified: user['email_verified'] == true,
        whatsapp: user['whatsapp'] as String?,
        photoUrl: user['photo_url'] as String?,
      ),
      tenant: SessionTenant(
        id: _int(tenant['id']),
        name: tenant['name'] as String?,
        subject: tenant['subject'] as String?,
        subjects: _strings(tenant['subjects']),
        grades: _strings(tenant['grades']),
        address: tenant['address'] as String?,
        town: tenant['town'] as String?,
        status: (tenant['status'] ?? 'approved').toString(),
        statusNote: tenant['status_note'] as String?,
        plan: (tenant['plan'] ?? 'trial').toString(),
        trialEndsAt: DateTime.tryParse((tenant['trial_ends_at'] ?? '').toString()),
        smsBalance: _int(tenant['sms_balance']),
        logoUrl: tenant['logo_url'] as String?,
        smsSenderName: sender['name'] as String?,
        smsSenderStatus: (sender['status'] ?? 'none').toString(),
      ),
      smsPricing: SmsPricing(
        senderIdFee: _double(pricing['sender_id_fee']),
        englishRate: _double(pricing['sms_rate_english']),
        sinhalaRate: _double(pricing['sms_rate_sinhala']),
      ),
      notices: [
        for (final n in (json['notices'] is List ? json['notices'] as List : const []))
          if (n is Map<String, dynamic>)
            TutorNotice(
              id: _int(n['id']),
              level: (n['level'] ?? 'warning').toString(),
              message: (n['message'] ?? '').toString(),
              createdAt: DateTime.tryParse((n['created_at'] ?? '').toString()),
            ),
      ],
    );
  }

  factory SessionModel.fromEntity(Session session) => SessionModel(
        stage: session.stage,
        stageMessage: session.stageMessage,
        user: session.user,
        tenant: session.tenant,
        smsPricing: session.smsPricing,
        notices: session.notices,
      );

  Map<String, dynamic> toJson() => {
        'stage': stage.name,
        'stage_message': stageMessage,
        'user': {
          'id': user.id,
          'name': user.name,
          'mobile': user.mobile,
          'role': user.role,
          'email': user.email,
          'email_verified': user.emailVerified,
          'whatsapp': user.whatsapp,
          'photo_url': user.photoUrl,
        },
        'tenant': {
          'id': tenant.id,
          'name': tenant.name,
          'subject': tenant.subject,
          'subjects': tenant.subjects,
          'grades': tenant.grades,
          'address': tenant.address,
          'town': tenant.town,
          'status': tenant.status,
          'status_note': tenant.statusNote,
          'plan': tenant.plan,
          'trial_ends_at': tenant.trialEndsAt?.toIso8601String().substring(0, 10),
          'sms_balance': tenant.smsBalance,
          'logo_url': tenant.logoUrl,
          'sms_sender': {'name': tenant.smsSenderName, 'status': tenant.smsSenderStatus},
        },
        'sms_pricing': {
          'sender_id_fee': smsPricing.senderIdFee,
          'sms_rate_english': smsPricing.englishRate,
          'sms_rate_sinhala': smsPricing.sinhalaRate,
        },
        'notices': [
          for (final n in notices)
            {'id': n.id, 'level': n.level, 'message': n.message, 'created_at': n.createdAt?.toIso8601String()},
        ],
      };

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};

  static int _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;

  static double? _double(Object? value) =>
      value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

  static List<String> _strings(Object? value) =>
      value is List ? value.map((e) => e.toString()).toList() : const [];
}
