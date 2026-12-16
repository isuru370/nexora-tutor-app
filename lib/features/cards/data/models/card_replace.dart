import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/payments/data/models/receipt.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

/// Why a card is replaced (kept in the DB as an enum)
enum ReplaceReason {
  lost('lost', 'Lost'),
  damaged('damaged', 'Damaged'),
  stolen('stolen', 'Stolen'),
  other('other', 'Other');

  const ReplaceReason(this.value, this.label);

  final String value;
  final String label;
}

class CardReplaceRequest {
  const CardReplaceRequest({
    required this.clientUuid,
    required this.oldCard,
    required this.newCard,
    required this.reason,
    this.note,
    this.fees = const [],
  });

  final String clientUuid;
  final String oldCard;
  final String newCard;
  final ReplaceReason reason;
  final String? note;

  /// Ticked card replace fees (empty = free)
  final List<Admission> fees;

  Map<String, dynamic> toJson() => {
        'client_uuid': clientUuid,
        'old_card': oldCard,
        'new_card': newCard,
        'reason': reason.value,
        if (note != null) 'note': note,
        'admission_ids': [for (final f in fees) f.id],
      };
}

class CardReplaceResult {
  const CardReplaceResult({required this.student, this.receipt});

  /// The student with the new card
  final Student student;

  /// null when the card was given free
  final Receipt? receipt;
}
