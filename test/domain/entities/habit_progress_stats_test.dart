import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';

// Locks the value semantics of the aggregated progress stats model.
void main() {
  test('supports value equality', () {
    const first = HabitProgressStats(
      currentStreak: 3,
      longestStreak: 8,
      totalCompletedCount: 12,
      completedCountForYear: 10,
      validDayCountForYear: 20,
      completionRateForYear: 0.5,
    );
    const second = HabitProgressStats(
      currentStreak: 3,
      longestStreak: 8,
      totalCompletedCount: 12,
      completedCountForYear: 10,
      validDayCountForYear: 20,
      completionRateForYear: 0.5,
    );

    expect(first, second);
  });
}
