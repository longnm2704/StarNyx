part of 'app_database.dart';

// Data access helpers for habit records.
@DriftAccessor(tables: <Type>[Habits])
class HabitsDao extends DatabaseAccessor<AppDatabase> with _$HabitsDaoMixin {
  HabitsDao(super.db);

  // Home and picker flows follow explicit user-controlled order.
  Future<List<Habit>> getAllHabits() {
    return (select(habits)..orderBy([
          (table) => OrderingTerm.asc(table.displayOrder),
          (table) => OrderingTerm.desc(table.updatedAt),
          (table) => OrderingTerm.asc(table.id),
        ]))
        .get();
  }

  // Watchers keep the UI reactive when habits are created, edited, or removed.
  Stream<List<Habit>> watchAllHabits() {
    return (select(habits)..orderBy([
          (table) => OrderingTerm.asc(table.displayOrder),
          (table) => OrderingTerm.desc(table.updatedAt),
          (table) => OrderingTerm.asc(table.id),
        ]))
        .watch();
  }

  // Detail and edit flows look up a Habit by its stable string id.
  Future<Habit?> getHabitById(String id) {
    return (select(
      habits,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
  }

  // Upsert keeps import and edit flows simple when ids are already known.
  Future<void> upsertHabit(HabitsCompanion companion) {
    return into(habits).insertOnConflictUpdate(companion);
  }

  Future<void> updateDisplayOrder(List<String> orderedIds) {
    return batch((batch) {
      for (var index = 0; index < orderedIds.length; index += 1) {
        batch.update(
          habits,
          HabitsCompanion(displayOrder: Value(index)),
          where: (table) => table.id.equals(orderedIds[index]),
        );
      }
    });
  }

  // Deleting the habit lets SQLite cascade related rows for completions and journal entries.
  Future<int> deleteHabitById(String id) {
    return (delete(habits)..where((table) => table.id.equals(id))).go();
  }
}
