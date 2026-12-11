import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/data/repositories/data_repositories.dart';
import 'package:zodia/domain/entities/domain_entities.dart' as domain;

// Verifies Drift repositories map correctly between SQLite rows and domain objects.
void main() {
  late AppDatabase database;
  late DriftHabitRepository habitRepository;
  late DriftCompletionRepository completionRepository;
  late DriftJournalEntryRepository journalEntryRepository;
  late DriftAppSettingsRepository appSettingsRepository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    habitRepository = DriftHabitRepository(database);
    completionRepository = DriftCompletionRepository(database);
    journalEntryRepository = DriftJournalEntryRepository(database);
    appSettingsRepository = DriftAppSettingsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('saves and loads Habit domain entities', () async {
    final entity = domain.Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: 'Drink enough water',
      color: '#102030',
      startDate: DateTime(2026, 4, 1),
      reminderEnabled: true,
      reminderTime: '09:30',
      createdAt: DateTime(2026, 4, 1, 8),
      updatedAt: DateTime(2026, 4, 2, 9),
      displayOrder: 7,
      icon: 'flame',
    );

    await habitRepository.saveHabit(entity);

    final saved = await habitRepository.getHabitById('habit-1');

    expect(saved, equals(entity));
  });

  test('loads Habit rows by display order and persists reorders', () async {
    await habitRepository.saveHabit(
      _habit(
        id: 'middle',
        title: 'Middle',
        updatedAt: DateTime(2026, 4, 2, 9),
        displayOrder: 1,
      ),
    );
    await habitRepository.saveHabit(
      _habit(
        id: 'first',
        title: 'First',
        updatedAt: DateTime(2026, 4, 1, 9),
        displayOrder: 0,
      ),
    );
    await habitRepository.saveHabit(
      _habit(
        id: 'last',
        title: 'Last',
        updatedAt: DateTime(2026, 4, 3, 9),
        displayOrder: 2,
      ),
    );

    var loaded = await habitRepository.getAllHabits();
    expect(loaded.map((item) => item.id), <String>['first', 'middle', 'last']);

    await habitRepository.reorderHabits(<String>['last', 'first', 'middle']);

    loaded = await habitRepository.getAllHabits();
    expect(loaded.map((item) => item.id), <String>['last', 'first', 'middle']);
    expect(loaded.map((item) => item.displayOrder), <int>[0, 1, 2]);
  });

  test('saves and loads completion domain entities by date', () async {
    await habitRepository.saveHabit(
      domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );

    final entity = domain.Completion(
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      completed: true,
    );

    await completionRepository.saveCompletion(entity);

    final saved = await completionRepository.getCompletionByDate(
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
    );

    expect(saved, equals(entity));
  });

  test('saves and loads journal entry domain entities', () async {
    await habitRepository.saveHabit(
      domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );

    final entry = domain.JournalEntry(
      id: 0,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'Stayed consistent today.',
      createdAt: DateTime(2026, 4, 10, 10, 0),
    );

    await journalEntryRepository.saveJournalEntry(entry);

    final saved = await journalEntryRepository.getJournalEntriesForHabit(
      'habit-1',
    );

    expect(saved, hasLength(1));
    expect(saved.first.content, equals(entry.content));
    expect(saved.first.id, isNot(0));
  });

  test('updates a journal entry by id keeping createdAt', () async {
    await habitRepository.saveHabit(
      domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );
    await journalEntryRepository.saveJournalEntry(
      domain.JournalEntry(
        id: 0,
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10),
        content: 'Before',
        createdAt: DateTime(2026, 4, 10, 10, 0),
      ),
    );
    final saved = (await journalEntryRepository.getJournalEntriesForHabit(
      'habit-1',
    )).single;

    await journalEntryRepository.updateJournalEntry(
      saved.copyWith(content: 'After', date: DateTime(2026, 4, 11)),
    );

    final updated = (await journalEntryRepository.getJournalEntriesForHabit(
      'habit-1',
    )).single;
    expect(
      updated,
      saved.copyWith(content: 'After', date: DateTime(2026, 4, 11)),
    );
  });

  test('persists and clears journal metadata through Drift', () async {
    await habitRepository.saveHabit(
      domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );
    final entry = domain.JournalEntry(
      id: 9,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'Slept early',
      createdAt: DateTime(2026, 4, 10, 22, 45),
      mood: domain.JournalMood.calm,
      energy: 4,
      sleepMinutes: 465,
      tags: const <String>['NguSom', 'DigitalDetox'],
    );
    await journalEntryRepository.saveJournalEntry(entry);
    expect(
      await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
      <domain.JournalEntry>[entry],
    );

    final cleared = domain.JournalEntry(
      id: 9,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'Slept early',
      createdAt: DateTime(2026, 4, 10, 22, 45),
    );
    await journalEntryRepository.updateJournalEntry(cleared);
    expect(
      await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
      <domain.JournalEntry>[cleared],
    );
  });

  test(
    'deleting a Habit cascades related completions and journal entries',
    () async {
      await habitRepository.saveHabit(
        domain.Habit(
          id: 'habit-1',
          title: 'Hydrate',
          description: null,
          color: '#102030',
          startDate: DateTime(2026, 4, 1),
          reminderEnabled: false,
          reminderTime: null,
          createdAt: DateTime(2026, 4, 1, 8),
          updatedAt: DateTime(2026, 4, 2, 9),
        ),
      );
      await completionRepository.saveCompletion(
        domain.Completion(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
          completed: true,
        ),
      );
      await journalEntryRepository.saveJournalEntry(
        domain.JournalEntry(
          id: 0,
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
          content: 'Stayed consistent today.',
          createdAt: DateTime(2026, 4, 10, 10, 0),
        ),
      );

      await habitRepository.deleteHabitById('habit-1');

      expect(await habitRepository.getHabitById('habit-1'), isNull);
      expect(
        await completionRepository.getCompletionByDate(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
        ),
        isNull,
      );
      expect(
        await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
        isEmpty,
      );
    },
  );

  test('saves and loads app settings domain entities', () async {
    await habitRepository.saveHabit(
      domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );

    final settings = domain.AppSettings(
      lastSelectedHabitId: 'habit-1',
      updatedAt: DateTime(2026, 4, 10, 8, 30),
    );

    await appSettingsRepository.saveAppSettings(settings);

    final saved = await appSettingsRepository.getAppSettings();

    expect(saved, equals(settings));
  });
}

domain.Habit _habit({
  required String id,
  required String title,
  required DateTime updatedAt,
  required int displayOrder,
  String icon = 'star',
}) {
  return domain.Habit(
    id: id,
    title: title,
    description: null,
    color: '#102030',
    startDate: DateTime(2026, 4, 1),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: DateTime(2026, 4, 1, 8),
    updatedAt: updatedAt,
    displayOrder: displayOrder,
    icon: icon,
  );
}
