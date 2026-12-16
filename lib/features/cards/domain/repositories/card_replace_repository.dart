import 'package:nexora_tutor/features/cards/data/models/card_replace.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

abstract class CardReplaceRepository {
  /// Who has this card now (needs internet)
  Future<Student> studentByCard(String card);

  /// Needs internet: the server checks the cards
  Future<CardReplaceResult> replace(CardReplaceRequest request);
}
