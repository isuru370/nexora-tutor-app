import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/cards/data/models/card_replace.dart';
import 'package:nexora_tutor/features/cards/domain/repositories/card_replace_repository.dart';
import 'package:nexora_tutor/features/cards/domain/usecases/card_replace_usecases.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';
import 'package:nexora_tutor/features/payments/data/models/admission.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';

class FakeRepo implements CardReplaceRepository {
  CardReplaceRequest? last;

  @override
  Future<Student> studentByCard(String card) async =>
      Student(id: 1, clientUuid: 'a', cardNumber: card, initialName: 'S. Perera', gender: Gender.male, guardianMobile: '94771234567');

  @override
  Future<CardReplaceResult> replace(CardReplaceRequest request) async {
    last = request;
    return CardReplaceResult(student: await studentByCard(request.newCard));
  }
}

void main() {
  late FakeRepo repo;
  late ReplaceCardWithReason replace;

  setUp(() {
    repo = FakeRepo();
    replace = ReplaceCardWithReason(repo);
  });

  test('old card, new card and a reason are needed', () {
    expect(() => replace(oldCard: '', newCard: 'ST002', reason: ReplaceReason.lost), throwsA(isA<Failure>()));
    expect(() => replace(oldCard: 'ST001', newCard: '', reason: ReplaceReason.lost), throwsA(isA<Failure>()));
    expect(() => replace(oldCard: 'ST001', newCard: 'st001', reason: ReplaceReason.lost), throwsA(isA<Failure>()));
    expect(() => replace(oldCard: 'ST001', newCard: 'ST002', reason: null), throwsA(isA<Failure>()));
  });

  test('scanned cards are read and the fee is sent', () async {
    const fee = Admission(id: 9, name: 'Card replace fee', amount: 150, type: AdmissionType.cardReplace);
    final result = await replace(
      oldCard: '{"name":"nexora_tutor","qr_code":"ST001"}',
      newCard: ' st002 ',
      reason: ReplaceReason.damaged,
      note: '  ',
      fees: const [fee],
    );

    expect(result.student.cardNumber, 'ST002');
    expect(repo.last!.oldCard, 'ST001');
    expect(repo.last!.reason.value, 'damaged');
    expect(repo.last!.note, isNull);
    expect(repo.last!.fees.single.id, 9);
  });

  test('admission type is kept', () {
    final a = AdmissionModel.fromJson({'id': 1, 'name': 'Card replace fee', 'amount': 150, 'type': 'card_replace'});
    expect(a.type, AdmissionType.cardReplace);
    expect(AdmissionModel.toRequestJson(a)['type'], 'card_replace');
    expect(AdmissionModel.fromJson({'id': 2, 'name': 'Admission fee', 'amount': 500}).type, AdmissionType.newStudent);
  });
}
