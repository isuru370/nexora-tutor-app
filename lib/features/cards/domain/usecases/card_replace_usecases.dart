import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/card_number.dart';
import 'package:nexora_tutor/core/utils/uuid.dart';
import 'package:nexora_tutor/features/cards/data/models/card_replace.dart';
import 'package:nexora_tutor/features/cards/domain/repositories/card_replace_repository.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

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
