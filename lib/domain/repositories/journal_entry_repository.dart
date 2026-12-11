import 'package:zodia/domain/entities/journal_entry.dart';

// Contract for reading and writing daily journal notes.
abstract interface class JournalEntryRepository {
  // Journal screens need the full list of notes for one Habit.
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId);

  // Watchers keep note history reactive after save and delete actions.
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(String habitId);

  // Fetching entries for a specific day.
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  });

  // Save abstracts both create behavior for one note.
  Future<void> saveJournalEntry(JournalEntry entry);

  // Edits keep the note's id and createdAt; content, date and metadata change.
  Future<void> updateJournalEntry(JournalEntry entry);

  // Targeted delete removes a note by its ID.
  Future<void> deleteJournalEntryById(int id);

  // Bulk delete helps imports and Habit deletion clean up related data.
  Future<void> deleteJournalEntriesForHabit(String habitId);
}
