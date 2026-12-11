import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/app_settings.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/app_settings_repository.dart';

// Resolves the active Habit and repairs stale selection state when needed.
class LoadActiveHabitUseCase {
  const LoadActiveHabitUseCase(
    this._habitRepository,
    this._appSettingsRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final AppSettingsRepository _appSettingsRepository;
  final AppLogService _logger;

  Future<Habit?> call({DateTime? now}) async {
    final settings = await _appSettingsRepository.getAppSettings();
    final selectedId = settings?.lastSelectedHabitId;
    _logger.debug(
      'LoadActiveHabitUseCase',
      'load begin selectedId=$selectedId',
    );

    if (selectedId != null) {
      final selected = await _habitRepository.getHabitById(selectedId);
      if (selected != null) {
        _logger.debug(
          'LoadActiveHabitUseCase',
          'load selected id=${selected.id}',
        );
        return selected;
      }
    }

    final habits = await _habitRepository.getAllHabits();
    if (habits.isEmpty) {
      if (selectedId != null) {
        await _appSettingsRepository.saveAppSettings(
          AppSettings(
            lastSelectedHabitId: null,
            updatedAt: now ?? DateTime.now(),
          ),
        );
      }
      _logger.debug('LoadActiveHabitUseCase', 'load empty');
      return null;
    }

    final fallback = habits.first;
    if (selectedId != fallback.id) {
      await _appSettingsRepository.saveAppSettings(
        AppSettings(
          lastSelectedHabitId: fallback.id,
          updatedAt: now ?? DateTime.now(),
        ),
      );
    }

    _logger.debug('LoadActiveHabitUseCase', 'load fallback id=${fallback.id}');
    return fallback;
  }
}
