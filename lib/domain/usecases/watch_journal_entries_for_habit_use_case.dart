import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/journal_entry.dart';
import 'package:zodia/domain/repositories/journal_entry_repository.dart';

// Streams journal entries for one Habit.
class WatchJournalEntriesForHabitUseCase {
  const WatchJournalEntriesForHabitUseCase(
    this._repository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final JournalEntryRepository _repository;
  final AppLogService _logger;

  Stream<List<JournalEntry>> call(String habitId) {
    _logger.debug(
      'WatchJournalEntriesForHabitUseCase',
      'watch begin habitId=$habitId',
    );
    return _repository.watchJournalEntriesForHabit(habitId);
  }
}
