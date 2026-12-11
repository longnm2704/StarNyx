import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/core/utils/streak_utils.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/completion_repository.dart';

// Loads progress metrics for one Habit using the finalized streak rules.
class LoadHabitProgressStatsUseCase {
  const LoadHabitProgressStatsUseCase(
    this._habitRepository,
    this._completionRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final CompletionRepository _completionRepository;
  final AppLogService _logger;

  Future<HabitProgressStats> call({
    required String habitId,
    required int year,
    DateTime? today,
  }) async {
    _logger.debug(
      'LoadHabitProgressStatsUseCase',
      'load begin habitId=$habitId year=$year today=$today',
    );
    final habit = await _habitRepository.getHabitById(habitId);
    if (habit == null) {
      throw StateError('Habit with id $habitId was not found.');
    }

    final completions = await _completionRepository.getCompletionsForHabit(
      habitId,
    );
    final completedDates = completions
        .where((completion) => completion.completed)
        .map((completion) => completion.date)
        .toList(growable: false);

    final stats = HabitProgressStats(
      currentStreak: StreakUtils.currentStreak(
        completionDates: completedDates,
        today: today,
      ),
      longestStreak: StreakUtils.longestStreak(completedDates),
      totalCompletedCount: completedDates.toSet().length,
      completedCountForYear: StreakUtils.completedCountForYear(
        completionDates: completedDates,
        startDate: habit.startDate,
        year: year,
        today: today,
      ),
      validDayCountForYear: StreakUtils.validDayCountForYear(
        startDate: habit.startDate,
        year: year,
        today: today,
      ),
      completionRateForYear: StreakUtils.completionRateForYear(
        completionDates: completedDates,
        startDate: habit.startDate,
        year: year,
        today: today,
      ),
    );
    _logger.debug(
      'LoadHabitProgressStatsUseCase',
      'load success habitId=$habitId current=${stats.currentStreak} '
          'longest=${stats.longestStreak} total=${stats.totalCompletedCount}',
    );
    return stats;
  }
}
