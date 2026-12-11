import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';

// Covers the main stats aggregation use case used by the future home screen.
void main() {
  test('aggregates streak and completion rate metrics for one Habit', () async {
    final habitRepository = _InMemoryHabitRepository();
    final completionRepository = _InMemoryCompletionRepository();
    final habit = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 5),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 5, 8),
      updatedAt: DateTime(2026, 4, 5, 8),
    );

    await habitRepository.saveHabit(habit);
    await completionRepository.saveCompletion(
      Completion(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 7),
        completed: true,
      ),
    );
    await completionRepository.saveCompletion(
      Completion(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 8),
        completed: true,
      ),
    );
    await completionRepository.saveCompletion(
      Completion(
        habitId: 'habit-1',
        date: DateTime(2026, 4, 9),
        completed: true,
      ),
    );

    final useCase = LoadHabitProgressStatsUseCase(
      habitRepository,
      completionRepository,
    );
    final stats = await useCase(
      habitId: 'habit-1',
      year: 2026,
      today: DateTime(2026, 4, 10),
    );

    expect(stats.currentStreak, 3);
    expect(stats.longestStreak, 3);
    expect(stats.totalCompletedCount, 3);
    expect(stats.completedCountForYear, 3);
    expect(stats.validDayCountForYear, 6);
    expect(stats.completionRateForYear, closeTo(0.5, 0.0001));
  });

  test('throws when the requested Habit does not exist', () async {
    final useCase = LoadHabitProgressStatsUseCase(
      _InMemoryHabitRepository(),
      _InMemoryCompletionRepository(),
    );

    expect(
      () =>
          useCase(habitId: 'missing', year: 2026, today: DateTime(2026, 4, 10)),
      throwsA(isA<StateError>()),
    );
  });
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    return _items.values.toList(growable: false);
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Stream<List<Habit>> watchAllHabits() {
    throw UnimplementedError();
  }
}

class _InMemoryCompletionRepository implements CompletionRepository {
  final Map<String, Completion> _items = <String, Completion>{};

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    _items.remove(_key(habitId, date));
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {
    _items.removeWhere((key, value) => value.habitId == habitId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _items[_key(habitId, date)];
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) async {
    return _items.values
        .where((item) => item.habitId == habitId)
        .toList(growable: false);
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _items[_key(completion.habitId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) {
    throw UnimplementedError();
  }
}

String _key(String habitId, DateTime date) {
  return '$habitId:${date.toIso8601String()}';
}
