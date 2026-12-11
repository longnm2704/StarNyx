import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/completion.dart';
import 'package:zodia/domain/usecases/use_case_validation.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/completion_repository.dart';

// Toggles one daily completion record on or off for a Habit.
class ToggleCompletionUseCase {
  const ToggleCompletionUseCase(
    this._habitRepository,
    this._repository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final CompletionRepository _repository;
  final AppLogService _logger;

  Future<bool> call({
    required String habitId,
    required DateTime date,
    DateTime? today,
  }) async {
    final normalizedDate = DateUtils.dateOnly(date);
    _logger.debug(
      'ToggleCompletionUseCase',
      'toggle begin habitId=$habitId date=$normalizedDate today=$today',
    );
    final habit = await _habitRepository.getHabitById(habitId);
    if (habit == null) {
      throw StateError('Habit with id $habitId was not found.');
    }
    UseCaseValidation.validateCompletionActionDate(
      date: normalizedDate,
      startDate: habit.startDate,
      today: today,
    );
    final existing = await _repository.getCompletionByDate(
      habitId: habitId,
      date: normalizedDate,
    );

    if (existing?.completed ?? false) {
      await _repository.deleteCompletionByDate(
        habitId: habitId,
        date: normalizedDate,
      );
      _logger.debug(
        'ToggleCompletionUseCase',
        'toggle success completed=false habitId=$habitId date=$normalizedDate',
      );
      return false;
    }

    await _repository.saveCompletion(
      Completion(habitId: habitId, date: normalizedDate, completed: true),
    );
    _logger.debug(
      'ToggleCompletionUseCase',
      'toggle success completed=true habitId=$habitId date=$normalizedDate',
    );
    return true;
  }
}
