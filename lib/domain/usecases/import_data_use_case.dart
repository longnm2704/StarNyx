import 'dart:convert';

import 'package:zodia/core/constants/habit_symbols.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/completion.dart';
import 'package:zodia/domain/entities/app_settings.dart';
import 'package:zodia/domain/entities/journal_entry.dart';
import 'package:zodia/core/utils/json_validation_utils.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/completion_repository.dart';
import 'package:zodia/domain/repositories/app_settings_repository.dart';
import 'package:zodia/domain/repositories/journal_entry_repository.dart';

typedef TransactionRunner = Future<T> Function<T>(Future<T> Function() action);

// Validates and imports a full backup payload into local repositories.
class ImportDataUseCase {
  const ImportDataUseCase(
    this._habitRepository,
    this._completionRepository,
    this._journalEntryRepository,
    this._appSettingsRepository, {
    AppLogService logger = const NoOpAppLogService(),
    TransactionRunner? transactionRunner,
  }) : _logger = logger,
       _transactionRunner = transactionRunner ?? _runWithoutTransaction;

  final HabitRepository _habitRepository;
  final CompletionRepository _completionRepository;
  final JournalEntryRepository _journalEntryRepository;
  final AppSettingsRepository _appSettingsRepository;
  final AppLogService _logger;
  final TransactionRunner _transactionRunner;

  Future<void> callFromJsonText(String jsonText) async {
    _logger.debug('ImportDataUseCase', 'decode begin bytes=${jsonText.length}');
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException {
      throw const ImportDataException(<String>['Import JSON is malformed.']);
    }

    if (decoded is! Map) {
      throw const ImportDataException(<String>[
        'Import JSON root must be an object.',
      ]);
    }

    final json = decoded.map<String, dynamic>(
      (key, value) => MapEntry(key.toString(), value),
    );
    await call(json);
  }

  Future<void> call(Map<String, dynamic> json) async {
    _logger.debug(
      'ImportDataUseCase',
      'import begin keys=${json.keys.join(',')}',
    );
    final validation = JsonValidationUtils.validateImportJson(json);
    if (!validation.isValid) {
      _logger.debug(
        'ImportDataUseCase',
        'validation failed errors=${validation.errors.length}',
      );
      throw ImportDataException(validation.errors);
    }

    final habits = (json['habits'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_habitFromJson)
        .toList(growable: false);
    final completions = (json['completions'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_completionFromJson)
        .toList(growable: false);
    final journalEntries = (json['journalEntries'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_journalEntryFromJson)
        .toList(growable: false);
    final appSettings = _appSettingsFromJson(
      json['appSettings'] as Map<String, dynamic>,
    );
    _logger.debug(
      'ImportDataUseCase',
      'parsed habits=${habits.length} completions=${completions.length} '
          'journals=${journalEntries.length}',
    );

    final snapshot = await _captureCurrentData();

    await _transactionRunner(() async {
      try {
        await _clearCurrentData();
        await _saveImportedData(
          habits: habits,
          completions: completions,
          journalEntries: journalEntries,
          appSettings: appSettings,
        );
        _logger.debug('ImportDataUseCase', 'import success');
      } catch (error) {
        _logger.error(
          'ImportDataUseCase',
          'import write failed; attempting rollback',
          error: error,
        );
        try {
          await _restoreFromSnapshot(snapshot);
        } catch (rollbackError) {
          _logger.error(
            'ImportDataUseCase',
            'rollback failed',
            error: rollbackError,
          );
          throw ImportDataException(<String>[
            'Import failed while writing local data.',
            'Rollback failed: $rollbackError',
          ]);
        }

        _logger.debug('ImportDataUseCase', 'rollback success');
        throw ImportDataException(<String>[
          'Import failed while writing local data. Previous data was restored.',
          '$error',
        ]);
      }
    });
  }

  Future<_ImportSnapshot> _captureCurrentData() async {
    final habits = await _habitRepository.getAllHabits();
    final completions = <Completion>[];
    final journalEntries = <JournalEntry>[];

    for (final habit in habits) {
      completions.addAll(
        await _completionRepository.getCompletionsForHabit(habit.id),
      );
      journalEntries.addAll(
        await _journalEntryRepository.getJournalEntriesForHabit(habit.id),
      );
    }

    _logger.debug(
      'ImportDataUseCase',
      'snapshot captured habits=${habits.length} '
          'completions=${completions.length} journals=${journalEntries.length}',
    );
    return _ImportSnapshot(
      habits: habits,
      completions: completions,
      journalEntries: journalEntries,
      appSettings: await _appSettingsRepository.getAppSettings(),
    );
  }

  Future<void> _clearCurrentData() async {
    final currentHabits = await _habitRepository.getAllHabits();
    _logger.debug(
      'ImportDataUseCase',
      'clear current data habits=${currentHabits.length}',
    );
    for (final habit in currentHabits) {
      await _completionRepository.deleteCompletionsForHabit(habit.id);
      await _journalEntryRepository.deleteJournalEntriesForHabit(habit.id);
      await _habitRepository.deleteHabitById(habit.id);
    }
  }

  Future<void> _saveImportedData({
    required List<Habit> habits,
    required List<Completion> completions,
    required List<JournalEntry> journalEntries,
    required AppSettings appSettings,
  }) async {
    for (final habit in habits) {
      await _habitRepository.saveHabit(habit);
    }

    for (final completion in completions) {
      await _completionRepository.saveCompletion(completion);
    }

    for (final entry in journalEntries) {
      await _journalEntryRepository.saveJournalEntry(entry);
    }

    await _appSettingsRepository.saveAppSettings(appSettings);
  }

  Future<void> _restoreFromSnapshot(_ImportSnapshot snapshot) async {
    await _clearCurrentData();

    for (final habit in snapshot.habits) {
      await _habitRepository.saveHabit(habit);
    }

    for (final completion in snapshot.completions) {
      await _completionRepository.saveCompletion(completion);
    }

    for (final entry in snapshot.journalEntries) {
      await _journalEntryRepository.saveJournalEntry(entry);
    }

    final appSettings = snapshot.appSettings;
    if (appSettings != null) {
      await _appSettingsRepository.saveAppSettings(appSettings);
    }
  }
}

// Import throws a typed error so UI can surface readable validation messages.
class ImportDataException implements Exception {
  const ImportDataException(this.errors);

  final List<String> errors;

  @override
  String toString() => 'ImportDataException(${errors.join(', ')})';
}

Habit _habitFromJson(Map<String, dynamic> json) {
  return Habit(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    color: json['color'] as String,
    startDate: DateTime.parse(json['startDate'] as String),
    reminderEnabled: json['reminderEnabled'] as bool,
    reminderTime: json['reminderTime'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    icon: (json['icon'] as String?) ?? HabitSymbols.defaultKey,
  );
}

Completion _completionFromJson(Map<String, dynamic> json) {
  return Completion(
    habitId: json['habitId'] as String,
    date: DateTime.parse(json['date'] as String),
    completed: json['completed'] as bool,
  );
}

JournalEntry _journalEntryFromJson(Map<String, dynamic> json) {
  final date = DateTime.parse(json['date'] as String);
  return JournalEntry(
    id: (json['id'] as num?)?.toInt() ?? 0,
    habitId: json['habitId'] as String,
    date: date,
    content: json['content'] as String,
    createdAt: json.containsKey('createdAt')
        ? DateTime.parse(json['createdAt'] as String)
        : date,
    mood: JournalEntry.moodFromName(json['mood'] as String?),
    energy: json['energy'] as int?,
    sleepMinutes: json['sleepMinutes'] as int?,
    tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const <String>[],
  );
}

Future<T> _runWithoutTransaction<T>(Future<T> Function() action) {
  return action();
}

AppSettings _appSettingsFromJson(Map<String, dynamic> json) {
  return AppSettings(
    lastSelectedHabitId: json['lastSelectedHabitId'] as String?,
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );
}

class _ImportSnapshot {
  const _ImportSnapshot({
    required this.habits,
    required this.completions,
    required this.journalEntries,
    required this.appSettings,
  });

  final List<Habit> habits;
  final List<Completion> completions;
  final List<JournalEntry> journalEntries;
  final AppSettings? appSettings;
}
