import 'package:equatable/equatable.dart';

// Domain object for one daily completion record.
class Completion extends Equatable {
  const Completion({
    required this.habitId,
    required this.date,
    required this.completed,
  });

  final String habitId;
  final DateTime date;
  final bool completed;

  // Copy helpers keep toggle and edit flows immutable.
  Completion copyWith({String? habitId, DateTime? date, bool? completed}) {
    return Completion(
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      completed: completed ?? this.completed,
    );
  }

  @override
  List<Object?> get props => <Object?>[habitId, date, completed];
}
