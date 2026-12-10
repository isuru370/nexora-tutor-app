import 'package:equatable/equatable.dart';

/// The logged-in teacher.
class Session extends Equatable {
  const Session({
    required this.needsOnboarding,
    required this.user,
    required this.tenant,
  });

  /// No name / business name yet -> show the onboarding screen
  final bool needsOnboarding;
  final SessionUser user;
  final SessionTenant tenant;

  @override
  List<Object?> get props => [needsOnboarding, user, tenant];
}

class SessionUser extends Equatable {
  const SessionUser({
    required this.id,
    required this.mobile,
    required this.role,
    this.name,
  });

  final int id;
  final String? name;

  /// 94XXXXXXXXX
  final String mobile;

  /// owner | assistant
  final String role;

  bool get isOwner => role == 'owner';

  @override
  List<Object?> get props => [id, name, mobile, role];
}

/// The teacher's business (one tenant).
class SessionTenant extends Equatable {
  const SessionTenant({
    required this.id,
    required this.plan,
    required this.smsBalance,
    this.name,
    this.subject,
    this.trialEndsAt,
  });

  final int id;
  final String? name;
  final String? subject;
  final String plan;
  final DateTime? trialEndsAt;
  final int smsBalance;

  bool get isTrial => plan == 'trial';

  @override
  List<Object?> get props => [id, name, subject, plan, trialEndsAt, smsBalance];
}
