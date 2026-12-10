import '../../domain/entities/session.dart';

/// JSON <-> [Session] (server responses and the offline copy on the phone).
class SessionModel extends Session {
  const SessionModel({
    required super.needsOnboarding,
    required super.user,
    required super.tenant,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    final user = _map(json['user']);
    final tenant = _map(json['tenant']);

    return SessionModel(
      needsOnboarding: json['needs_onboarding'] == true,
      user: SessionUser(
        id: _int(user['id']),
        name: user['name'] as String?,
        mobile: (user['mobile'] ?? '').toString(),
        role: (user['role'] ?? 'owner').toString(),
      ),
      tenant: SessionTenant(
        id: _int(tenant['id']),
        name: tenant['name'] as String?,
        subject: tenant['subject'] as String?,
        plan: (tenant['plan'] ?? 'trial').toString(),
        trialEndsAt: DateTime.tryParse((tenant['trial_ends_at'] ?? '').toString()),
        smsBalance: _int(tenant['sms_balance']),
      ),
    );
  }

  factory SessionModel.fromEntity(Session session) => SessionModel(
        needsOnboarding: session.needsOnboarding,
        user: session.user,
        tenant: session.tenant,
      );

  Map<String, dynamic> toJson() => {
        'needs_onboarding': needsOnboarding,
        'user': {
          'id': user.id,
          'name': user.name,
          'mobile': user.mobile,
          'role': user.role,
        },
        'tenant': {
          'id': tenant.id,
          'name': tenant.name,
          'subject': tenant.subject,
          'plan': tenant.plan,
          'trial_ends_at': tenant.trialEndsAt?.toIso8601String().substring(0, 10),
          'sms_balance': tenant.smsBalance,
        },
      };

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : <String, dynamic>{};

  static int _int(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
}
