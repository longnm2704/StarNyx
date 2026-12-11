import 'package:uuid/uuid.dart';
import 'package:zodia/core/constants/habit_symbols.dart';
import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/usecases/use_case_validation.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';

// Creates a new Habit entity with generated id and timestamps.
class CreateHabitUseCase {
  const CreateHabitUseCase(
    this._repository,
    this._uuid, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _repository;
  final Uuid _uuid;
  final AppLogService _logger;

  Future<Habit> call({
    required String title,
    required String? description,
    required String color,
    required DateTime startDate,
    required bool reminderEnabled,
    required String? reminderTime,
    String icon = HabitSymbols.defaultKey,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    _logger.debug(
      'CreateHabitUseCase',
      'validate startDate=$startDate today=$timestamp title="$title" '
          'reminderEnabled=$reminderEnabled reminderTime=$reminderTime',
    );
    UseCaseValidation.validateStartDate(startDate, today: timestamp);
    final normalizedReminderTime = reminderEnabled ? reminderTime : null;
    final existingHabits = await _repository.getAllHabits();
    final nextDisplayOrder = existingHabits.isEmpty
        ? 0
        : existingHabits
                  .map((item) => item.displayOrder)
                  .reduce((left, right) => left > right ? left : right) +
              1;
    final habit = Habit(
      id: _uuid.v4(),
      title: title,
      description: description,
      color: color,
      startDate: DateUtils.dateOnly(startDate),
      reminderEnabled: reminderEnabled,
      reminderTime: normalizedReminderTime,
      createdAt: timestamp,
      updatedAt: timestamp,
      displayOrder: nextDisplayOrder,
      icon: icon,
    );

    _logger.debug(
      'CreateHabitUseCase',
      'saving id=${habit.id} title="${habit.title}" '
          'startDate=${habit.startDate} color=${habit.color}',
    );
    await _repository.saveHabit(habit);
    _logger.debug('CreateHabitUseCase', 'saved id=${habit.id}');
    return habit;
  }
}
