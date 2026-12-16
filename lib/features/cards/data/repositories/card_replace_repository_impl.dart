import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/cards/data/datasources/card_replace_remote_data_source.dart';
import 'package:nexora_tutor/features/payments/data/models/payment_models.dart';
import 'package:nexora_tutor/features/students/data/models/student_model.dart';
import 'package:nexora_tutor/features/students/data/models/student.dart';
import 'package:nexora_tutor/features/cards/data/models/card_replace.dart';
import 'package:nexora_tutor/features/cards/domain/repositories/card_replace_repository.dart';

/// POST /api/v1/cards/replace, GET /api/v1/students/card/{number}
class CardReplaceRepositoryImpl implements CardReplaceRepository {
  const CardReplaceRepositoryImpl(this._remote);

  final CardReplaceRemoteDataSource _remote;

  @override
  Future<Student> studentByCard(String card) => _guard(() async {
        return StudentModel.fromJson(await _remote.studentByCard(card));
      }, notFound: 'No student has this card. Check the number or scan it again.');

  @override
  Future<CardReplaceResult> replace(CardReplaceRequest r) => _guard(() async {
        final json = await _remote.replace(r.toJson());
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
