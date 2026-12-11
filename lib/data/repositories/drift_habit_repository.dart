import 'package:drift/drift.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/habit.dart' as domain;
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/data/repositories/drift_repository_mappers.dart';

// Drift-backed implementation of the Habit repository contract.
class DriftHabitRepository implements HabitRepository {
  const DriftHabitRepository(
    this._database, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final AppDatabase _database;
  final AppLogService _logger;

  @override
  Future<List<domain.Habit>> getAllHabits() async {
    _logger.debug('DriftHabitRepository', 'get all begin');
    final rows = await _database.habitsDao.getAllHabits();
    final habits = rows.map((row) => row.toDomain()).toList(growable: false);
    _logger.debug(
      'DriftHabitRepository',
      'get all success count=${habits.length}',
    );
    return habits;
  }

  @override
  Stream<List<domain.Habit>> watchAllHabits() {
    _logger.debug('DriftHabitRepository', 'watch all begin');
    return _database.habitsDao.watchAllHabits().map(
      (rows) => rows.map((row) => row.toDomain()).toList(growable: false),
    );
  }

  @override
  Future<domain.Habit?> getHabitById(String id) async {
    _logger.debug('DriftHabitRepository', 'get by id begin id=$id');
    final row = await _database.habitsDao.getHabitById(id);
    final habit = row?.toDomain();
    _logger.debug(
      'DriftHabitRepository',
      'get by id success id=$id found=${habit != null}',
    );
    return habit;
  }

  @override
  Future<void> saveHabit(domain.Habit habit) async {
    final startDateKey = dateKeyFromDateTime(habit.startDate);
    _logger.debug(
      'DriftHabitRepository',
      'upsert begin id=${habit.id} title="${habit.title}" '
          'startDateKey=$startDateKey updatedAt=${habit.updatedAt}',
    );

    try {
      await _database.habitsDao.upsertHabit(
        HabitsCompanion(
          id: Value(habit.id),
          title: Value(habit.title),
          description: Value(habit.description),
          color: Value(habit.color),
          startDate: Value(startDateKey),
          reminderEnabled: Value(habit.reminderEnabled),
          reminderTime: Value(habit.reminderTime),
          createdAt: Value(habit.createdAt),
          updatedAt: Value(habit.updatedAt),
          displayOrder: Value(habit.displayOrder),
          icon: Value(habit.icon),
        ),
      );
      _logger.debug('DriftHabitRepository', 'upsert success id=${habit.id}');
    } catch (error, stackTrace) {
      _logger.error(
        'DriftHabitRepository',
        'upsert failed id=${habit.id}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    _logger.debug(
      'DriftHabitRepository',
      'reorder begin count=${orderedIds.length}',
    );
    await _database.habitsDao.updateDisplayOrder(orderedIds);
    _logger.debug('DriftHabitRepository', 'reorder success');
  }

  @override
  Future<void> deleteHabitById(String id) async {
    _logger.debug('DriftHabitRepository', 'delete begin id=$id');
    await _database.habitsDao.deleteHabitById(id);
    _logger.debug('DriftHabitRepository', 'delete success id=$id');
  }
}
