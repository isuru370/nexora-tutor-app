import 'package:equatable/equatable.dart';

/// A tutor's admission item: "Admission fee 500", "Card fee 200".
class Admission extends Equatable {
  const Admission({
    required this.name,
    required this.amount,
    this.id,
    this.isActive = true,
    this.paid = false,
    this.receiptNo,
  });

  /// null for a new one (not saved yet)
  final int? id;
  final String name;
  final double amount;
  final bool isActive;

  /// For one student: already paid, and on which receipt
  final bool paid;
  final String? receiptNo;

  Admission copyWith({String? name, double? amount, bool? isActive}) => Admission(
        id: id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        isActive: isActive ?? this.isActive,
        paid: paid,
        receiptNo: receiptNo,
      );

  @override
  List<Object?> get props => [id, name, amount, isActive, paid, receiptNo];
}
