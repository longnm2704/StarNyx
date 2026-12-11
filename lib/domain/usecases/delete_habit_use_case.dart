import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/entities/app_settings.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/repositories/app_settings_repository.dart';

// Deletes a Habit and repairs active selection when needed.
class DeleteHabitUseCase {
  const DeleteHabitUseCase(
    this._habitRepository,
    this._appSettingsRepository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _habitRepository;
  final AppSettingsRepository _appSettingsRepository;
  final AppLogService _logger;

  Future<void> call(String id, {DateTime? now}) async {
    _logger.debug('DeleteHabitUseCase', 'delete begin id=$id');
    await _habitRepository.deleteHabitById(id);

    final settings = await _appSettingsRepository.getAppSettings();
    if (settings?.lastSelectedHabitId != id) {
      _logger.debug('DeleteHabitUseCase', 'delete success id=$id');
      return;
    }

    final remainingHabits = await _habitRepository.getAllHabits();
    final fallbackId = remainingHabits.isEmpty
        ? null
        : remainingHabits.first.id;

    await _appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: fallbackId,
        updatedAt: now ?? DateTime.now(),
      ),
    );
    _logger.debug(
      'DeleteHabitUseCase',
      'delete success id=$id fallbackId=$fallbackId',
    );
  }
}
