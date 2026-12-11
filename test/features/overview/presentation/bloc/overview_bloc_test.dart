import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/core/constants/enums.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/load_overview_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/features/overview/presentation/bloc/overview_bloc.dart';
import 'package:zodia/features/overview/presentation/bloc/overview_event.dart';
import 'package:zodia/features/overview/presentation/bloc/overview_state.dart';

void main() {
  test('loads weekly stats and reloads when the range changes', () async {
    final habitRepository = _InMemoryHabitRepository();
    final completionRepository = _InMemoryCompletionRepository();
    await habitRepository.saveHabit(
      Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#DE7B30',
        startDate: DateTime(2026, 4, 1),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      ),
    );
    for (final date in <DateTime>[
      DateTime(2026, 4, 10),
      DateTime(2026, 4, 18),
    ]) {
      await completionRepository.saveCompletion(
        Completion(habitId: 'habit-1', date: date, completed: true),
      );
    }

    final bloc = OverviewBloc(
      loadOverviewStatsUseCase: LoadOverviewStatsUseCase(
        LoadHabitsUseCase(habitRepository),
        completionRepository,
        LoadHabitProgressStatsUseCase(habitRepository, completionRepository),
      ),
      nowBuilder: () => DateTime(2026, 4, 19, 10, 30),
    );
    addTearDown(bloc.close);

    expect(bloc.state.year, 2026);
    expect(bloc.state.range, OverviewRange.week);
    expect(bloc.state.status, OverviewStatus.initial);

    final loadExpectation = expectLater(
      bloc.stream,
      emitsInOrder(<Matcher>[
        isA<OverviewState>().having(
          (OverviewState state) => state.status,
          'status',
          OverviewStatus.loading,
        ),
        isA<OverviewState>()
            .having(
              (OverviewState state) => state.status,
              'status',
              OverviewStatus.success,
            )
            .having(
              (OverviewState state) => state.range,
              'range',
              OverviewRange.week,
            )
            .having(
              (OverviewState state) => state.stats?.totalLitDays,
              'totalLitDays',
              1,
            )
            .having(
              (OverviewState state) => state.stats?.totalValidDays,
              'totalValidDays',
              7,
            )
            .having(
              (OverviewState state) => state.stats?.rangeStart,
              'rangeStart',
              DateTime(2026, 4, 13),
            ),
      ]),
    );
    bloc.add(const OverviewLoadRequested());
    await loadExpectation;

    final rangeExpectation = expectLater(
      bloc.stream,
      emitsInOrder(<Matcher>[
        isA<OverviewState>().having(
          (OverviewState state) => state.range,
          'range',
          OverviewRange.month,
        ),
        isA<OverviewState>()
            .having(
              (OverviewState state) => state.status,
              'status',
              OverviewStatus.success,
            )
            .having(
              (OverviewState state) => state.range,
              'range',
              OverviewRange.month,
            )
            .having(
              (OverviewState state) => state.stats?.totalLitDays,
              'totalLitDays',
              2,
            )
            .having(
              (OverviewState state) => state.stats?.totalValidDays,
              'totalValidDays',
              19,
            )
            .having(
              (OverviewState state) => state.stats?.rangeStart,
              'rangeStart',
              DateTime(2026, 4, 1),
            ),
      ]),
    );
    bloc.add(const OverviewRangeChanged(OverviewRange.month));
    await rangeExpectation;

    expect(bloc.state.range, OverviewRange.month);
    expect(bloc.state.year, 2026);
  });

  test('emits failure when stats cannot be loaded', () async {
    final failingRepository = _FailingHabitRepository();
    final completionRepository = _InMemoryCompletionRepository();
    final bloc = OverviewBloc(
      loadOverviewStatsUseCase: LoadOverviewStatsUseCase(
        LoadHabitsUseCase(failingRepository),
        completionRepository,
        LoadHabitProgressStatsUseCase(failingRepository, completionRepository),
      ),
      nowBuilder: () => DateTime(2026, 4, 19),
    );
    addTearDown(bloc.close);

    final expectation = expectLater(
      bloc.stream,
      emitsInOrder(<Matcher>[
        isA<OverviewState>().having(
          (OverviewState state) => state.status,
          'status',
          OverviewStatus.loading,
        ),
        isA<OverviewState>()
            .having(
              (OverviewState state) => state.status,
              'status',
              OverviewStatus.failure,
            )
            .having((OverviewState state) => state.stats, 'stats', isNull),
      ]),
    );
    bloc.add(const OverviewLoadRequested());
    await expectation;
  });

  test('reload keeps the previous stats while loading', () async {
    final habitRepository = _InMemoryHabitRepository();
    final completionRepository = _InMemoryCompletionRepository();
    final bloc = OverviewBloc(
      loadOverviewStatsUseCase: LoadOverviewStatsUseCase(
        LoadHabitsUseCase(habitRepository),
        completionRepository,
        LoadHabitProgressStatsUseCase(habitRepository, completionRepository),
      ),
      nowBuilder: () => DateTime(2026, 4, 19),
    );
    addTearDown(bloc.close);
    bloc.add(const OverviewLoadRequested());
    await bloc.stream.firstWhere((s) => s.status == OverviewStatus.success);
    final loaded = bloc.state.stats;
    expect(loaded, isNotNull);

    final states = <OverviewState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const OverviewReloadRequested());
    await bloc.stream.firstWhere((s) => s.status == OverviewStatus.success);
    await sub.cancel();
    expect(states.first.status, OverviewStatus.loading);
    expect(states.first.stats, loaded);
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
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Stream<List<Habit>> watchAllHabits() {
    throw UnimplementedError();
  }
}

class _FailingHabitRepository implements HabitRepository {
  @override
  Future<void> deleteHabitById(String id) async {}

  @override
  Future<List<Habit>> getAllHabits() {
    throw StateError('database unavailable');
  }

  @override
  Future<Habit?> getHabitById(String id) async => null;

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Future<void> saveHabit(Habit habit) async {}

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
