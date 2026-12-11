import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';

// Keeps repository contracts importable and fakeable for later use-case tests.
void main() {
  test('domain repository contracts can be implemented by fakes', () async {
    final habitRepository = _FakeHabitRepository();
    final completionRepository = _FakeCompletionRepository();
    final journalRepository = _FakeJournalEntryRepository();
    final appSettingsRepository = _FakeAppSettingsRepository();

    expect(await habitRepository.getAllHabits(), isEmpty);
    expect(
      await completionRepository.getCompletionsForHabit('habit-1'),
      isEmpty,
    );
    expect(
      await journalRepository.getJournalEntriesForHabit('habit-1'),
      isEmpty,
    );
    expect(await appSettingsRepository.getAppSettings(), isNull);
  });
}

class _FakeHabitRepository implements HabitRepository {
  @override
  Future<void> deleteHabitById(String id) async {}

  @override
  Future<List<Habit>> getAllHabits() async => const <Habit>[];

  @override
  Future<Habit?> getHabitById(String id) async => null;

  @override
  Future<void> saveHabit(Habit habit) async {}

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Stream<List<Habit>> watchAllHabits() => const Stream<List<Habit>>.empty();
}

class _FakeCompletionRepository implements CompletionRepository {
  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {}

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {}

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async => null;

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) async =>
      const <Completion>[];

  @override
  Future<void> saveCompletion(Completion completion) async {}

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) =>
      const Stream<List<Completion>>.empty();
}

class _FakeJournalEntryRepository implements JournalEntryRepository {
  @override
  Future<void> deleteJournalEntriesForHabit(String habitId) async {}

  @override
  Future<void> deleteJournalEntryById(int id) async {}

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  }) async => const <JournalEntry>[];

  @override
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId) async =>
      const <JournalEntry>[];

  @override
  Future<void> saveJournalEntry(JournalEntry entry) async {}

  @override
  Future<void> updateJournalEntry(JournalEntry entry) async {}

  @override
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(String habitId) =>
      const Stream<List<JournalEntry>>.empty();
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  @override
  Future<AppSettings?> getAppSettings() async => null;

  @override
  Future<void> saveAppSettings(AppSettings settings) async {}

  @override
  Stream<AppSettings?> watchAppSettings() => const Stream<AppSettings?>.empty();
}
