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
    this.printReceipts = false,
    this.smsReceipts = false,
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

  /// Settings: print each receipt on the Bluetooth printer
  final bool printReceipts;

  /// Settings: receipt SMS to the parent (needs an approved sender ID)
  final bool smsReceipts;

  bool get hasSenderId => smsSenderStatus == 'approved' && (smsSenderName ?? '').isNotEmpty;


  @override
  List<Object?> get props => [
        id, name, subject, subjects, grades, address, town, status, statusNote,
        plan, smsBalance, logoUrl, smsSenderName, smsSenderStatus, smsSenderNote, smsReceipt, cardStock, printReceipts, smsReceipts,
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
