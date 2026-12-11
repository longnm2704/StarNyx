import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/app_settings.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/app_settings_repository.dart';

// Persists which Habit should be restored as the active one.
class SelectActiveHabitUseCase {
  const SelectActiveHabitUseCase(
    this._habitRepository,
    this._appSettingsRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final AppSettingsRepository _appSettingsRepository;
  final AppLogService _logger;

  Future<void> call(String id, {DateTime? now}) async {
    _logger.debug('SelectActiveHabitUseCase', 'select begin id=$id');
    final habit = await _habitRepository.getHabitById(id);
    if (habit == null) {
      throw StateError('Habit with id $id was not found.');
    }

    await _appSettingsRepository.saveAppSettings(
      AppSettings(lastSelectedHabitId: id, updatedAt: now ?? DateTime.now()),
    );
    _logger.debug('SelectActiveHabitUseCase', 'select success id=$id');
  }
}
