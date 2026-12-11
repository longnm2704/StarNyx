import 'package:drift/drift.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/completion.dart' as domain;
import 'package:zodia/domain/repositories/completion_repository.dart';
import 'package:zodia/data/repositories/drift_repository_mappers.dart';

// Drift-backed implementation of the completion repository contract.
class DriftCompletionRepository implements CompletionRepository {
  const DriftCompletionRepository(
    this._database, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final AppDatabase _database;
  final AppLogService _logger;

  @override
  Future<List<domain.Completion>> getCompletionsForHabit(String habitId) async {
    _logger.debug(
      'DriftCompletionRepository',
      'get all begin habitId=$habitId',
    );
    final rows = await _database.completionsDao.getCompletionsForHabit(habitId);
    final completions = rows
        .map((row) => row.toDomain())
        .toList(growable: false);
    _logger.debug(
      'DriftCompletionRepository',
      'get all success habitId=$habitId count=${completions.length}',
    );
    return completions;
  }

  @override
  Stream<List<domain.Completion>> watchCompletionsForHabit(String habitId) {
    _logger.debug('DriftCompletionRepository', 'watch begin habitId=$habitId');
    return _database.completionsDao
        .watchCompletionsForHabit(habitId)
        .map(
          (rows) => rows.map((row) => row.toDomain()).toList(growable: false),
        );
  }

  @override
  Future<domain.Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    final dateKey = dateKeyFromDateTime(date);
    _logger.debug(
      'DriftCompletionRepository',
      'get by date begin habitId=$habitId date=$dateKey',
    );
    final row = await _database.completionsDao.getCompletion(
      habitId: habitId,
      date: dateKey,
    );
    final completion = row?.toDomain();
    _logger.debug(
      'DriftCompletionRepository',
      'get by date success habitId=$habitId date=$dateKey found=${completion != null}',
    );
    return completion;
  }

  @override
  Future<void> saveCompletion(domain.Completion completion) async {
    final dateKey = dateKeyFromDateTime(completion.date);
    _logger.debug(
      'DriftCompletionRepository',
      'upsert begin habitId=${completion.habitId} date=$dateKey '
          'completed=${completion.completed}',
    );
    await _database.completionsDao.upsertCompletion(
      CompletionsCompanion(
        habitId: Value(completion.habitId),
        date: Value(dateKey),
        completed: Value(completion.completed),
      ),
    );
    _logger.debug(
      'DriftCompletionRepository',
      'upsert success habitId=${completion.habitId} date=$dateKey',
    );
  }

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    final dateKey = dateKeyFromDateTime(date);
    _logger.debug(
      'DriftCompletionRepository',
      'delete by date begin habitId=$habitId date=$dateKey',
    );
    await _database.completionsDao.deleteCompletion(
      habitId: habitId,
      date: dateKey,
    );
    _logger.debug(
      'DriftCompletionRepository',
      'delete by date success habitId=$habitId date=$dateKey',
    );
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {
    _logger.debug(
      'DriftCompletionRepository',
      'delete all begin habitId=$habitId',
    );
    await _database.completionsDao.deleteCompletionsForHabit(habitId);
    _logger.debug(
      'DriftCompletionRepository',
      'delete all success habitId=$habitId',
    );
  }
}
