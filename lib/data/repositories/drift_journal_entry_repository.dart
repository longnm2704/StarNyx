import 'package:drift/drift.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/journal_entry.dart' as domain;
import 'package:zodia/data/repositories/drift_repository_mappers.dart';
import 'package:zodia/domain/repositories/journal_entry_repository.dart';

// Drift-backed implementation of the journal entry repository contract.
class DriftJournalEntryRepository implements JournalEntryRepository {
  const DriftJournalEntryRepository(
    this._database, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final AppDatabase _database;
  final AppLogService _logger;

  @override
  Future<List<domain.JournalEntry>> getJournalEntriesForHabit(
    String habitId,
  ) async {
    _logger.debug(
      'DriftJournalEntryRepository',
      'get all begin habitId=$habitId',
    );
    final rows = await _database.journalEntriesDao.getJournalEntriesForHabit(
      habitId,
    );
    final entries = rows.map((row) => row.toDomain()).toList(growable: false);
    _logger.debug(
      'DriftJournalEntryRepository',
      'get all success habitId=$habitId count=${entries.length}',
    );
    return entries;
  }

  @override
  Stream<List<domain.JournalEntry>> watchJournalEntriesForHabit(
    String habitId,
  ) {
    _logger.debug(
      'DriftJournalEntryRepository',
      'watch begin habitId=$habitId',
    );
    return _database.journalEntriesDao
        .watchJournalEntriesForHabit(habitId)
        .map(
          (rows) => rows.map((row) => row.toDomain()).toList(growable: false),
        );
  }

  @override
  Future<List<domain.JournalEntry>> getJournalEntriesForDate({
    required String habitId,
    required DateTime date,
  }) async {
    final dateKey = dateKeyFromDateTime(date);
    _logger.debug(
      'DriftJournalEntryRepository',
      'get by date begin habitId=$habitId date=$dateKey',
    );
    final rows = await _database.journalEntriesDao.getJournalEntriesForDate(
      habitId: habitId,
      date: dateKey,
    );
    final entries = rows.map((row) => row.toDomain()).toList(growable: false);
    _logger.debug(
      'DriftJournalEntryRepository',
      'get by date success habitId=$habitId date=$dateKey count=${entries.length}',
    );
    return entries;
  }

  @override
  Future<void> saveJournalEntry(domain.JournalEntry entry) async {
    final dateKey = dateKeyFromDateTime(entry.date);
    _logger.debug(
      'DriftJournalEntryRepository',
      'insert begin habitId=${entry.habitId} date=$dateKey '
          'contentLength=${entry.content.length}',
    );
    await _database.journalEntriesDao.insertJournalEntry(
      JournalEntriesCompanion(
        id: entry.id > 0 ? Value(entry.id) : const Value.absent(),
        habitId: Value(entry.habitId),
        date: Value(dateKey),
        content: Value(entry.content),
        createdAt: Value(entry.createdAt),
        mood: Value(entry.mood?.name),
        energy: Value(entry.energy),
        sleepMinutes: Value(entry.sleepMinutes),
        tags: Value(encodeJournalTags(entry.tags)),
      ),
    );
    _logger.debug(
      'DriftJournalEntryRepository',
      'insert success habitId=${entry.habitId} date=$dateKey',
    );
  }

  @override
  Future<void> updateJournalEntry(domain.JournalEntry entry) async {
    _logger.debug('DriftJournalEntryRepository', 'update begin id=${entry.id}');
    await _database.journalEntriesDao.updateJournalEntry(
      entry.id,
      JournalEntriesCompanion(
        date: Value(dateKeyFromDateTime(entry.date)),
        content: Value(entry.content),
        mood: Value(entry.mood?.name),
        energy: Value(entry.energy),
        sleepMinutes: Value(entry.sleepMinutes),
        tags: Value(encodeJournalTags(entry.tags)),
      ),
    );
    _logger.debug(
      'DriftJournalEntryRepository',
      'update success id=${entry.id}',
    );
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    _logger.debug('DriftJournalEntryRepository', 'delete begin id=$id');
    await _database.journalEntriesDao.deleteJournalEntryById(id);
    _logger.debug('DriftJournalEntryRepository', 'delete success id=$id');
  }

  @override
  Future<void> deleteJournalEntriesForHabit(String habitId) async {
    _logger.debug(
      'DriftJournalEntryRepository',
      'delete all begin habitId=$habitId',
    );
    await _database.journalEntriesDao.deleteJournalEntriesForHabit(habitId);
    _logger.debug(
      'DriftJournalEntryRepository',
      'delete all success habitId=$habitId',
    );
  }
}
