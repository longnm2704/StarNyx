part of 'app_database.dart';

// Data access helpers for daily journal entries.
@DriftAccessor(tables: <Type>[JournalEntries])
class JournalEntriesDao extends DatabaseAccessor<AppDatabase>
    with _$JournalEntriesDaoMixin {
  JournalEntriesDao(super.db);

  // Journal history is easier to render with the newest entry first.
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId) {
    return (select(journalEntries)
          ..where((table) => table.habitId.equals(habitId))
          ..orderBy([(table) => OrderingTerm.desc(table.createdAt)]))
        .get();
  }

  // Watchers keep future journal screens reactive without extra reload logic.
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(String habitId) {
    return (select(journalEntries)
          ..where((table) => table.habitId.equals(habitId))
          ..orderBy([(table) => OrderingTerm.desc(table.createdAt)]))
        .watch();
  }

  // Fetching entries for a specific day.
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required String date,
  }) {
    return (select(journalEntries)
          ..where(
            (table) => table.habitId.equals(habitId) & table.date.equals(date),
          )
          ..orderBy([(table) => OrderingTerm.desc(table.createdAt)]))
        .get();
  }

  // Insert a new journal entry.
  Future<int> insertJournalEntry(JournalEntriesCompanion companion) {
    return into(journalEntries).insert(companion);
  }

  // Update an existing entry by its primary key ID.
  Future<int> updateJournalEntry(int id, JournalEntriesCompanion companion) {
    return (update(
      journalEntries,
    )..where((table) => table.id.equals(id))).write(companion);
  }

  // Delete a specific entry by its primary key ID.
  Future<int> deleteJournalEntryById(int id) {
    return (delete(journalEntries)..where((table) => table.id.equals(id))).go();
  }

  // Bulk cleanup is useful for imports and Habit deletion.
  Future<int> deleteJournalEntriesForHabit(String habitId) {
    return (delete(
      journalEntries,
    )..where((table) => table.habitId.equals(habitId))).go();
  }
}
