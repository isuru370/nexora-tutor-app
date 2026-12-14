import 'package:equatable/equatable.dart';

/// Where an admission item is used.
enum AdmissionType {
  /// The popup when a student is added
  newStudent('new_student', 'New student'),

  /// The Replace card page (fee for a new card)
  cardReplace('card_replace', 'Card replace');

  const AdmissionType(this.value, this.label);

  final String value;
  final String label;

  static AdmissionType parse(String? v) => v == 'card_replace' ? cardReplace : newStudent;
}

/// A tutor's admission item: "Admission fee 500", "Card fee 200".
class Admission extends Equatable {
  const Admission({
    required this.name,
    required this.amount,
    this.id,
    this.type = AdmissionType.newStudent,
    this.isActive = true,
    this.paid = false,
    this.receiptNo,
  });

  /// null for a new one (not saved yet)
  final int? id;
  final String name;
  final double amount;
  final AdmissionType type;
  final bool isActive;

  /// For one student: already paid, and on which receipt
  final bool paid;
  final String? receiptNo;

  Admission copyWith({String? name, double? amount, bool? isActive, AdmissionType? type}) => Admission(
        id: id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        type: type ?? this.type,
        isActive: isActive ?? this.isActive,
        paid: paid,
        receiptNo: receiptNo,
      );

  @override
  List<Object?> get props => [id, name, amount, type, isActive, paid, receiptNo];
}
