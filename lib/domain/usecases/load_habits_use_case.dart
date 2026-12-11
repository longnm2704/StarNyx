import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';

// Loads all Habit entities for list and picker flows.
class LoadHabitsUseCase {
  const LoadHabitsUseCase(
    this._repository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _repository;
  final AppLogService _logger;

  Future<List<Habit>> call() async {
    _logger.debug('LoadHabitsUseCase', 'load begin');
    final habits = await _repository.getAllHabits();
    _logger.debug('LoadHabitsUseCase', 'load success count=${habits.length}');
    return habits;
  }
}
