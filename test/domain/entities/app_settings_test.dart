import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/app_settings.dart';

// Locks the nullable selection behavior of the app settings entity.
void main() {
  final updatedAt = DateTime(2026, 4, 10, 8, 30);

  test('reports selected Habit when an id exists', () {
    final settings = AppSettings(
      lastSelectedHabitId: 'habit-1',
      updatedAt: updatedAt,
    );

    expect(settings.hasSelectedHabit, isTrue);
  });

  test('copyWith can clear selected Habit id', () {
    final settings = AppSettings(
      lastSelectedHabitId: 'habit-1',
      updatedAt: updatedAt,
    );

    final copied = settings.copyWith(lastSelectedHabitId: null);

    expect(copied.lastSelectedHabitId, isNull);
    expect(copied.hasSelectedHabit, isFalse);
  });
}
