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
    this.logoUrl,
    this.smsSenderName,
    this.smsSenderStatus = 'none',
    this.smsSenderNote,
    this.smsReceipt,
    this.cardStock = const CardStock(),
    this.settings = const TutorSettings(),
    this.deletionRequestedAt,
  });

  final int id;

  /// "Delete my account" was asked (Nexora deletes within 30 days)
  final DateTime? deletionRequestedAt;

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
  final int smsBalance;

  /// Needs the login token
  final String? logoUrl;

  /// SMS sender ID: none | payment (accepted, send the receipt)
  /// | requested (receipt with Nexora) | approved | rejected
  final String? smsSenderName;
  final String smsSenderStatus;

  /// Why Nexora did not accept the receipt / name
  final String? smsSenderNote;

  /// Last receipt sent
  final SenderReceipt? smsReceipt;

  /// Free ID cards left
  final CardStock cardStock;

  /// The tutor's Settings page (saved on the server)
  final TutorSettings settings;

  /// Settings: print each receipt on the Bluetooth printer
  bool get printReceipts => settings.printReceipts;

  /// Settings: receipt SMS to the parent (needs an approved sender ID)
  bool get smsReceipts => settings.smsReceipts;

  bool get hasSenderId => smsSenderStatus == 'approved' && (smsSenderName ?? '').isNotEmpty;


  @override
  List<Object?> get props => [
        id, name, subject, subjects, grades, address, town, status, statusNote,
        plan, smsBalance, logoUrl, smsSenderName, smsSenderStatus, smsSenderNote, smsReceipt, cardStock, settings,
        deletionRequestedAt,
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

/// The tutor's settings (server keys in [toJson]).
class TutorSettings extends Equatable {
  const TutorSettings({
    this.printReceipts = false,
    this.smsReceipts = false,
    this.smsAttendance = false,
    this.smsSchedule = false,
    this.smsClassFee = false,
    this.attendanceBeforeMinutes = 60,
    this.attendanceAfterMinutes = 0,
    this.attendanceNoTimeLimit = false,
    this.autoInactive = true,
  });

  /// A student with no attendance for 60 days becomes inactive (not deleted)
  final bool autoInactive;

  final bool printReceipts;

  /// SMS to parents (only with an approved sender ID)
  final bool smsReceipts;
  final bool smsAttendance;
  final bool smsSchedule;
  final bool smsClassFee;

  /// Attendance opens this long before the class and stays open this long after
  final int attendanceBeforeMinutes;
  final int attendanceAfterMinutes;

  /// Any class of today, any time
  final bool attendanceNoTimeLimit;

  factory TutorSettings.fromJson(Map<String, dynamic> j) => TutorSettings(
        printReceipts: j['print_receipts'] == true,
        smsReceipts: j['sms_receipts'] == true,
        smsAttendance: j['sms_attendance'] == true,
        smsSchedule: j['sms_schedule'] == true,
        smsClassFee: j['sms_class_fee'] == true,
        attendanceBeforeMinutes: (j['attendance_before_minutes'] as num?)?.toInt() ?? 60,
        attendanceAfterMinutes: (j['attendance_after_minutes'] as num?)?.toInt() ?? 0,
        attendanceNoTimeLimit: j['attendance_no_time_limit'] == true,
        autoInactive: j['auto_inactive'] != false,
      );

  Map<String, dynamic> toJson() => {
        'print_receipts': printReceipts,
        'sms_receipts': smsReceipts,
        'sms_attendance': smsAttendance,
        'sms_schedule': smsSchedule,
        'sms_class_fee': smsClassFee,
        'attendance_before_minutes': attendanceBeforeMinutes,
        'attendance_after_minutes': attendanceAfterMinutes,
        'attendance_no_time_limit': attendanceNoTimeLimit,
        'auto_inactive': autoInactive,
      };

  @override
  List<Object?> get props => [
        printReceipts, smsReceipts, smsAttendance, smsSchedule, smsClassFee,
        attendanceBeforeMinutes, attendanceAfterMinutes, attendanceNoTimeLimit, autoInactive,
      ];
}

/// Free printed ID cards the tutor can still give to new students.
class CardStock extends Equatable {
  const CardStock({
    this.issued = 0,
    this.given = 0,
    this.free = 0,
    this.replaced = 0,
    this.low = false,
    this.lowLimit = 15,
    this.contact = '0768971213',
  });

  /// Downloaded by Nexora for this tutor
  final int issued;

  /// With a student now
  final int given;

  /// In stock = issued - given - replaced
  final int free;

  /// Lost cards that were replaced
  final int replaced;

  /// Below [lowLimit]: tell the tutor to call Nexora on [contact]
  final bool low;
  final int lowLimit;
  final String contact;

  @override
  List<Object?> get props => [issued, given, free, replaced, low, lowLimit, contact];
}

/// The bank receipt for the sender ID fee.
class SenderReceipt extends Equatable {
  const SenderReceipt({required this.status, this.amount, this.uploadedAt, this.note});

  /// pending | approved | rejected
  final String status;
  final double? amount;
  final DateTime? uploadedAt;
  final String? note;

  @override
  List<Object?> get props => [status, amount, uploadedAt, note];
}

/// Prices set by Nexora, shown before asking for a sender ID.
class SmsPricing extends Equatable {
  const SmsPricing({this.senderIdFee, this.englishRate, this.sinhalaRate, this.bank = const BankDetails()});

  final double? senderIdFee;
  final double? englishRate;
  final double? sinhalaRate;

  /// Where the tutor pays the sender ID fee
  final BankDetails bank;

  /// Sinhala / Tamil: the English price when Nexora did not set one
  double? get sinhalaOrEnglish => sinhalaRate ?? englishRate;

  /// Letters, SMS parts and cost of one message to one parent
  ({int letters, int parts, bool unicode, double cost}) costOf(String text) {
    final letters = text.runes.length;
    final unicode = text.runes.any((r) => r > 127);
    final one = unicode ? 70 : 160;
    final many = unicode ? 67 : 153;
    final parts = letters == 0 ? 0 : (letters <= one ? 1 : (letters / many).ceil());
    final rate = (unicode ? sinhalaOrEnglish : englishRate) ?? 0;
    return (letters: letters, parts: parts, unicode: unicode, cost: parts * rate);
  }

  @override
  List<Object?> get props => [senderIdFee, englishRate, sinhalaRate, bank];
}

class BankDetails extends Equatable {
  const BankDetails({this.bankName, this.branch, this.accountName, this.accountNumber});

  final String? bankName;
  final String? branch;
  final String? accountName;
  final String? accountNumber;

  bool get isSet => (accountNumber ?? '').isNotEmpty;

  @override
  List<Object?> get props => [bankName, branch, accountName, accountNumber];
}
