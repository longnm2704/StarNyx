import 'package:zodia/domain/entities/habit.dart';

// Contract for loading and persisting habits in the domain layer.
abstract interface class HabitRepository {
  // Create and edit flows need the latest list of habits on demand.
  Future<List<Habit>> getAllHabits();

  // Watchers keep the active habit picker and home screen reactive.
  Stream<List<Habit>> watchAllHabits();

  // Detail and edit flows look up one habit by its stable id.
  Future<Habit?> getHabitById(String id);

  // Save abstracts both create and update behavior behind one call.
  Future<void> saveHabit(Habit habit);

  // Reorder persists explicit display order for list and picker flows.
  Future<void> reorderHabits(List<String> orderedIds);

  // Delete removes the habit and lets lower layers handle related cleanup.
  Future<void> deleteHabitById(String id);
}
