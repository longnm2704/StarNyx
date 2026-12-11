import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/core/utils/json_validation_utils.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';

// Covers the core orchestration behavior expected from phase-1 use cases.
void main() {
  late _InMemoryHabitRepository habitRepository;
  late _InMemoryCompletionRepository completionRepository;
  late _InMemoryJournalEntryRepository journalEntryRepository;
  late _InMemoryAppSettingsRepository appSettingsRepository;

  setUp(() {
    habitRepository = _InMemoryHabitRepository();
    completionRepository = _InMemoryCompletionRepository();
    journalEntryRepository = _InMemoryJournalEntryRepository();
    appSettingsRepository = _InMemoryAppSettingsRepository();
  });

  test('create use case generates and saves a Habit', () async {
    final useCase = CreateHabitUseCase(habitRepository, const Uuid());
    final now = DateTime(2026, 4, 10, 8, 30);

    final created = await useCase(
      title: 'Hydrate',
      description: 'Drink enough water',
      color: '#102030',
      startDate: DateTime(2026, 4, 10, 21, 5),
      reminderEnabled: true,
      reminderTime: '09:30',
      now: now,
    );

    expect(created.id, isNotEmpty);
    expect(created.startDate, DateTime(2026, 4, 10));
    expect(created.createdAt, now);
    expect(created.updatedAt, now);
    expect(await habitRepository.getHabitById(created.id), created);
  });

  test('create use case appends a new Habit after existing order', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'first',
        title: 'First',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
        displayOrder: 0,
      ),
    );
    await habitRepository.saveHabit(
      Habit(
        id: 'second',
        title: 'Second',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 2, 8),
        updatedAt: DateTime(2026, 4, 2, 8),
        displayOrder: 1,
      ),
    );
    final useCase = CreateHabitUseCase(habitRepository, const Uuid());

    final created = await useCase(
      title: 'Created',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: false,
      reminderTime: null,
      now: DateTime(2026, 4, 10, 8),
    );

    expect(created.displayOrder, 2);
    expect(
      (await habitRepository.getAllHabits()).map((item) => item.id),
      <String>['first', 'second', created.id],
    );
  });

  test('load habits applies persisted user order', () async {
    final older = Habit(
      id: 'old',
      title: 'Older',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 1),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 1, 8),
      updatedAt: DateTime(2026, 4, 1, 8),
    );
    final middle = older.copyWith(
      id: 'middle',
      title: 'Middle',
      updatedAt: DateTime(2026, 4, 2, 8),
    );
    final newest = older.copyWith(
      id: 'newest',
      title: 'Newest',
      updatedAt: DateTime(2026, 4, 3, 8),
    );
    await habitRepository.saveHabit(older);
    await habitRepository.saveHabit(middle);
    await habitRepository.saveHabit(newest);

    var loaded = await LoadHabitsUseCase(habitRepository)();
    expect(loaded.map((item) => item.id), <String>['newest', 'middle', 'old']);

    await SaveHabitOrderUseCase(habitRepository)(<String>[
      'middle',
      'old',
      'newest',
    ]);

    loaded = await LoadHabitsUseCase(habitRepository)();
    expect(loaded.map((item) => item.id), <String>['middle', 'old', 'newest']);

    final unranked = older.copyWith(
      id: 'unranked',
      title: 'Unranked',
      updatedAt: DateTime(2026, 4, 4, 8),
      displayOrder: 3,
    );
    await habitRepository.saveHabit(unranked);

    loaded = await LoadHabitsUseCase(habitRepository)();
    expect(loaded.map((item) => item.id), <String>[
      'middle',
      'old',
      'newest',
      'unranked',
    ]);
  });

  test('create use case rejects a future start date', () async {
    final useCase = CreateHabitUseCase(habitRepository, const Uuid());

    expect(
      () => useCase(
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 11),
        reminderEnabled: false,
        reminderTime: null,
        now: DateTime(2026, 4, 10, 8, 30),
      ),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.startDateInFuture,
        ),
      ),
    );
  });

  test('create use case rejects start dates older than 7 days', () async {
    final useCase = CreateHabitUseCase(habitRepository, const Uuid());

    expect(
      () => useCase(
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 5),
        reminderEnabled: false,
        reminderTime: null,
        now: DateTime(2026, 4, 13, 8, 30),
      ),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.startDateTooFarInPast,
        ),
      ),
    );
  });

  test(
    'create use case clears reminder time when reminder is disabled',
    () async {
      final useCase = CreateHabitUseCase(habitRepository, const Uuid());

      final created = await useCase(
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 10),
        reminderEnabled: false,
        reminderTime: '09:30',
        now: DateTime(2026, 4, 10, 8, 30),
      );

      expect(created.reminderEnabled, isFalse);
      expect(created.reminderTime, isNull);
    },
  );

  test(
    'save journal entry use case rejects content longer than 4000 chars',
    () {
      final useCase = SaveJournalEntryUseCase(journalEntryRepository);

      expect(
        useCase(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 13),
          content: 'a' * 4001,
        ),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('save journal entry carries metadata and normalizes tags', () async {
    final useCase = SaveJournalEntryUseCase(journalEntryRepository);

    final created = await useCase(
      habitId: 'habit-1',
      date: DateTime(2026, 4, 13),
      content: 'Calm day',
      mood: JournalMood.calm,
      energy: 3,
      sleepMinutes: 450,
      tags: const <String>[' #NguSom ', 'ngusom', '', 'Focus'],
    );
    expect(created.mood, JournalMood.calm);
    expect(created.energy, 3);
    expect(created.sleepMinutes, 450);
    expect(created.tags, <String>['NguSom', 'Focus']);

    final updated = await useCase.update(created, content: 'Calm day');
    expect(updated.mood, isNull);
    expect(updated.energy, isNull);
    expect(updated.sleepMinutes, isNull);
    expect(updated.tags, isEmpty);
  });

  test('save journal entry rejects out-of-range metadata', () {
    final useCase = SaveJournalEntryUseCase(journalEntryRepository);
    Future<JournalEntry> save({
      int? energy,
      int? sleepMinutes,
      List<String> tags = const <String>[],
    }) => useCase(
      habitId: 'habit-1',
      date: DateTime(2026, 4, 13),
      content: 'Note',
      energy: energy,
      sleepMinutes: sleepMinutes,
      tags: tags,
    );

    expect(save(energy: 0), throwsA(isA<FormatException>()));
    expect(save(energy: 6), throwsA(isA<FormatException>()));
    expect(save(sleepMinutes: -1), throwsA(isA<FormatException>()));
    expect(save(sleepMinutes: 24 * 60 + 1), throwsA(isA<FormatException>()));
    expect(
      save(tags: List<String>.generate(11, (i) => 'tag$i')),
      throwsA(isA<FormatException>()),
    );
    expect(save(tags: <String>['a' * 33]), throwsA(isA<FormatException>()));
  });

  test(
    'save journal entry update keeps id and createdAt, changes content and date',
    () async {
      final useCase = SaveJournalEntryUseCase(journalEntryRepository);
      final entry = JournalEntry(
        id: 5,
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10),
        content: 'Old',
        createdAt: DateTime(2026, 4, 10, 22, 45),
      );
      await journalEntryRepository.saveJournalEntry(entry);

      final updated = await useCase.update(
        entry,
        content: ' New ',
        date: DateTime(2026, 4, 11, 9, 30),
      );

      expect(
        updated,
        entry.copyWith(content: 'New', date: DateTime(2026, 4, 11)),
      );
      expect(
        await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
        <JournalEntry>[updated],
      );
      expect(
        () => useCase.update(entry, content: '   '),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('update use case rejects a future start date', () async {
    final useCase = UpdateHabitUseCase(habitRepository);
    final habit = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 11),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 1, 8),
      updatedAt: DateTime(2026, 4, 1, 8),
    );

    expect(
      () => useCase(habit, now: DateTime(2026, 4, 10, 8, 30)),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.startDateInFuture,
        ),
      ),
    );
  });

  test('update use case rejects start dates older than 7 days', () async {
    final useCase = UpdateHabitUseCase(habitRepository);
    final habit = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 5),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 1, 8),
      updatedAt: DateTime(2026, 4, 1, 8),
    );

    expect(
      () => useCase(habit, now: DateTime(2026, 4, 13, 8, 30)),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.startDateTooFarInPast,
        ),
      ),
    );
  });

  test(
    'update use case allows old start date when explicitly requested',
    () async {
      final useCase = UpdateHabitUseCase(habitRepository);
      final habit = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 5),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      );

      final updated = await useCase(
        habit,
        now: DateTime(2026, 4, 13, 8, 30),
        allowPastStartDate: true,
      );

      expect(updated.startDate, DateTime(2026, 4, 5));
      expect(updated.updatedAt, DateTime(2026, 4, 13, 8, 30));
    },
  );

  test(
    'update use case clears reminder time when reminder is disabled',
    () async {
      final useCase = UpdateHabitUseCase(habitRepository);
      final habit = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 10),
        reminderEnabled: false,
        reminderTime: '09:30',
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      );

      final updated = await useCase(habit, now: DateTime(2026, 4, 10, 8, 30));

      expect(updated.reminderEnabled, isFalse);
      expect(updated.reminderTime, isNull);
    },
  );

  test(
    'load active use case falls back to the first Habit and repairs settings',
    () async {
      final first = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      );
      final second = first.copyWith(id: 'habit-2', title: 'Read');

      await habitRepository.saveHabit(first);
      await habitRepository.saveHabit(second);
      await appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedHabitId: 'missing-id',
          updatedAt: DateTime(2026, 4, 5, 9),
        ),
      );

      final useCase = LoadActiveHabitUseCase(
        habitRepository,
        appSettingsRepository,
      );
      final active = await useCase(now: DateTime(2026, 4, 10, 8));

      expect(active, first);
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
        'habit-1',
      );
    },
  );

  test(
    'delete use case removes the selected Habit and clears invalid selection',
    () async {
      await habitRepository.saveHabit(
        Habit(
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
      await appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedHabitId: 'habit-1',
          updatedAt: DateTime(2026, 4, 10, 8),
        ),
      );

      final useCase = DeleteHabitUseCase(
        habitRepository,
        appSettingsRepository,
      );

      await useCase('habit-1', now: DateTime(2026, 4, 13, 8, 30));

      expect(await habitRepository.getHabitById('habit-1'), isNull);
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
        isNull,
      );
    },
  );

  test(
    'delete use case falls back to another Habit when selected item is removed',
    () async {
      final first = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 4, 9),
      );
      final second = first.copyWith(
        id: 'habit-2',
        title: 'Read',
        updatedAt: DateTime(2026, 4, 3, 9),
      );
      await habitRepository.saveHabit(first);
      await habitRepository.saveHabit(second);
      await appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedHabitId: 'habit-1',
          updatedAt: DateTime(2026, 4, 10, 8),
        ),
      );

      final useCase = DeleteHabitUseCase(
        habitRepository,
        appSettingsRepository,
      );

      await useCase('habit-1', now: DateTime(2026, 4, 13, 8, 30));

      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
        'habit-2',
      );
    },
  );

  test(
    'toggle completion use case creates then removes a completion',
    () async {
      await habitRepository.saveHabit(
        Habit(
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
      final useCase = ToggleCompletionUseCase(
        habitRepository,
        completionRepository,
      );

      final firstResult = await useCase(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10, 12),
        today: DateTime(2026, 4, 10),
      );
      final secondResult = await useCase(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10, 23, 30),
        today: DateTime(2026, 4, 10),
      );

      expect(firstResult, isTrue);
      expect(secondResult, isFalse);
      expect(
        await completionRepository.getCompletionByDate(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
        ),
        isNull,
      );
    },
  );

  test('toggle completion use case rejects dates before start date', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 5),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 5, 8),
        updatedAt: DateTime(2026, 4, 5, 8),
      ),
    );
    final useCase = ToggleCompletionUseCase(
      habitRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 4),
        today: DateTime(2026, 4, 10),
      ),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.dateBeforeStartDate,
        ),
      ),
    );
  });

  test('toggle completion use case rejects future dates', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );
    final useCase = ToggleCompletionUseCase(
      habitRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 11),
        today: DateTime(2026, 4, 10),
      ),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.dateInFuture,
        ),
      ),
    );
  });

  test('toggle completion use case rejects edits older than 7 days', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );
    final useCase = ToggleCompletionUseCase(
      habitRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 2),
        today: DateTime(2026, 4, 10),
      ),
      throwsA(
        isA<UseCaseValidationException>().having(
          (error) => error.code,
          'code',
          UseCaseValidationCode.completionEditWindowExpired,
        ),
      ),
    );
  });

  test('export use case builds the expected backup payload', () async {
    final habit = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: 'Drink enough water',
      color: '#102030',
      startDate: DateTime(2026, 4, 1),
      reminderEnabled: true,
      reminderTime: '09:30',
      createdAt: DateTime(2026, 4, 1, 8),
      updatedAt: DateTime(2026, 4, 2, 9),
    );
    await habitRepository.saveHabit(habit);
    await completionRepository.saveCompletion(
      Completion(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10),
        completed: true,
      ),
    );
    await journalEntryRepository.saveJournalEntry(
      JournalEntry(
        id: 1,
        habitId: 'habit-1',
        date: DateTime(2026, 4, 10),
        content: 'Stayed consistent today.',
        createdAt: DateTime(2026, 4, 10, 10, 0),
      ),
    );
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: 'habit-1',
        updatedAt: DateTime(2026, 4, 10, 8, 30),
      ),
    );

    final useCase = ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await useCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;

    expect(payload['schemaVersion'], 1);
    expect((payload['habits'] as List<dynamic>).length, 1);
    expect((payload['completions'] as List<dynamic>).length, 1);
    expect((payload['journalEntries'] as List<dynamic>).length, 1);
    expect(
      (payload['habits'] as List<dynamic>).first as Map<String, dynamic>,
      <String, dynamic>{
        'id': 'habit-1',
        'title': 'Hydrate',
        'description': 'Drink enough water',
        'color': '#102030',
        'startDate': '2026-04-01',
        'reminderEnabled': true,
        'reminderTime': '09:30',
        'createdAt': '2026-04-01T08:00:00.000',
        'updatedAt': '2026-04-02T09:00:00.000',
        'icon': 'star',
      },
    );
    expect(
      (payload['completions'] as List<dynamic>).first as Map<String, dynamic>,
      <String, dynamic>{
        'habitId': 'habit-1',
        'date': '2026-04-10',
        'completed': true,
      },
    );
    expect(
      (payload['journalEntries'] as List<dynamic>).first
          as Map<String, dynamic>,
      <String, dynamic>{
        'id': 1,
        'habitId': 'habit-1',
        'date': '2026-04-10',
        'content': 'Stayed consistent today.',
        'createdAt': '2026-04-10T10:00:00.000',
      },
    );
    expect(
      (payload['appSettings'] as Map<String, dynamic>)['lastSelectedHabitId'],
      'habit-1',
    );
  });

  test(
    'import use case validates and overwrites current repository data',
    () async {
      await habitRepository.saveHabit(
        Habit(
          id: 'old-id',
          title: 'Old',
          description: null,
          color: '#000000',
          startDate: DateTime(2026, 1, 1),
          reminderEnabled: false,
          reminderTime: null,
          createdAt: DateTime(2026, 1, 1, 8),
          updatedAt: DateTime(2026, 1, 1, 8),
        ),
      );

      final useCase = ImportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      await useCase(<String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-01T08:00:00.000',
            'updatedAt': '2026-04-02T09:00:00.000',
          },
        ],
        'completions': <Map<String, dynamic>>[
          <String, dynamic>{
            'habitId': 'habit-1',
            'date': '2026-04-10',
            'completed': true,
          },
        ],
        'journalEntries': <Map<String, dynamic>>[
          <String, dynamic>{
            'habitId': 'habit-1',
            'date': '2026-04-10',
            'content': 'Stayed consistent today.',
          },
        ],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': 'habit-1',
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      final allHabits = await habitRepository.getAllHabits();

      expect(allHabits.map((item) => item.id), <String>['habit-1']);
      expect(
        await completionRepository.getCompletionByDate(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
        ),
        isNotNull,
      );
      expect(
        (await journalEntryRepository.getJournalEntriesForHabit(
          'habit-1',
        )).isNotEmpty,
        isTrue,
      );
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
        'habit-1',
      );
    },
  );

  test(
    'import use case preserves journal createdAt across export and re-import',
    () async {
      await habitRepository.saveHabit(
        Habit(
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
        JournalEntry(
          id: 1,
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
          content: 'Morning note',
          createdAt: DateTime(2026, 4, 10, 8, 0),
        ),
      );
      await journalEntryRepository.saveJournalEntry(
        JournalEntry(
          id: 2,
          habitId: 'habit-1',
          date: DateTime(2026, 4, 10),
          content: 'Evening note',
          createdAt: DateTime(2026, 4, 10, 20, 0),
        ),
      );

      final exportUseCase = ExportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );
      final importUseCase = ImportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      final payload = await exportUseCase.buildPayload();

      await importUseCase(payload);

      final restoredEntries = await journalEntryRepository
          .getJournalEntriesForHabit('habit-1');

      expect(restoredEntries, hasLength(2));
      expect(restoredEntries[0].createdAt, DateTime(2026, 4, 10, 8, 0));
      expect(restoredEntries[1].createdAt, DateTime(2026, 4, 10, 20, 0));
    },
  );

  test('backup round-trips a zodiac symbol key', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-z',
        title: 'Night walk',
        description: null,
        color: '#B49CFF',
        icon: 'scorpio',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );

    final exported = await ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    )();
    expect(exported, contains('"scorpio"'));
    await ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    ).callFromJsonText(exported);

    final restored = await habitRepository.getHabitById('habit-z');
    expect(restored?.icon, 'scorpio');
  });

  test('backup round-trips an edited journal entry unchanged', () async {
    await habitRepository.saveHabit(
      Habit(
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
    final original = JournalEntry(
      id: 3,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'First draft',
      createdAt: DateTime(2026, 4, 10, 22, 45),
    );
    await journalEntryRepository.saveJournalEntry(original);
    final edited = await SaveJournalEntryUseCase(
      journalEntryRepository,
    ).update(original, content: 'Edited note', date: DateTime(2026, 4, 11));

    final exported = await ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    )();
    await ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    ).callFromJsonText(exported);

    expect(
      await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
      <JournalEntry>[edited],
    );
  });

  test('backup round-trips journal metadata and validates it', () async {
    await habitRepository.saveHabit(
      Habit(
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
    final withMetadata = JournalEntry(
      id: 4,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'Slept early',
      createdAt: DateTime(2026, 4, 10, 22, 45),
      mood: JournalMood.tired,
      energy: 2,
      sleepMinutes: 0,
      tags: const <String>['HoiPhuc'],
    );
    final plain = JournalEntry(
      id: 5,
      habitId: 'habit-1',
      date: DateTime(2026, 4, 11),
      content: 'Plain',
      createdAt: DateTime(2026, 4, 11, 21),
    );
    await journalEntryRepository.saveJournalEntry(withMetadata);
    await journalEntryRepository.saveJournalEntry(plain);
    final exportUseCase = ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final importUseCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    final exported = await exportUseCase();
    final json = jsonDecode(exported) as Map<String, dynamic>;
    expect(json['schemaVersion'], 1);
    await importUseCase.callFromJsonText(exported);
    expect(
      (await journalEntryRepository.getJournalEntriesForHabit(
        'habit-1',
      )).toSet(),
      <JournalEntry>{withMetadata, plain},
    );

    final entries = json['journalEntries'] as List<dynamic>;
    final first = entries.first as Map<String, dynamic>;
    // Unknown mood is tolerated (read back as null); bad energy is rejected.
    first['mood'] = 'ecstatic';
    expect(JsonValidationUtils.validateImportJson(json).isValid, isTrue);
    first['energy'] = 7;
    expect(JsonValidationUtils.validateImportJson(json).errors, <String>[
      'journalEntries[0].energy must be an integer from 1 to 5 or null.',
    ]);
    first['energy'] = null;
    first['tags'] = <dynamic>[1];
    expect(JsonValidationUtils.validateImportJson(json).isValid, isFalse);
  });

  test(
    'import use case executes writes inside provided transaction runner',
    () async {
      var transactionCallCount = 0;
      final useCase = ImportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
        transactionRunner: <T>(Future<T> Function() action) async {
          transactionCallCount += 1;
          return action();
        },
      );

      await useCase(<String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      expect(transactionCallCount, 1);
    },
  );

  test(
    'import use case replaces existing child data instead of merging',
    () async {
      await habitRepository.saveHabit(
        Habit(
          id: 'habit-1',
          title: 'Old',
          description: null,
          color: '#000000',
          startDate: DateTime(2026, 1, 1),
          reminderEnabled: false,
          reminderTime: null,
          createdAt: DateTime(2026, 1, 1, 8),
          updatedAt: DateTime(2026, 1, 1, 8),
        ),
      );
      await completionRepository.saveCompletion(
        Completion(
          habitId: 'habit-1',
          date: DateTime(2026, 4, 1),
          completed: true,
        ),
      );
      await journalEntryRepository.saveJournalEntry(
        JournalEntry(
          id: 1,
          habitId: 'habit-1',
          date: DateTime(2026, 4, 1),
          content: 'legacy entry',
          createdAt: DateTime(2026, 4, 1, 8),
        ),
      );

      final useCase = ImportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      await useCase(<String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-01T08:00:00.000',
            'updatedAt': '2026-04-02T09:00:00.000',
          },
        ],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': 'habit-1',
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      expect(
        await completionRepository.getCompletionsForHabit('habit-1'),
        isEmpty,
      );
      expect(
        await journalEntryRepository.getJournalEntriesForHabit('habit-1'),
        isEmpty,
      );
    },
  );

  test('import use case keeps current data when validation fails', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );

    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 2,
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
      throwsA(isA<ImportDataException>()),
    );

    expect(await habitRepository.getHabitById('habit-1'), isNotNull);
  });

  test('import use case rolls back data when write fails mid-import', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-old',
        title: 'Legacy Habit',
        description: 'old',
        color: '#111111',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );
    await completionRepository.saveCompletion(
      Completion(
        habitId: 'habit-old',
        date: DateTime(2026, 4, 2),
        completed: true,
      ),
    );
    await journalEntryRepository.saveJournalEntry(
      JournalEntry(
        id: 1,
        habitId: 'habit-old',
        date: DateTime(2026, 4, 2),
        content: 'legacy journal',
        createdAt: DateTime(2026, 4, 2, 8),
      ),
    );
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: 'habit-old',
        updatedAt: DateTime(2026, 4, 2, 8),
      ),
    );

    final failingCompletionRepository = _FailingCompletionRepository(
      completionRepository,
      failOnHabitId: 'habit-new',
    );
    final useCase = ImportDataUseCase(
      habitRepository,
      failingCompletionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-new',
            'title': 'Imported Habit',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-10',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-10T08:00:00.000',
            'updatedAt': '2026-04-10T08:00:00.000',
          },
        ],
        'completions': <Map<String, dynamic>>[
          <String, dynamic>{
            'habitId': 'habit-new',
            'date': '2026-04-10',
            'completed': true,
          },
        ],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': 'habit-new',
          'updatedAt': '2026-04-10T08:00:00.000',
        },
      }),
      throwsA(
        isA<ImportDataException>().having(
          (e) => e.errors.first,
          'firstError',
          contains('Previous data was restored'),
        ),
      ),
    );

    final habits = await habitRepository.getAllHabits();
    expect(habits.map((item) => item.id), <String>['habit-old']);
    expect(
      await completionRepository.getCompletionsForHabit('habit-old'),
      hasLength(1),
    );
    expect(
      await journalEntryRepository.getJournalEntriesForHabit('habit-old'),
      hasLength(1),
    );
    expect(
      (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
      'habit-old',
    );
  });

  test('import use case rejects unsupported schema version', () async {
    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 2,
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
      throwsA(
        isA<ImportDataException>().having(
          (e) => e.errors,
          'errors',
          contains('schemaVersion must be 1.'),
        ),
      ),
    );
  });

  test(
    'import use case parses JSON text and rejects malformed content',
    () async {
      final useCase = ImportDataUseCase(
        habitRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      expect(
        () => useCase.callFromJsonText('{not-json'),
        throwsA(
          isA<ImportDataException>().having(
            (e) => e.errors,
            'errors',
            contains('Import JSON is malformed.'),
          ),
        ),
      );
    },
  );

  test('import use case parses valid JSON text payload', () async {
    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase.callFromJsonText('''
{
  "schemaVersion": 1,
  "habits": [
    {
      "id": "habit-1",
      "title": "Hydrate",
      "description": null,
      "color": "#102030",
      "startDate": "2026-04-01",
      "reminderEnabled": false,
      "reminderTime": null,
      "createdAt": "2026-04-01T08:00:00.000",
      "updatedAt": "2026-04-02T09:00:00.000"
    }
  ],
  "completions": [],
  "journalEntries": [],
  "appSettings": {
    "lastSelectedHabitId": "habit-1",
    "updatedAt": "2026-04-10T08:30:00.000"
  }
}
''');

    expect(await habitRepository.getHabitById('habit-1'), isNotNull);
    expect(
      (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
      'habit-1',
    );
  });

  test('import use case rejects JSON text root when not object', () async {
    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase.callFromJsonText('[]'),
      throwsA(
        isA<ImportDataException>().having(
          (e) => e.errors,
          'errors',
          contains('Import JSON root must be an object.'),
        ),
      ),
    );
  });

  test(
    'import use case surfaces rollback failure when restore also fails',
    () async {
      await habitRepository.saveHabit(
        Habit(
          id: 'habit-old',
          title: 'Legacy Habit',
          description: null,
          color: '#111111',
          startDate: DateTime(2026, 4, 1),
          reminderEnabled: false,
          reminderTime: null,
          createdAt: DateTime(2026, 4, 1, 8),
          updatedAt: DateTime(2026, 4, 1, 8),
        ),
      );
      await completionRepository.saveCompletion(
        Completion(
          habitId: 'habit-old',
          date: DateTime(2026, 4, 2),
          completed: true,
        ),
      );

      final failingCompletionRepository = _AlwaysFailingCompletionRepository(
        completionRepository,
      );
      final useCase = ImportDataUseCase(
        habitRepository,
        failingCompletionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      expect(
        () => useCase(<String, dynamic>{
          'schemaVersion': 1,
          'habits': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'habit-new',
              'title': 'Imported Habit',
              'description': null,
              'color': '#102030',
              'startDate': '2026-04-10',
              'reminderEnabled': false,
              'reminderTime': null,
              'createdAt': '2026-04-10T08:00:00.000',
              'updatedAt': '2026-04-10T08:00:00.000',
            },
          ],
          'completions': <Map<String, dynamic>>[
            <String, dynamic>{
              'habitId': 'habit-new',
              'date': '2026-04-10',
              'completed': true,
            },
          ],
          'journalEntries': <Map<String, dynamic>>[],
          'appSettings': <String, dynamic>{
            'lastSelectedHabitId': 'habit-new',
            'updatedAt': '2026-04-10T08:00:00.000',
          },
        }),
        throwsA(
          isA<ImportDataException>().having(
            (e) => e.errors.join(' | '),
            'errors',
            contains('Rollback failed'),
          ),
        ),
      );
    },
  );

  test('export use case writes icon for each habit', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
        icon: 'flame',
      ),
    );

    final useCase = ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await useCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;

    final habits = payload['habits'] as List<dynamic>;
    expect(habits, hasLength(1));
    expect((habits.first as Map<String, dynamic>)['icon'], 'flame');
  });

  test('import old backup without icon defaults to star', () async {
    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase(<String, dynamic>{
      'schemaVersion': 1,
      'habits': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'habit-old',
          'title': 'Legacy Habit',
          'description': null,
          'color': '#111111',
          'startDate': '2026-04-01',
          'reminderEnabled': false,
          'reminderTime': null,
          'createdAt': '2026-04-01T08:00:00.000',
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      ],
      'completions': <Map<String, dynamic>>[],
      'journalEntries': <Map<String, dynamic>>[],
      'appSettings': <String, dynamic>{
        'lastSelectedHabitId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });

    final loaded = await habitRepository.getHabitById('habit-old');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'star');
  });

  test('import round-trips a new backup with icon', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
        icon: 'clover',
      ),
    );

    final exportUseCase = ExportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await exportUseCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;
    expect((payload['habits'] as List<dynamic>).first['icon'], 'clover');

    // Clear and re-import to simulate a round-trip.
    await habitRepository.deleteHabitById('habit-1');

    final importUseCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    await importUseCase(payload);

    final loaded = await habitRepository.getHabitById('habit-1');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'clover');
  });

  test('import keeps an unknown icon key without failing validation', () async {
    final useCase = ImportDataUseCase(
      habitRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase(<String, dynamic>{
      'schemaVersion': 1,
      'habits': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'habit-mystery',
          'title': 'Mystery',
          'description': null,
          'color': '#111111',
          'startDate': '2026-04-01',
          'reminderEnabled': false,
          'reminderTime': null,
          'createdAt': '2026-04-01T08:00:00.000',
          'updatedAt': '2026-04-01T08:00:00.000',
          'icon': 'not-a-real-key',
        },
      ],
      'completions': <Map<String, dynamic>>[],
      'journalEntries': <Map<String, dynamic>>[],
      'appSettings': <String, dynamic>{
        'lastSelectedHabitId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });

    final loaded = await habitRepository.getHabitById('habit-mystery');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'not-a-real-key');
  });

  test('import validation accepts optional icon field', () async {
    // icon present as a valid string
    final validResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-01T08:00:00.000',
            'updatedAt': '2026-04-01T08:00:00.000',
            'icon': 'flame',
          },
        ],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(validResult.isValid, isTrue);

    // icon missing entirely
    final missingResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-01T08:00:00.000',
            'updatedAt': '2026-04-01T08:00:00.000',
          },
        ],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(missingResult.isValid, isTrue);

    // icon as null
    final nullResult = JsonValidationUtils.validateImportJson(<String, dynamic>{
      'schemaVersion': 1,
      'habits': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'habit-1',
          'title': 'Hydrate',
          'description': null,
          'color': '#102030',
          'startDate': '2026-04-01',
          'reminderEnabled': false,
          'reminderTime': null,
          'createdAt': '2026-04-01T08:00:00.000',
          'updatedAt': '2026-04-01T08:00:00.000',
          'icon': null,
        },
      ],
      'completions': <Map<String, dynamic>>[],
      'journalEntries': <Map<String, dynamic>>[],
      'appSettings': <String, dynamic>{
        'lastSelectedHabitId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });
    expect(nullResult.isValid, isTrue);

    // icon as non-string is invalid
    final invalidResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': false,
            'reminderTime': null,
            'createdAt': '2026-04-01T08:00:00.000',
            'updatedAt': '2026-04-01T08:00:00.000',
            'icon': 123,
          },
        ],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(invalidResult.isValid, isFalse);
  });
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    final items = _items.values.toList(growable: false);
    items.sort((left, right) {
      final orderComparison = left.displayOrder.compareTo(right.displayOrder);
      if (orderComparison != 0) {
        return orderComparison;
      }
      final updatedComparison = right.updatedAt.compareTo(left.updatedAt);
      if (updatedComparison != 0) {
        return updatedComparison;
      }
      return left.id.compareTo(right.id);
    });
    return items;
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    for (var index = 0; index < orderedIds.length; index += 1) {
      final item = _items[orderedIds[index]];
      if (item != null) {
        _items[item.id] = item.copyWith(displayOrder: index);
      }
    }
  }

  @override
  Stream<List<Habit>> watchAllHabits() {
    throw UnimplementedError();
  }
}

class _InMemoryCompletionRepository implements CompletionRepository {
  final Map<String, Completion> _items = <String, Completion>{};

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    _items.remove(_key(habitId, date));
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {
    _items.removeWhere((key, value) => value.habitId == habitId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _items[_key(habitId, date)];
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) async {
    final items = _items.values
        .where((item) => item.habitId == habitId)
        .toList(growable: false);
    items.sort((left, right) => left.date.compareTo(right.date));
    return items;
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _items[_key(completion.habitId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) {
    throw UnimplementedError();
  }
}

class _FailingCompletionRepository implements CompletionRepository {
  _FailingCompletionRepository(this._delegate, {required this.failOnHabitId});

  final CompletionRepository _delegate;
  final String failOnHabitId;

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) {
    return _delegate.deleteCompletionByDate(habitId: habitId, date: date);
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) {
    return _delegate.deleteCompletionsForHabit(habitId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) {
    return _delegate.getCompletionByDate(habitId: habitId, date: date);
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) {
    return _delegate.getCompletionsForHabit(habitId);
  }

  @override
  Future<void> saveCompletion(Completion completion) {
    if (completion.habitId == failOnHabitId) {
      throw StateError('Simulated completion write failure.');
    }
    return _delegate.saveCompletion(completion);
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) {
    return _delegate.watchCompletionsForHabit(habitId);
  }
}

class _AlwaysFailingCompletionRepository implements CompletionRepository {
  _AlwaysFailingCompletionRepository(this._delegate);

  final CompletionRepository _delegate;

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) {
    return _delegate.deleteCompletionByDate(habitId: habitId, date: date);
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) {
    return _delegate.deleteCompletionsForHabit(habitId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) {
    return _delegate.getCompletionByDate(habitId: habitId, date: date);
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) {
    return _delegate.getCompletionsForHabit(habitId);
  }

  @override
  Future<void> saveCompletion(Completion completion) {
    throw StateError('Simulated completion write failure for rollback test.');
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) {
    return _delegate.watchCompletionsForHabit(habitId);
  }
}

class _InMemoryJournalEntryRepository implements JournalEntryRepository {
  final List<JournalEntry> _entries = <JournalEntry>[];

  @override
  Future<void> deleteJournalEntriesForHabit(String habitId) async {
    _entries.removeWhere((e) => e.habitId == habitId);
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    _entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _entries
        .where((e) => e.habitId == habitId && e.date == date)
        .toList();
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId) async {
    return _entries.where((e) => e.habitId == habitId).toList();
  }

  @override
  Future<void> saveJournalEntry(JournalEntry entry) async {
    _entries.add(entry);
  }

  @override
  Future<void> updateJournalEntry(JournalEntry entry) async {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) _entries[index] = entry;
  }

  @override
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(String habitId) {
    throw UnimplementedError();
  }
}

class _InMemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings? _settings;

  @override
  Future<AppSettings?> getAppSettings() async => _settings;

  @override
  Future<void> saveAppSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  Stream<AppSettings?> watchAppSettings() {
    throw UnimplementedError();
  }
}

String _key(String habitId, DateTime date) {
  return '$habitId:${date.toIso8601String()}';
}
