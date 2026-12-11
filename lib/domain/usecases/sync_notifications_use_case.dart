import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';

/// Synchronizes notification schedules with current Habit reminder settings.
class SyncNotificationsUseCase {
  const SyncNotificationsUseCase(
    this._notificationService,
    this._habitRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final NotificationService _notificationService;
  final HabitRepository _habitRepository;
  final AppLogService _logger;

  /// Sync schedule for a single saved Habit.
  Future<void> onHabitSaved(Habit habit) async {
    _logger.debug(
      'SyncNotificationsUseCase',
      'sync saved begin id=${habit.id} hasReminder=${habit.hasReminder} '
          'reminderTime=${habit.reminderTime}',
    );
    try {
      if (habit.hasReminder) {
        await _notificationService.updateReminder(habit);
        _logger.debug(
          'SyncNotificationsUseCase',
          'update reminder success id=${habit.id}',
        );
        return;
      }

      await _notificationService.cancelReminder(habit.id);
      _logger.debug(
        'SyncNotificationsUseCase',
        'cancel reminder success id=${habit.id}',
      );
    } catch (error, stackTrace) {
      _logger.error(
        'SyncNotificationsUseCase',
        'sync saved failed id=${habit.id}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Remove schedule when a Habit is deleted.
  Future<void> onHabitDeleted(String habitId) async {
    _logger.debug('SyncNotificationsUseCase', 'delete sync begin id=$habitId');
    await _notificationService.cancelReminder(habitId);
    _logger.debug(
      'SyncNotificationsUseCase',
      'delete sync success id=$habitId',
    );
  }

  /// Cancel every schedule (used by delete-all).
  Future<void> cancelAll() async {
    _logger.debug('SyncNotificationsUseCase', 'cancel all');
    await _notificationService.cancelAllReminders();
  }

  /// Rebuild all schedules from local data (used after import).
  Future<void> rebuildAllFromLocalData() async {
    _logger.debug('SyncNotificationsUseCase', 'rebuild all begin');
    await _notificationService.cancelAllReminders();
    final habits = await _habitRepository.getAllHabits();

    for (final habit in habits) {
      if (!habit.hasReminder) {
        continue;
      }
      await _notificationService.createReminder(habit);
    }
    _logger.debug(
      'SyncNotificationsUseCase',
      'rebuild all success habits=${habits.length}',
    );
  }
}
