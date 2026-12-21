import 'package:equatable/equatable.dart';

/// One morning notification: "Classes today" on a class day.
class ClassReminder extends Equatable {
  const ClassReminder({required this.at, required this.title, required this.body});

  /// When to show it (Sri Lanka time, e.g. 2027-01-09 07:00)
  final DateTime at;
  final String title;
  final String body;

  /// One per day: 20270109
  int get id => at.year * 10000 + at.month * 100 + at.day;

  @override
  List<Object?> get props => [at, title, body];
}
