import 'package:equatable/equatable.dart';

/// Where the tutor is in sign-up (server: TutorStage).
enum TutorStage {
  /// Only the phone is known: ask the name
  register,

  /// First login after register: fill in the profile
  profile,

  /// Profile done, waiting for Nexora to approve
  pending,

  /// Nexora said no
  rejected,

  /// Stopped by Nexora
  suspended,

  /// Approved: the whole app
  ready;

  static TutorStage parse(String? value) =>
      TutorStage.values.firstWhere((s) => s.name == value, orElse: () => TutorStage.ready);
}

/// The logged-in tutor.
class Session extends Equatable {
  const Session({
    required this.stage,
    required this.user,
    required this.tenant,
    this.stageMessage,
    this.smsPricing = const SmsPricing(),
    this.notices = const [],
  });

  final TutorStage stage;
  final String? stageMessage;
  final SessionUser user;
  final SessionTenant tenant;
  final SmsPricing smsPricing;

  /// Warnings / messages from Nexora not closed yet
  final List<TutorNotice> notices;

  /// Name or profile still missing
  bool get needsOnboarding => stage == TutorStage.register || stage == TutorStage.profile;

  @override
  List<Object?> get props => [stage, stageMessage, user, tenant, smsPricing, notices];
}

class SessionUser extends Equatable {
  const SessionUser({
    required this.id,
    required this.mobile,
    required this.role,
    this.name,
    this.email,
    this.emailVerified = false,
    this.whatsapp,
    this.photoUrl,
  });

  final int id;

  /// Full name
  final String? name;

  /// 94XXXXXXXXX (login)
  final String mobile;

  /// owner | assistant
  final String role;

  final String? email;
  final bool emailVerified;

  /// 94XXXXXXXXX
  final String? whatsapp;

  /// Needs the login token
  final String? photoUrl;

  bool get isOwner => role == 'owner';

  bool get needsEmailCheck => (email ?? '').isNotEmpty && !emailVerified;

  @override
  List<Object?> get props => [id, name, mobile, role, email, emailVerified, whatsapp, photoUrl];
}

/// The tutor's business (one tenant).
class SessionTenant extends Equatable {
  const SessionTenant({
    required this.id,
    required this.plan,
    required this.smsBalance,
    this.name,
    this.subject,
    this.subjects = const [],
    this.grades = const [],
    this.address,
    this.town,
    this.status = 'approved',
    this.statusNote,
    this.trialEndsAt,
    this.logoUrl,
    this.smsSenderName,
    this.smsSenderStatus = 'none',
  });

  final int id;

  /// Class name students know
  final String? name;
  final String? subject;
  final List<String> subjects;
  final List<String> grades;
  final String? address;
  final String? town;

  /// pending | approved | rejected | suspended
  final String status;
  final String? statusNote;

  final String plan;
  final DateTime? trialEndsAt;
  final int smsBalance;

  /// Needs the login token
  final String? logoUrl;

  /// SMS sender name and its request: none | requested | approved | rejected
  final String? smsSenderName;
  final String smsSenderStatus;

  bool get isTrial => plan == 'trial';

  @override
  List<Object?> get props => [
        id, name, subject, subjects, grades, address, town, status, statusNote,
        plan, trialEndsAt, smsBalance, logoUrl, smsSenderName, smsSenderStatus,
      ];
}

/// A warning or message from the Nexora admin.
class TutorNotice extends Equatable {
  const TutorNotice({required this.id, required this.message, this.level = 'warning', this.createdAt});

  final int id;
  final String level;
  final String message;
  final DateTime? createdAt;

  bool get isWarning => level == 'warning';

  @override
  List<Object?> get props => [id, level, message, createdAt];
}

/// Prices set by Nexora, shown before asking for a sender name.
class SmsPricing extends Equatable {
  const SmsPricing({this.senderIdFee, this.englishRate, this.sinhalaRate});

  final double? senderIdFee;
  final double? englishRate;
  final double? sinhalaRate;

  @override
  List<Object?> get props => [senderIdFee, englishRate, sinhalaRate];
}
