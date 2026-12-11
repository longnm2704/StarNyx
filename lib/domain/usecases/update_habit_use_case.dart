import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/usecases/use_case_validation.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';

// Updates an existing Habit while refreshing its updated timestamp.
class UpdateHabitUseCase {
  const UpdateHabitUseCase(
    this._repository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _repository;
  final AppLogService _logger;

  Future<Habit> call(
    Habit habit, {
    DateTime? now,
    bool allowPastStartDate = false,
  }) async {
    final timestamp = now ?? DateTime.now();
    _logger.debug(
      'UpdateHabitUseCase',
      'validate id=${habit.id} startDate=${habit.startDate} '
          'today=$timestamp title="${habit.title}" '
          'reminderEnabled=${habit.reminderEnabled} '
          'reminderTime=${habit.reminderTime} '
          'allowPastStartDate=$allowPastStartDate',
    );
    UseCaseValidation.validateStartDate(
      habit.startDate,
      today: timestamp,
      allowPastStartDate: allowPastStartDate,
    );
    final updated = habit.copyWith(
      startDate: DateUtils.dateOnly(habit.startDate),
      reminderTime: habit.reminderEnabled ? habit.reminderTime : null,
      updatedAt: timestamp,
    );

    _logger.debug(
      'UpdateHabitUseCase',
      'saving id=${updated.id} title="${updated.title}" '
          'startDate=${updated.startDate} color=${updated.color}',
    );
    await _repository.saveHabit(updated);
    _logger.debug('UpdateHabitUseCase', 'saved id=${updated.id}');
    return updated;
  }
}
