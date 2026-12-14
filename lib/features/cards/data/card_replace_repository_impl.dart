import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../../payments/data/models/payment_models.dart';
import '../../students/data/models/student_model.dart';
import '../../students/domain/entities/student.dart';
import '../domain/card_replace.dart';

/// POST /api/v1/cards/replace, GET /api/v1/students/card/{number}
class CardReplaceRepositoryImpl implements CardReplaceRepository {
  const CardReplaceRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<Student> studentByCard(String card) => _guard(() async {
        final json = await _api.get('/students/card/${Uri.encodeComponent(card)}');
        return StudentModel.fromJson(json['data'] as Map<String, dynamic>);
      }, notFound: 'No student has this card. Check the number or scan it again.');

  @override
  Future<CardReplaceResult> replace(CardReplaceRequest r) => _guard(() async {
        final json = await _api.post('/cards/replace', {
          'client_uuid': r.clientUuid,
          'old_card': r.oldCard,
          'new_card': r.newCard,
          'reason': r.reason.value,
          if (r.note != null) 'note': r.note,
          'admission_ids': [for (final f in r.fees) f.id],
        });
        return CardReplaceResult(
          student: StudentModel.fromJson(json['student'] as Map<String, dynamic>),
          receipt: json['receipt'] is Map<String, dynamic> ? ReceiptModel.fromJson(json['receipt'] as Map<String, dynamic>) : null,
        );
      });

  static Future<T> _guard<T>(Future<T> Function() call, {String? notFound}) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504) {
        throw const Failure('Connect to the internet to replace a card.', type: FailureType.network);
      }
      if (e.statusCode == 404 && notFound != null) {
        throw Failure(notFound, type: FailureType.validation);
      }
      final type = switch (e.statusCode) {
        401 => FailureType.unauthorized,
        403 => FailureType.forbidden,
        422 => FailureType.validation,
        429 => FailureType.tooManyRequests,
        _ => FailureType.server,
      };
      throw Failure(e.message, type: type);
    }
  }
}
