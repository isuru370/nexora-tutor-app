import '../../../core/error/failure.dart';
import '../../../core/utils/card_number.dart';
import '../../../core/utils/uuid.dart';
import '../../payments/domain/entities/admission.dart';
import '../../payments/domain/entities/receipt.dart';
import '../../students/domain/entities/student.dart';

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
}

class CardReplaceResult {
  const CardReplaceResult({required this.student, this.receipt});

  /// The student with the new card
  final Student student;

  /// null when the card was given free
  final Receipt? receipt;
}

abstract class CardReplaceRepository {
  /// Who has this card now (needs internet)
  Future<Student> studentByCard(String card);

  /// Needs internet: the server checks the cards
  Future<CardReplaceResult> replace(CardReplaceRequest request);
}

class FindStudentByCard {
  const FindStudentByCard(this._repository);

  final CardReplaceRepository _repository;

  Future<Student> call(String typedOrScanned) {
    final card = CardNumber.normalize(typedOrScanned);
    if (card == null) throw const Failure('Scan or type the card the student has now.', type: FailureType.validation);
    return _repository.studentByCard(card);
  }
}

/// Old card -> new card -> reason -> fee ticked (receipt) or free
class ReplaceCardWithReason {
  const ReplaceCardWithReason(this._repository);

  final CardReplaceRepository _repository;

  Future<CardReplaceResult> call({
    required String oldCard,
    required String newCard,
    required ReplaceReason? reason,
    String? note,
    List<Admission> fees = const [],
  }) {
    final oldNo = CardNumber.normalize(oldCard);
    final newNo = CardNumber.normalize(newCard);

    if (oldNo == null) throw const Failure('Scan or type the card the student has now.', type: FailureType.validation);
    if (newNo == null) throw const Failure('Scan or type the new card.', type: FailureType.validation);
    if (oldNo == newNo) throw const Failure('The new card must be a different card.', type: FailureType.validation);
    if (reason == null) throw const Failure('Choose why the card is replaced.', type: FailureType.validation);

    return _repository.replace(CardReplaceRequest(
      clientUuid: newUuid(),
      oldCard: oldNo,
      newCard: newNo,
      reason: reason,
      note: (note ?? '').trim().isEmpty ? null : note!.trim(),
      fees: fees,
    ));
  }
}
