import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/repositories/completion_repository.dart';

// Loads completed calendar days for one Habit inside a target year.
class LoadHabitCompletionDatesForYearUseCase {
  const LoadHabitCompletionDatesForYearUseCase(
    this._completionRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final CompletionRepository _completionRepository;
  final AppLogService _logger;

  Future<List<DateTime>> call({
    required String habitId,
    required int year,
  }) async {
    _logger.debug(
      'LoadHabitCompletionDatesForYearUseCase',
      'load begin habitId=$habitId year=$year',
    );
    final completions = await _completionRepository.getCompletionsForHabit(
      habitId,
    );
    final uniqueDates =
        completions
            .where(
              (completion) =>
                  completion.completed && completion.date.year == year,
            )
            .map((completion) => DateUtils.dateOnly(completion.date))
            .toSet()
            .toList(growable: false)
          ..sort((left, right) => left.compareTo(right));

    _logger.debug(
      'LoadHabitCompletionDatesForYearUseCase',
      'load success habitId=$habitId year=$year count=${uniqueDates.length}',
    );
    return uniqueDates;
  }
}
