import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/core/utils/backup_file_codec.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:zodia/features/settings/presentation/bloc/settings_event.dart';

void main() {
  late _InMemoryHabitRepository habitRepository;
  late _InMemoryCompletionRepository completionRepository;
  late _InMemoryJournalEntryRepository journalEntryRepository;
  late _InMemoryAppSettingsRepository appSettingsRepository;
  late _FakeNotificationService notificationService;
  late BackupFileCodec backupFileCodec;
  late Directory tempDirectory;
  late SettingsBloc bloc;
  late int clearCalls;

  setUp(() async {
    habitRepository = _InMemoryHabitRepository();
    completionRepository = _InMemoryCompletionRepository();
    journalEntryRepository = _InMemoryJournalEntryRepository();
    appSettingsRepository = _InMemoryAppSettingsRepository();
    notificationService = _FakeNotificationService();
    backupFileCodec = BackupFileCodec();
    tempDirectory = await Directory.systemTemp.createTemp(
      'habit-settings-bloc-test-',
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
    final syncUseCase = SyncNotificationsUseCase(
      notificationService,
      habitRepository,
    );

    clearCalls = 0;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final colorCache = ActiveHabitColorCache(preferences);

    bloc = SettingsBloc(
      exportDataUseCase: exportUseCase,
      importDataUseCase: importUseCase,
      syncNotificationsUseCase: syncUseCase,
      loadHabitsUseCase: LoadHabitsUseCase(habitRepository),
      loadActiveHabitUseCase: LoadActiveHabitUseCase(
        habitRepository,
        appSettingsRepository,
      ),
      loadHabitProgressStatsUseCase: LoadHabitProgressStatsUseCase(
        habitRepository,
        completionRepository,
      ),
      setAllRemindersEnabledUseCase: SetAllRemindersEnabledUseCase(
        habitRepository,
        syncUseCase,
      ),
      deleteAllDataUseCase: DeleteAllDataUseCase(
        () async => clearCalls++,
        syncUseCase,
        colorCache,
        OnboardingPreferences(preferences),
      ),
      loadStorageStats: () async => StorageStats(
        bytes: 4096,
        habitCount: clearCalls == 0 ? 2 : 0,
        completionCount: 0,
        journalCount: 0,
      ),
      backupFileCodec: backupFileCodec,
      tempDirectoryProvider: () async => tempDirectory,
      nowProvider: () => DateTime(2026, 4, 10, 8, 30),
    );
  });

  tearDown(() async {
    await bloc.close();
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('storage request loads stats', () async {
    bloc.add(const SettingsStorageRequested());
    await pumpEventQueue();

    expect(bloc.state.storage?.bytes, 4096);
    expect(bloc.state.storage?.habitCount, 2);
  });

  test('delete all wipes data, cancels reminders, refreshes storage', () async {
    bloc.add(const SettingsDeleteAllRequested());
    await pumpEventQueue();

    expect(bloc.state.deleteAllStatus, AsyncStatus.success);
    expect(clearCalls, 1);
    expect(notificationService.cancelAllCount, 1);
    expect(bloc.state.storage?.habitCount, 0);
  });

  test('export success writes an encrypted zodiabak file', () async {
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

    bloc.add(const SettingsExportRequested(passphrase: 'moonlight'));

    await pumpEventQueue();
    while (bloc.state.exportStatus == AsyncStatus.inProgress) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    final exportedPath = bloc.state.exportedFilePath;
    expect(bloc.state.exportStatus, AsyncStatus.success);
    expect(exportedPath, endsWith('.zodiabak'));

    final fileText = await File(exportedPath!).readAsString();
    final decoded = await backupFileCodec.decodeText(
      fileText,
      passphrase: 'moonlight',
    );

    expect(fileText, isNot(contains('Hydrate')));
    expect(decoded.isEncrypted, isTrue);
    expect(decoded.jsonText, contains('"title": "Hydrate"'));
  });

  test('a second export removes the earlier temp backup file', () async {
    bloc.add(const SettingsExportRequested());
    await pumpEventQueue();
    while (bloc.state.exportStatus == AsyncStatus.inProgress) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    final stale = File('${tempDirectory.path}/zodia_backup_old.zodiabak');
    await stale.writeAsString('{}');

    bloc.add(const SettingsExportRequested());
    await pumpEventQueue();
    while (bloc.state.exportStatus == AsyncStatus.inProgress) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(await stale.exists(), isFalse);
    expect(await File(bloc.state.exportedFilePath!).exists(), isTrue);
  });

  test('a failed reminders toggle is reported', () async {
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: true,
        reminderTime: '09:00',
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 2, 9),
      ),
    );
    habitRepository.saveError = StateError('db');

    bloc.add(const SettingsRemindersToggled(false));
    await pumpEventQueue();

    expect(bloc.state.remindersToggleFailureCount, 1);
    expect(bloc.state.remindersOn, isTrue);
  });

  test('import success rebuilds reminders from imported local data', () async {
    bloc.add(
      SettingsImportRequested(<String, dynamic>{
        'schemaVersion': 1,
        'habits': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'habit-1',
            'title': 'Hydrate',
            'description': null,
            'color': '#102030',
            'startDate': '2026-04-01',
            'reminderEnabled': true,
            'reminderTime': '09:30',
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
      }),
    );

    await pumpEventQueue(times: 10);

    expect(bloc.state.importStatus, AsyncStatus.success);
    expect(bloc.state.needsReminderPermission, isTrue);
    expect(notificationService.cancelAllCount, 1);
    expect(notificationService.createdReminderIds, <String>['habit-1']);
  });

  test('import failure does not rebuild reminders', () async {
    bloc.add(
      SettingsImportRequested(<String, dynamic>{
        'schemaVersion': 2,
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
    );

    await pumpEventQueue(times: 10);

    expect(bloc.state.importStatus, AsyncStatus.failure);
    expect(notificationService.cancelAllCount, 0);
    expect(notificationService.createdReminderIds, isEmpty);
  });

  test('export failure reports failure', () async {
    habitRepository.getAllError = StateError(
      'sqlite read failed at /Users/dev/private/habit.db',
    );

    bloc.add(const SettingsExportRequested());

    await pumpEventQueue(times: 10);

    expect(bloc.state.exportStatus, AsyncStatus.failure);
  });

  test('import validation failure reports failure', () async {
    bloc.add(
      SettingsImportRequested(<String, dynamic>{
        'schemaVersion': 2,
        'habits': <Map<String, dynamic>>[],
        'completions': <Map<String, dynamic>>[],
        'journalEntries': <Map<String, dynamic>>[],
        'appSettings': <String, dynamic>{
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
    );

    await pumpEventQueue(times: 10);

    expect(bloc.state.importStatus, AsyncStatus.failure);
  });

  test('import storage failure reports failure', () async {
    habitRepository.saveError = StateError(
      'insert failed for /Users/dev/private/habit.db',
    );

    bloc.add(
      SettingsImportRequested(<String, dynamic>{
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
          'lastSelectedHabitId': null,
          'updatedAt': '2026-04-10T08:30:00.000',
        },
      }),
    );

    await pumpEventQueue(times: 10);

    expect(bloc.state.importStatus, AsyncStatus.failure);
  });
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> hasPermission() async => true;

  int cancelAllCount = 0;
  final List<String> createdReminderIds = <String>[];

  @override
  Future<void> initialize() async {}

  @override
  Future<void> createReminder(Habit habit) async {
    createdReminderIds.add(habit.id);
  }

  @override
  Future<void> updateReminder(Habit habit) async {}

  @override
  Future<void> cancelReminder(String habitId) async {}

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCount += 1;
  }

  @override
  void setTranslator(
    String Function(String key, {Map<String, dynamic>? namedArgs}) tr,
  ) {}
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};
  Object? getAllError;
  Object? saveError;

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    final error = getAllError;
    if (error != null) {
      throw error;
    }
    final items = _items.values.toList(growable: false);
    items.sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
    return items;
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> saveHabit(Habit habit) async {
    final error = saveError;
    if (error != null) {
      throw error;
    }
    _items[habit.id] = habit;
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Stream<List<Habit>> watchAllHabits() async* {
    yield await getAllHabits();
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
    _items.removeWhere((_, value) => value.habitId == habitId);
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
    return _items.values
        .where((item) => item.habitId == habitId)
        .toList(growable: false);
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _items[_key(completion.habitId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) async* {
    yield await getCompletionsForHabit(habitId);
  }
}

class _InMemoryJournalEntryRepository implements JournalEntryRepository {
  final List<JournalEntry> _entries = <JournalEntry>[];

  @override
  Future<void> deleteJournalEntriesForHabit(String habitId) async {
    _entries.removeWhere((item) => item.habitId == habitId);
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    _entries.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _entries
        .where((item) => item.habitId == habitId && item.date == date)
        .toList(growable: false);
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForHabit(String habitId) async {
    return _entries
        .where((item) => item.habitId == habitId)
        .toList(growable: false);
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
  Stream<List<JournalEntry>> watchJournalEntriesForHabit(
    String habitId,
  ) async* {
    yield await getJournalEntriesForHabit(habitId);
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
  Stream<AppSettings?> watchAppSettings() async* {
    yield _settings;
  }
}

String _key(String habitId, DateTime date) {
  return '$habitId:${date.toIso8601String()}';
}
