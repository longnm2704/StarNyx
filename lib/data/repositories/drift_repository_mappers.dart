import 'dart:convert';

import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/data/db/app_database.dart' as db;
import 'package:zodia/domain/entities/domain_entities.dart' as domain;

// Shared date formatter for date-only keys stored in SQLite and JSON.
String dateKeyFromDateTime(DateTime value) {
  final normalized = DateUtils.dateOnly(value);
  final year = normalized.year.toString().padLeft(4, '0');
  final month = normalized.month.toString().padLeft(2, '0');
  final day = normalized.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

// Shared parser for date-only keys stored as YYYY-MM-DD.
DateTime dateTimeFromDateKey(String value) {
  return DateUtils.dateOnly(DateTime.parse(value));
}

// Maps Drift Habit rows into domain objects.
extension DriftHabitMapper on db.Habit {
  domain.Habit toDomain() {
    return domain.Habit(
      id: id,
      title: title,
      description: description,
      color: color,
      startDate: dateTimeFromDateKey(startDate),
      reminderEnabled: reminderEnabled,
      reminderTime: reminderTime,
      createdAt: createdAt,
      updatedAt: updatedAt,
      displayOrder: displayOrder,
      icon: icon,
    );
  }
}

// Maps Drift Completion rows into domain objects.
extension DriftCompletionMapper on db.Completion {
  domain.Completion toDomain() {
    return domain.Completion(
      habitId: habitId,
      date: dateTimeFromDateKey(date),
      completed: completed,
    );
  }
}

// Maps Drift JournalEntry rows into domain objects.
extension DriftJournalEntryMapper on db.JournalEntry {
  domain.JournalEntry toDomain() {
    return domain.JournalEntry(
      id: id,
      habitId: habitId,
      date: dateTimeFromDateKey(date),
      content: content,
      createdAt: createdAt,
      mood: domain.JournalEntry.moodFromName(mood),
      energy: energy,
      sleepMinutes: sleepMinutes,
      tags: decodeJournalTags(tags),
    );
  }
}

/// Tags are stored as a JSON array; empty lists are stored as null.
String? encodeJournalTags(List<String> tags) =>
    tags.isEmpty ? null : jsonEncode(tags);

List<String> decodeJournalTags(String? raw) {
  if (raw == null) return const <String>[];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) return decoded.whereType<String>().toList();
  } on FormatException {
    // Corrupt value: treat as no tags rather than failing the whole list.
  }
  return const <String>[];
}

// Maps Drift AppSetting rows into domain objects.
extension DriftAppSettingMapper on db.AppSetting {
  domain.AppSettings toDomain() {
    return domain.AppSettings(
      lastSelectedHabitId: lastSelectedHabitId,
      updatedAt: updatedAt,
    );
  }
}
