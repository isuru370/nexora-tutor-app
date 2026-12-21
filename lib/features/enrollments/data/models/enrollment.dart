import 'package:equatable/equatable.dart';

/// A student in one class category (Grade 11 Maths - Theory), with the
/// fee option they pay, or a free card.
class Enrollment extends Equatable {
  const Enrollment({
    required this.clientUuid,
    required this.studentClientUuid,
    required this.classId,
    required this.className,
    required this.categoryId,
    required this.categoryName,
    this.id,
    this.studentId,
    this.feeOptionId,
    this.feeOptionName,
    this.amount = 0,
    this.freeCard = false,
    this.isSynced = true,
    this.feeFrom,
  });

  final int? id;
  final String clientUuid;
  final int? studentId;
  final String studentClientUuid;
  final int classId;
  final String className;
  final int categoryId;
  final String categoryName;
  final int? feeOptionId;
  final String? feeOptionName;
  final double amount;
  final bool freeCard;

  /// false = on this phone, waiting for internet
  final bool isSynced;

  /// The day the fee was last changed (null = never)
  final DateTime? feeFrom;

  @override
  List<Object?> get props => [
        id, clientUuid, studentId, studentClientUuid, classId, className, categoryId, categoryName,
        feeOptionId, feeOptionName, amount, freeCard, isSynced, feeFrom,
      ];
}
