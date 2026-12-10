import 'package:equatable/equatable.dart';

/// A teacher's own category name: Theory, Revision, Group class ...
class CategoryType extends Equatable {
  const CategoryType({required this.name, this.id, this.isSynced = true});

  /// null until the server has it (added offline)
  final int? id;
  final String name;
  final bool isSynced;

  /// Shown before the list has been loaded even once (first start, offline)
  static const defaults = [
    CategoryType(name: 'Theory'),
    CategoryType(name: 'Revision'),
    CategoryType(name: 'Paper class'),
  ];

  @override
  List<Object?> get props => [id, name, isSynced];
}
