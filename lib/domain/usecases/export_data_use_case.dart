import 'dart:convert';

import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/completion.dart';
import 'package:zodia/domain/entities/app_settings.dart';
import 'package:zodia/domain/entities/journal_entry.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/completion_repository.dart';
import 'package:zodia/domain/repositories/app_settings_repository.dart';
import 'package:zodia/domain/repositories/journal_entry_repository.dart';

// Builds the stable JSON payload used by backup export.
class ExportDataUseCase {
  const ExportDataUseCase(
    this._habitRepository,
    this._completionRepository,
    this._journalEntryRepository,
    this._appSettingsRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final CompletionRepository _completionRepository;
  final JournalEntryRepository _journalEntryRepository;
  final AppSettingsRepository _appSettingsRepository;
  final AppLogService _logger;

  /// Returns the backup payload serialized as JSON text.
  Future<String> call({DateTime? now}) async {
    _logger.debug('ExportDataUseCase', 'export begin');
    final payload = await buildPayload(now: now);
    final encoded = const JsonEncoder.withIndent('  ').convert(payload);
    _logger.debug(
      'ExportDataUseCase',
      'export success bytes=${encoded.length}',
    );
    return encoded;
  }

  /// Builds a schema-stable JSON-compatible map for backup export.
  Future<Map<String, dynamic>> buildPayload({DateTime? now}) async {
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

    final appSettings =
        await _appSettingsRepository.getAppSettings() ??
        AppSettings(
          lastSelectedHabitId: null,
          updatedAt: now ?? DateTime.now(),
        );

    _logger.debug(
      'ExportDataUseCase',
      'payload built habits=${habits.length} '
          'completions=${completions.length} journals=${journalEntries.length}',
    );
    return <String, dynamic>{
      'schemaVersion': 1,
      'habits': habits.map(_habitToJson).toList(growable: false),
      'completions': completions.map(_completionToJson).toList(growable: false),
      'journalEntries': journalEntries
          .map(_journalEntryToJson)
          .toList(growable: false),
      'appSettings': _appSettingsToJson(appSettings),
    };
  }
}

Map<String, dynamic> _habitToJson(Habit habit) {
  return <String, dynamic>{
    'id': habit.id,
    'title': habit.title,
    'description': habit.description,
    'color': habit.color,
    'startDate': _dateKey(habit.startDate),
    'reminderEnabled': habit.reminderEnabled,
    'reminderTime': habit.reminderTime,
    'createdAt': habit.createdAt.toIso8601String(),
    'updatedAt': habit.updatedAt.toIso8601String(),
    'icon': habit.icon,
  };
}

Map<String, dynamic> _completionToJson(Completion completion) {
  return <String, dynamic>{
    'habitId': completion.habitId,
    'date': _dateKey(completion.date),
    'completed': completion.completed,
  };
}

Map<String, dynamic> _journalEntryToJson(JournalEntry entry) {
  return <String, dynamic>{
    'id': entry.id,
    'habitId': entry.habitId,
    'date': _dateKey(entry.date),
    'content': entry.content,
    'createdAt': entry.createdAt.toIso8601String(),
    // Optional metadata (STX-U014), written only when set; older backups
    // simply omit these keys.
    if (entry.mood != null) 'mood': entry.mood!.name,
    if (entry.energy != null) 'energy': entry.energy,
    if (entry.sleepMinutes != null) 'sleepMinutes': entry.sleepMinutes,
    if (entry.tags.isNotEmpty) 'tags': entry.tags,
  };
}

Map<String, dynamic> _appSettingsToJson(AppSettings settings) {
  return <String, dynamic>{
    'lastSelectedHabitId': settings.lastSelectedHabitId,
    'updatedAt': settings.updatedAt.toIso8601String(),
  };
}

String _dateKey(DateTime value) {
  final normalized = DateUtils.dateOnly(value);
  final year = normalized.year.toString().padLeft(4, '0');
  final month = normalized.month.toString().padLeft(2, '0');
  final day = normalized.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
