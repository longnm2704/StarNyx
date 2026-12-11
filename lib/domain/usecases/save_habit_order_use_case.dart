import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';

class SaveHabitOrderUseCase {
  const SaveHabitOrderUseCase(
    this._repository, {
    AppLogService logger = const NoOpAppLogService(),
  }) : _logger = logger;

  final HabitRepository _repository;
  final AppLogService _logger;

  Future<void> call(List<String> orderedIds) async {
    _logger.debug(
      'SaveHabitOrderUseCase',
      'save begin count=${orderedIds.length}',
    );
    await _repository.reorderHabits(orderedIds);
    _logger.debug(
      'SaveHabitOrderUseCase',
      'save success count=${orderedIds.length}',
    );
  }
}
