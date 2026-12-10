import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starnyx/core/utils/json_validation_utils.dart';
import 'package:starnyx/domain/entities/domain_entities.dart';
import 'package:starnyx/domain/usecases/domain_usecases.dart';
import 'package:starnyx/domain/repositories/domain_repositories.dart';

// Covers the core orchestration behavior expected from phase-1 use cases.
void main() {
  late _InMemoryStarNyxRepository starNyxRepository;
  late _InMemoryCompletionRepository completionRepository;
  late _InMemoryJournalEntryRepository journalEntryRepository;
  late _InMemoryAppSettingsRepository appSettingsRepository;

  setUp(() {
    starNyxRepository = _InMemoryStarNyxRepository();
    completionRepository = _InMemoryCompletionRepository();
    journalEntryRepository = _InMemoryJournalEntryRepository();
    appSettingsRepository = _InMemoryAppSettingsRepository();
  });

  test('create use case generates and saves a StarNyx', () async {
    final useCase = CreateStarNyxUseCase(starNyxRepository, const Uuid());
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
    expect(await starNyxRepository.getStarnyxById(created.id), created);
  });

  test('create use case appends a new StarNyx after existing order', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
    final useCase = CreateStarNyxUseCase(starNyxRepository, const Uuid());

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
      (await starNyxRepository.getAllStarnyxs()).map((item) => item.id),
      <String>['first', 'second', created.id],
    );
  });

  test('load starnyxs applies persisted user order', () async {
    final older = StarNyx(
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
    await starNyxRepository.saveStarnyx(older);
    await starNyxRepository.saveStarnyx(middle);
    await starNyxRepository.saveStarnyx(newest);

    var loaded = await LoadStarnyxsUseCase(starNyxRepository)();
    expect(loaded.map((item) => item.id), <String>['newest', 'middle', 'old']);

    await SaveStarNyxOrderUseCase(starNyxRepository)(<String>[
      'middle',
      'old',
      'newest',
    ]);

    loaded = await LoadStarnyxsUseCase(starNyxRepository)();
    expect(loaded.map((item) => item.id), <String>['middle', 'old', 'newest']);

    final unranked = older.copyWith(
      id: 'unranked',
      title: 'Unranked',
      updatedAt: DateTime(2026, 4, 4, 8),
      displayOrder: 3,
    );
    await starNyxRepository.saveStarnyx(unranked);

    loaded = await LoadStarnyxsUseCase(starNyxRepository)();
    expect(loaded.map((item) => item.id), <String>[
      'middle',
      'old',
      'newest',
      'unranked',
    ]);
  });

  test('create use case rejects a future start date', () async {
    final useCase = CreateStarNyxUseCase(starNyxRepository, const Uuid());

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
    final useCase = CreateStarNyxUseCase(starNyxRepository, const Uuid());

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
      final useCase = CreateStarNyxUseCase(starNyxRepository, const Uuid());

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
          starnyxId: 'habit-1',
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
      starnyxId: 'habit-1',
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
      starnyxId: 'habit-1',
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
        starnyxId: 'habit-1',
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
        await journalEntryRepository.getJournalEntriesForStarnyx('habit-1'),
        <JournalEntry>[updated],
      );
      expect(
        () => useCase.update(entry, content: '   '),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('update use case rejects a future start date', () async {
    final useCase = UpdateStarNyxUseCase(starNyxRepository);
    final starnyx = StarNyx(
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
      () => useCase(starnyx, now: DateTime(2026, 4, 10, 8, 30)),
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
    final useCase = UpdateStarNyxUseCase(starNyxRepository);
    final starnyx = StarNyx(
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
      () => useCase(starnyx, now: DateTime(2026, 4, 13, 8, 30)),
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
      final useCase = UpdateStarNyxUseCase(starNyxRepository);
      final starnyx = StarNyx(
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
        starnyx,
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
      final useCase = UpdateStarNyxUseCase(starNyxRepository);
      final starnyx = StarNyx(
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

      final updated = await useCase(starnyx, now: DateTime(2026, 4, 10, 8, 30));

      expect(updated.reminderEnabled, isFalse);
      expect(updated.reminderTime, isNull);
    },
  );

  test(
    'load active use case falls back to the first StarNyx and repairs settings',
    () async {
      final first = StarNyx(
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

      await starNyxRepository.saveStarnyx(first);
      await starNyxRepository.saveStarnyx(second);
      await appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedStarnyxId: 'missing-id',
          updatedAt: DateTime(2026, 4, 5, 9),
        ),
      );

      final useCase = LoadActiveStarNyxUseCase(
        starNyxRepository,
        appSettingsRepository,
      );
      final active = await useCase(now: DateTime(2026, 4, 10, 8));

      expect(active, first);
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
        'habit-1',
      );
    },
  );

  test(
    'delete use case removes the selected StarNyx and clears invalid selection',
    () async {
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
          lastSelectedStarnyxId: 'habit-1',
          updatedAt: DateTime(2026, 4, 10, 8),
        ),
      );

      final useCase = DeleteStarNyxUseCase(
        starNyxRepository,
        appSettingsRepository,
      );

      await useCase('habit-1', now: DateTime(2026, 4, 13, 8, 30));

      expect(await starNyxRepository.getStarnyxById('habit-1'), isNull);
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
        isNull,
      );
    },
  );

  test(
    'delete use case falls back to another StarNyx when selected item is removed',
    () async {
      final first = StarNyx(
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
      await starNyxRepository.saveStarnyx(first);
      await starNyxRepository.saveStarnyx(second);
      await appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedStarnyxId: 'habit-1',
          updatedAt: DateTime(2026, 4, 10, 8),
        ),
      );

      final useCase = DeleteStarNyxUseCase(
        starNyxRepository,
        appSettingsRepository,
      );

      await useCase('habit-1', now: DateTime(2026, 4, 13, 8, 30));

      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
        'habit-2',
      );
    },
  );

  test(
    'toggle completion use case creates then removes a completion',
    () async {
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
        starNyxRepository,
        completionRepository,
      );

      final firstResult = await useCase(
        starnyxId: 'habit-1',
        date: DateTime(2026, 4, 10, 12),
        today: DateTime(2026, 4, 10),
      );
      final secondResult = await useCase(
        starnyxId: 'habit-1',
        date: DateTime(2026, 4, 10, 23, 30),
        today: DateTime(2026, 4, 10),
      );

      expect(firstResult, isTrue);
      expect(secondResult, isFalse);
      expect(
        await completionRepository.getCompletionByDate(
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 10),
        ),
        isNull,
      );
    },
  );

  test('toggle completion use case rejects dates before start date', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        starnyxId: 'habit-1',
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
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        starnyxId: 'habit-1',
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
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
    );

    expect(
      () => useCase(
        starnyxId: 'habit-1',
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
    final starnyx = StarNyx(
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
    await starNyxRepository.saveStarnyx(starnyx);
    await completionRepository.saveCompletion(
      Completion(
        starnyxId: 'habit-1',
        date: DateTime(2026, 4, 10),
        completed: true,
      ),
    );
    await journalEntryRepository.saveJournalEntry(
      JournalEntry(
        id: 1,
        starnyxId: 'habit-1',
        date: DateTime(2026, 4, 10),
        content: 'Stayed consistent today.',
        createdAt: DateTime(2026, 4, 10, 10, 0),
      ),
    );
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedStarnyxId: 'habit-1',
        updatedAt: DateTime(2026, 4, 10, 8, 30),
      ),
    );

    final useCase = ExportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await useCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;

    expect(payload['schemaVersion'], 1);
    expect((payload['starnyxs'] as List<dynamic>).length, 1);
    expect((payload['completions'] as List<dynamic>).length, 1);
    expect((payload['journalEntries'] as List<dynamic>).length, 1);
    expect(
      (payload['starnyxs'] as List<dynamic>).first as Map<String, dynamic>,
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
        'starnyxId': 'habit-1',
        'date': '2026-04-10',
        'completed': true,
      },
    );
    expect(
      (payload['journalEntries'] as List<dynamic>).first
          as Map<String, dynamic>,
      <String, dynamic>{
        'id': 1,
        'starnyxId': 'habit-1',
        'date': '2026-04-10',
        'content': 'Stayed consistent today.',
        'createdAt': '2026-04-10T10:00:00.000',
      },
    );
    expect(
      (payload['appSettings'] as Map<String, dynamic>)['lastSelectedStarnyxId'],
      'habit-1',
    );
  });

  test(
    'import use case validates and overwrites current repository data',
    () async {
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
        starNyxRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      await useCase(<String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
            'starnyxId': 'habit-1',
            'date': '2026-04-10',
            'completed': true,
          },
        ],
        'journalEntries': <Map<String, dynamic>>[
          <String, dynamic>{
            'starnyxId': 'habit-1',
            'date': '2026-04-10',
            'content': 'Stayed consistent today.',
          },
        ],
        'appSettings': <String, dynamic>{
          'lastSelectedStarnyxId': 'habit-1',
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      final allStarnyxs = await starNyxRepository.getAllStarnyxs();

      expect(allStarnyxs.map((item) => item.id), <String>['habit-1']);
      expect(
        await completionRepository.getCompletionByDate(
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 10),
        ),
        isNotNull,
      );
      expect(
        (await journalEntryRepository.getJournalEntriesForStarnyx(
          'habit-1',
        )).isNotEmpty,
        isTrue,
      );
      expect(
        (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
        'habit-1',
      );
    },
  );

  test(
    'import use case preserves journal createdAt across export and re-import',
    () async {
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 10),
          content: 'Morning note',
          createdAt: DateTime(2026, 4, 10, 8, 0),
        ),
      );
      await journalEntryRepository.saveJournalEntry(
        JournalEntry(
          id: 2,
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 10),
          content: 'Evening note',
          createdAt: DateTime(2026, 4, 10, 20, 0),
        ),
      );

      final exportUseCase = ExportDataUseCase(
        starNyxRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );
      final importUseCase = ImportDataUseCase(
        starNyxRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      final payload = await exportUseCase.buildPayload();

      await importUseCase(payload);

      final restoredEntries = await journalEntryRepository
          .getJournalEntriesForStarnyx('habit-1');

      expect(restoredEntries, hasLength(2));
      expect(restoredEntries[0].createdAt, DateTime(2026, 4, 10, 8, 0));
      expect(restoredEntries[1].createdAt, DateTime(2026, 4, 10, 20, 0));
    },
  );

  test('backup round-trips a zodiac symbol key', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    )();
    expect(exported, contains('"scorpio"'));
    await ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    ).callFromJsonText(exported);

    final restored = await starNyxRepository.getStarnyxById('habit-z');
    expect(restored?.icon, 'scorpio');
  });

  test('backup round-trips an edited journal entry unchanged', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starnyxId: 'habit-1',
      date: DateTime(2026, 4, 10),
      content: 'First draft',
      createdAt: DateTime(2026, 4, 10, 22, 45),
    );
    await journalEntryRepository.saveJournalEntry(original);
    final edited = await SaveJournalEntryUseCase(
      journalEntryRepository,
    ).update(original, content: 'Edited note', date: DateTime(2026, 4, 11));

    final exported = await ExportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    )();
    await ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    ).callFromJsonText(exported);

    expect(
      await journalEntryRepository.getJournalEntriesForStarnyx('habit-1'),
      <JournalEntry>[edited],
    );
  });

  test('backup round-trips journal metadata and validates it', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starnyxId: 'habit-1',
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
      starnyxId: 'habit-1',
      date: DateTime(2026, 4, 11),
      content: 'Plain',
      createdAt: DateTime(2026, 4, 11, 21),
    );
    await journalEntryRepository.saveJournalEntry(withMetadata);
    await journalEntryRepository.saveJournalEntry(plain);
    final exportUseCase = ExportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final importUseCase = ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    final exported = await exportUseCase();
    final json = jsonDecode(exported) as Map<String, dynamic>;
    expect(json['schemaVersion'], 1);
    await importUseCase.callFromJsonText(exported);
    expect(
      (await journalEntryRepository.getJournalEntriesForStarnyx(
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
        starNyxRepository,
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
        'starnyxs': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedStarnyxId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      expect(transactionCallCount, 1);
    },
  );

  test(
    'import use case replaces existing child data instead of merging',
    () async {
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 1),
          completed: true,
        ),
      );
      await journalEntryRepository.saveJournalEntry(
        JournalEntry(
          id: 1,
          starnyxId: 'habit-1',
          date: DateTime(2026, 4, 1),
          content: 'legacy entry',
          createdAt: DateTime(2026, 4, 1, 8),
        ),
      );

      final useCase = ImportDataUseCase(
        starNyxRepository,
        completionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      await useCase(<String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
          'lastSelectedStarnyxId': 'habit-1',
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      });

      expect(
        await completionRepository.getCompletionsForStarnyx('habit-1'),
        isEmpty,
      );
      expect(
        await journalEntryRepository.getJournalEntriesForStarnyx('habit-1'),
        isEmpty,
      );
    },
  );

  test('import use case keeps current data when validation fails', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 2,
        'starnyxs': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedStarnyxId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
      throwsA(isA<ImportDataException>()),
    );

    expect(await starNyxRepository.getStarnyxById('habit-1'), isNotNull);
  });

  test('import use case rolls back data when write fails mid-import', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
        starnyxId: 'habit-old',
        date: DateTime(2026, 4, 2),
        completed: true,
      ),
    );
    await journalEntryRepository.saveJournalEntry(
      JournalEntry(
        id: 1,
        starnyxId: 'habit-old',
        date: DateTime(2026, 4, 2),
        content: 'legacy journal',
        createdAt: DateTime(2026, 4, 2, 8),
      ),
    );
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedStarnyxId: 'habit-old',
        updatedAt: DateTime(2026, 4, 2, 8),
      ),
    );

    final failingCompletionRepository = _FailingCompletionRepository(
      completionRepository,
      failOnStarnyxId: 'habit-new',
    );
    final useCase = ImportDataUseCase(
      starNyxRepository,
      failingCompletionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
            'starnyxId': 'habit-new',
            'date': '2026-04-10',
            'completed': true,
          },
        ],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedStarnyxId': 'habit-new',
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

    final starnyxs = await starNyxRepository.getAllStarnyxs();
    expect(starnyxs.map((item) => item.id), <String>['habit-old']);
    expect(
      await completionRepository.getCompletionsForStarnyx('habit-old'),
      hasLength(1),
    );
    expect(
      await journalEntryRepository.getJournalEntriesForStarnyx('habit-old'),
      hasLength(1),
    );
    expect(
      (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
      'habit-old',
    );
  });

  test('import use case rejects unsupported schema version', () async {
    final useCase = ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    expect(
      () => useCase(<String, dynamic>{
        'schemaVersion': 2,
        'starnyxs': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedStarnyxId': null,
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
        starNyxRepository,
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
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase.callFromJsonText('''
{
  "schemaVersion": 1,
  "starnyxs": [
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
    "lastSelectedStarnyxId": "habit-1",
    "updatedAt": "2026-04-10T08:30:00.000"
  }
}
''');

    expect(await starNyxRepository.getStarnyxById('habit-1'), isNotNull);
    expect(
      (await appSettingsRepository.getAppSettings())?.lastSelectedStarnyxId,
      'habit-1',
    );
  });

  test('import use case rejects JSON text root when not object', () async {
    final useCase = ImportDataUseCase(
      starNyxRepository,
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
      await starNyxRepository.saveStarnyx(
        StarNyx(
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
          starnyxId: 'habit-old',
          date: DateTime(2026, 4, 2),
          completed: true,
        ),
      );

      final failingCompletionRepository = _AlwaysFailingCompletionRepository(
        completionRepository,
      );
      final useCase = ImportDataUseCase(
        starNyxRepository,
        failingCompletionRepository,
        journalEntryRepository,
        appSettingsRepository,
      );

      expect(
        () => useCase(<String, dynamic>{
          'schemaVersion': 1,
          'starnyxs': <Map<String, dynamic>>[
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
              'starnyxId': 'habit-new',
              'date': '2026-04-10',
              'completed': true,
            },
          ],
          'journalEntries': <Map<String, dynamic>>[],
          'appSettings': <String, dynamic>{
            'lastSelectedStarnyxId': 'habit-new',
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

  test('export use case writes icon for each starnyx', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await useCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;

    final starnyxs = payload['starnyxs'] as List<dynamic>;
    expect(starnyxs, hasLength(1));
    expect((starnyxs.first as Map<String, dynamic>)['icon'], 'flame');
  });

  test('import old backup without icon defaults to star', () async {
    final useCase = ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase(<String, dynamic>{
      'schemaVersion': 1,
      'starnyxs': <Map<String, dynamic>>[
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
        'lastSelectedStarnyxId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });

    final loaded = await starNyxRepository.getStarnyxById('habit-old');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'star');
  });

  test('import round-trips a new backup with icon', () async {
    await starNyxRepository.saveStarnyx(
      StarNyx(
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
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    final exportedJson = await exportUseCase();
    final payload = jsonDecode(exportedJson) as Map<String, dynamic>;
    expect((payload['starnyxs'] as List<dynamic>).first['icon'], 'clover');

    // Clear and re-import to simulate a round-trip.
    await starNyxRepository.deleteStarnyxById('habit-1');

    final importUseCase = ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );
    await importUseCase(payload);

    final loaded = await starNyxRepository.getStarnyxById('habit-1');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'clover');
  });

  test('import keeps an unknown icon key without failing validation', () async {
    final useCase = ImportDataUseCase(
      starNyxRepository,
      completionRepository,
      journalEntryRepository,
      appSettingsRepository,
    );

    await useCase(<String, dynamic>{
      'schemaVersion': 1,
      'starnyxs': <Map<String, dynamic>>[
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
        'lastSelectedStarnyxId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });

    final loaded = await starNyxRepository.getStarnyxById('habit-mystery');
    expect(loaded, isNotNull);
    expect(loaded!.icon, 'not-a-real-key');
  });

  test('import validation accepts optional icon field', () async {
    // icon present as a valid string
    final validResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
          'lastSelectedStarnyxId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(validResult.isValid, isTrue);

    // icon missing entirely
    final missingResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
          'lastSelectedStarnyxId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(missingResult.isValid, isTrue);

    // icon as null
    final nullResult = JsonValidationUtils.validateImportJson(<String, dynamic>{
      'schemaVersion': 1,
      'starnyxs': <Map<String, dynamic>>[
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
        'lastSelectedStarnyxId': null,
        'updatedAt': '2026-04-01T08:00:00.000',
      },
    });
    expect(nullResult.isValid, isTrue);

    // icon as non-string is invalid
    final invalidResult = JsonValidationUtils.validateImportJson(
      <String, dynamic>{
        'schemaVersion': 1,
        'starnyxs': <Map<String, dynamic>>[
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
          'lastSelectedStarnyxId': null,
          'updatedAt': '2026-04-01T08:00:00.000',
        },
      },
    );
    expect(invalidResult.isValid, isFalse);
  });
}

class _InMemoryStarNyxRepository implements StarNyxRepository {
  final Map<String, StarNyx> _items = <String, StarNyx>{};

  @override
  Future<void> deleteStarnyxById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<StarNyx>> getAllStarnyxs() async {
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
  Future<StarNyx?> getStarnyxById(String id) async => _items[id];

  @override
  Future<void> saveStarnyx(StarNyx starnyx) async {
    _items[starnyx.id] = starnyx;
  }

  @override
  Future<void> reorderStarnyxs(List<String> orderedIds) async {
    for (var index = 0; index < orderedIds.length; index += 1) {
      final item = _items[orderedIds[index]];
      if (item != null) {
        _items[item.id] = item.copyWith(displayOrder: index);
      }
    }
  }

  @override
  Stream<List<StarNyx>> watchAllStarnyxs() {
    throw UnimplementedError();
  }
}

class _InMemoryCompletionRepository implements CompletionRepository {
  final Map<String, Completion> _items = <String, Completion>{};

  @override
  Future<void> deleteCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) async {
    _items.remove(_key(starnyxId, date));
  }

  @override
  Future<void> deleteCompletionsForStarnyx(String starnyxId) async {
    _items.removeWhere((key, value) => value.starnyxId == starnyxId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) async {
    return _items[_key(starnyxId, date)];
  }

  @override
  Future<List<Completion>> getCompletionsForStarnyx(String starnyxId) async {
    final items = _items.values
        .where((item) => item.starnyxId == starnyxId)
        .toList(growable: false);
    items.sort((left, right) => left.date.compareTo(right.date));
    return items;
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _items[_key(completion.starnyxId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForStarnyx(String starnyxId) {
    throw UnimplementedError();
  }
}

class _FailingCompletionRepository implements CompletionRepository {
  _FailingCompletionRepository(this._delegate, {required this.failOnStarnyxId});

  final CompletionRepository _delegate;
  final String failOnStarnyxId;

  @override
  Future<void> deleteCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) {
    return _delegate.deleteCompletionByDate(starnyxId: starnyxId, date: date);
  }

  @override
  Future<void> deleteCompletionsForStarnyx(String starnyxId) {
    return _delegate.deleteCompletionsForStarnyx(starnyxId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) {
    return _delegate.getCompletionByDate(starnyxId: starnyxId, date: date);
  }

  @override
  Future<List<Completion>> getCompletionsForStarnyx(String starnyxId) {
    return _delegate.getCompletionsForStarnyx(starnyxId);
  }

  @override
  Future<void> saveCompletion(Completion completion) {
    if (completion.starnyxId == failOnStarnyxId) {
      throw StateError('Simulated completion write failure.');
    }
    return _delegate.saveCompletion(completion);
  }

  @override
  Stream<List<Completion>> watchCompletionsForStarnyx(String starnyxId) {
    return _delegate.watchCompletionsForStarnyx(starnyxId);
  }
}

class _AlwaysFailingCompletionRepository implements CompletionRepository {
  _AlwaysFailingCompletionRepository(this._delegate);

  final CompletionRepository _delegate;

  @override
  Future<void> deleteCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) {
    return _delegate.deleteCompletionByDate(starnyxId: starnyxId, date: date);
  }

  @override
  Future<void> deleteCompletionsForStarnyx(String starnyxId) {
    return _delegate.deleteCompletionsForStarnyx(starnyxId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String starnyxId,
    required DateTime date,
  }) {
    return _delegate.getCompletionByDate(starnyxId: starnyxId, date: date);
  }

  @override
  Future<List<Completion>> getCompletionsForStarnyx(String starnyxId) {
    return _delegate.getCompletionsForStarnyx(starnyxId);
  }

  @override
  Future<void> saveCompletion(Completion completion) {
    throw StateError('Simulated completion write failure for rollback test.');
  }

  @override
  Stream<List<Completion>> watchCompletionsForStarnyx(String starnyxId) {
    return _delegate.watchCompletionsForStarnyx(starnyxId);
  }
}

class _InMemoryJournalEntryRepository implements JournalEntryRepository {
  final List<JournalEntry> _entries = <JournalEntry>[];

  @override
  Future<void> deleteJournalEntriesForStarnyx(String starnyxId) async {
    _entries.removeWhere((e) => e.starnyxId == starnyxId);
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    _entries.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String starnyxId,
    required DateTime date,
  }) async {
    return _entries
        .where((e) => e.starnyxId == starnyxId && e.date == date)
        .toList();
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForStarnyx(
    String starnyxId,
  ) async {
    return _entries.where((e) => e.starnyxId == starnyxId).toList();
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
  Stream<List<JournalEntry>> watchJournalEntriesForStarnyx(String starnyxId) {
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

String _key(String starnyxId, DateTime date) {
  return '$starnyxId:${date.toIso8601String()}';
}
