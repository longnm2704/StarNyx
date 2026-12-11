import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/usecases/use_case_validation.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/domain/usecases/save_habit_order_use_case.dart';
import 'package:zodia/features/home/presentation/bloc/home_bloc.dart';
import 'package:zodia/domain/usecases/toggle_completion_use_case.dart';
import 'package:zodia/features/home/presentation/bloc/home_event.dart';
import 'package:zodia/domain/usecases/load_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/select_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_completion_dates_for_year_use_case.dart';

void main() {
  late _MockLoadHabitsUseCase loadHabitsUseCase;
  late _MockLoadActiveHabitUseCase loadActiveHabitUseCase;
  late _MockSelectActiveHabitUseCase selectActiveHabitUseCase;
  late _MockLoadHabitProgressStatsUseCase loadHabitProgressStatsUseCase;
  late _MockLoadHabitCompletionDatesForYearUseCase
  loadHabitCompletionDatesForYearUseCase;
  late _MockToggleCompletionUseCase toggleCompletionUseCase;
  late _MockSaveHabitOrderUseCase saveHabitOrderUseCase;

  setUpAll(() {
    registerFallbackValue(DateTime(2026, 4, 14));
    registerFallbackValue(<String>[]);
  });

  setUp(() {
    loadHabitsUseCase = _MockLoadHabitsUseCase();
    loadActiveHabitUseCase = _MockLoadActiveHabitUseCase();
    selectActiveHabitUseCase = _MockSelectActiveHabitUseCase();
    loadHabitProgressStatsUseCase = _MockLoadHabitProgressStatsUseCase();
    loadHabitCompletionDatesForYearUseCase =
        _MockLoadHabitCompletionDatesForYearUseCase();
    toggleCompletionUseCase = _MockToggleCompletionUseCase();
    saveHabitOrderUseCase = _MockSaveHabitOrderUseCase();
  });

  test('load requested emits success with habits and active id', () async {
    final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    expect(bloc.state.status, HomeStatus.success);
    expect(bloc.state.habits, habits);
    expect(bloc.state.activeHabitId, '1');
    expect(bloc.state.selectedDate, DateTime(2026, 4, 14));
    expect(bloc.state.viewedYear, 2026);
    expect(bloc.state.progressStats, _stats());
    expect(bloc.state.completedDatesForViewedYear, <DateTime>[
      DateTime(2026, 4, 13),
    ]);
  });

  test('load requested emits failure when loading throws', () async {
    when(() => loadHabitsUseCase()).thenThrow(Exception('db fail'));
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    expect(bloc.state.status, HomeStatus.failure);
    expect(bloc.state.habits, isEmpty);
  });

  test(
    'select day, move previous/next day, and jump today update selection',
    () async {
      final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
      when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
      when(
        () => loadActiveHabitUseCase(now: any(named: 'now')),
      ).thenAnswer((_) async => habits.first);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats());
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
      final bloc = HomeBloc(
        loadHabitsUseCase: loadHabitsUseCase,
        loadActiveHabitUseCase: loadActiveHabitUseCase,
        selectActiveHabitUseCase: selectActiveHabitUseCase,
        loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
        loadHabitCompletionDatesForYearUseCase:
            loadHabitCompletionDatesForYearUseCase,
        toggleCompletionUseCase: toggleCompletionUseCase,
        nowBuilder: () => DateTime(2026, 4, 14),
      );

      bloc.add(const HomeLoadRequested());
      await pumpEventQueue(times: 10);

      bloc.add(HomeDaySelected(DateTime(2026, 4, 12, 23, 59)));
      await pumpEventQueue(times: 10);
      expect(bloc.state.selectedDate, DateTime(2026, 4, 12));

      bloc.add(const HomeJumpToTodayRequested());
      await pumpEventQueue(times: 10);
      expect(bloc.state.selectedDate, DateTime(2026, 4, 14));
      expect(bloc.state.viewedYear, 2026);
    },
  );

  test(
    'change year updates viewed year and reloads year-scoped data',
    () async {
      final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
      when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
      when(
        () => loadActiveHabitUseCase(now: any(named: 'now')),
      ).thenAnswer((_) async => habits.first);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats());
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2025,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats(currentStreak: 2));
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2025),
      ).thenAnswer((_) async => <DateTime>[DateTime(2025, 12, 31)]);
      final bloc = HomeBloc(
        loadHabitsUseCase: loadHabitsUseCase,
        loadActiveHabitUseCase: loadActiveHabitUseCase,
        selectActiveHabitUseCase: selectActiveHabitUseCase,
        loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
        loadHabitCompletionDatesForYearUseCase:
            loadHabitCompletionDatesForYearUseCase,
        toggleCompletionUseCase: toggleCompletionUseCase,
        nowBuilder: () => DateTime(2026, 4, 14),
      );

      bloc.add(const HomeLoadRequested());
      await pumpEventQueue(times: 10);

      bloc.add(const HomeYearChanged(2025));
      await pumpEventQueue(times: 10);

      expect(bloc.state.viewedYear, 2025);
      expect(bloc.state.selectedDate.year, 2025);
      expect(bloc.state.progressStats, _stats(currentStreak: 2));
      expect(bloc.state.completedDatesForViewedYear, <DateTime>[
        DateTime(2025, 12, 31),
      ]);
    },
  );

  test(
    'reload keeps selected day and viewed year instead of resetting to today',
    () async {
      final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
      when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
      when(
        () => loadActiveHabitUseCase(now: any(named: 'now')),
      ).thenAnswer((_) async => habits.first);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats());
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2025,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats(currentStreak: 2));
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2025),
      ).thenAnswer((_) async => <DateTime>[DateTime(2025, 12, 31)]);
      final bloc = HomeBloc(
        loadHabitsUseCase: loadHabitsUseCase,
        loadActiveHabitUseCase: loadActiveHabitUseCase,
        selectActiveHabitUseCase: selectActiveHabitUseCase,
        loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
        loadHabitCompletionDatesForYearUseCase:
            loadHabitCompletionDatesForYearUseCase,
        toggleCompletionUseCase: toggleCompletionUseCase,
        nowBuilder: () => DateTime(2026, 4, 14),
      );

      bloc.add(const HomeLoadRequested());
      await pumpEventQueue(times: 10);

      bloc.add(HomeDaySelected(DateTime(2025, 12, 31)));
      await pumpEventQueue(times: 10);
      expect(bloc.state.selectedDate, DateTime(2025, 12, 31));
      expect(bloc.state.viewedYear, 2025);

      bloc.add(const HomeReloadRequested());
      await pumpEventQueue(times: 10);

      expect(bloc.state.selectedDate, DateTime(2025, 12, 31));
      expect(bloc.state.viewedYear, 2025);
      expect(bloc.state.progressStats, _stats(currentStreak: 2));
      expect(bloc.state.completedDatesForViewedYear, <DateTime>[
        DateTime(2025, 12, 31),
      ]);
    },
  );

  test('reload refreshes in place and follows today after midnight', () async {
    var activeId = '1';
    final habits = <Habit>[
      _habit(id: '1', title: 'Hydrate'),
      _habit(id: '2', title: 'Read'),
    ];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.firstWhere((s) => s.id == activeId));
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: any(named: 'habitId'),
        year: any(named: 'year'),
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(
        habitId: any(named: 'habitId'),
        year: any(named: 'year'),
      ),
    ).thenAnswer((_) async => <DateTime>[]);
    var now = DateTime(2026, 4, 14, 23, 50);
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => now,
    );
    addTearDown(bloc.close);
    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);
    expect(bloc.state.activeHabitId, '1');

    // Active habit switched elsewhere (e.g. habit list opened from Journal).
    activeId = '2';
    now = DateTime(2026, 4, 15, 0, 5);
    final statuses = <HomeStatus>[];
    final sub = bloc.stream.listen((s) => statuses.add(s.status));
    bloc.add(const HomeReloadRequested());
    await pumpEventQueue(times: 10);
    await sub.cancel();

    expect(statuses, isNot(contains(HomeStatus.loading)));
    expect(bloc.state.activeHabitId, '2');
    expect(bloc.state.selectedDate, DateTime(2026, 4, 15));
  });

  test(
    'latest year change wins when year requests complete out of order',
    () async {
      final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
      final year2025Stats = Completer<HabitProgressStats>();
      final year2025Dates = Completer<List<DateTime>>();
      when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
      when(
        () => loadActiveHabitUseCase(now: any(named: 'now')),
      ).thenAnswer((_) async => habits.first);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats());
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2025,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) => year2025Stats.future);
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2025),
      ).thenAnswer((_) => year2025Dates.future);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2024,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats(currentStreak: 4));
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2024),
      ).thenAnswer((_) async => <DateTime>[DateTime(2024, 12, 31)]);
      final bloc = HomeBloc(
        loadHabitsUseCase: loadHabitsUseCase,
        loadActiveHabitUseCase: loadActiveHabitUseCase,
        selectActiveHabitUseCase: selectActiveHabitUseCase,
        loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
        loadHabitCompletionDatesForYearUseCase:
            loadHabitCompletionDatesForYearUseCase,
        toggleCompletionUseCase: toggleCompletionUseCase,
        nowBuilder: () => DateTime(2026, 4, 14),
      );

      bloc.add(const HomeLoadRequested());
      await pumpEventQueue(times: 10);

      bloc.add(const HomeYearChanged(2025));
      bloc.add(const HomeYearChanged(2024));
      await pumpEventQueue(times: 10);

      year2025Stats.complete(_stats(currentStreak: 2));
      year2025Dates.complete(<DateTime>[DateTime(2025, 12, 31)]);
      await pumpEventQueue(times: 10);

      expect(bloc.state.viewedYear, 2024);
      expect(bloc.state.selectedDate.year, 2024);
      expect(bloc.state.progressStats, _stats(currentStreak: 4));
      expect(bloc.state.completedDatesForViewedYear, <DateTime>[
        DateTime(2024, 12, 31),
      ]);
    },
  );

  test('select requested persists active habit and reloads data', () async {
    final before = <Habit>[
      _habit(id: '1', title: 'Hydrate'),
      _habit(id: '2', title: 'Stretch'),
    ];
    final after = <Habit>[
      _habit(id: '1', title: 'Hydrate'),
      _habit(id: '2', title: 'Stretch'),
    ];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => before);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => before.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    when(
      () => selectActiveHabitUseCase('2', now: any(named: 'now')),
    ).thenAnswer((_) async {});
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    when(() => loadHabitsUseCase()).thenAnswer((_) async => after);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => after[1]);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '2',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats(currentStreak: 5));
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '2', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 14)]);

    bloc.add(const HomeActiveHabitSelected('2'));
    await pumpEventQueue(times: 10);

    expect(bloc.state.status, HomeStatus.success);
    expect(bloc.state.activeHabitId, '2');
    expect(bloc.state.selectionStatus, AsyncStatus.success);
    expect(bloc.state.selectionFeedbackCount, 1);
    expect(bloc.state.progressStats, _stats(currentStreak: 5));
    verify(
      () => selectActiveHabitUseCase('2', now: any(named: 'now')),
    ).called(1);
  });

  test('select requested emits selection failure and keeps data', () async {
    final habits = <Habit>[
      _habit(id: '1', title: 'Hydrate'),
      _habit(id: '2', title: 'Stretch'),
    ];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    when(
      () => selectActiveHabitUseCase('2', now: any(named: 'now')),
    ).thenThrow(StateError('missing'));
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    bloc.add(const HomeActiveHabitSelected('2'));
    await pumpEventQueue(times: 10);

    expect(bloc.state.status, HomeStatus.success);
    expect(bloc.state.activeHabitId, '1');
    expect(bloc.state.selectionStatus, AsyncStatus.failure);
    expect(bloc.state.selectionFeedbackCount, 1);
  });

  test(
    'toggle completion refreshes state and emits success feedback',
    () async {
      final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
      when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
      when(
        () => loadActiveHabitUseCase(now: any(named: 'now')),
      ).thenAnswer((_) async => habits.first);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats());
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
      when(
        () => toggleCompletionUseCase(
          habitId: '1',
          date: DateTime(2026, 4, 14),
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => true);
      when(
        () => loadHabitProgressStatsUseCase(
          habitId: '1',
          year: 2026,
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) async => _stats(currentStreak: 7));
      when(
        () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 14)]);
      final bloc = HomeBloc(
        loadHabitsUseCase: loadHabitsUseCase,
        loadActiveHabitUseCase: loadActiveHabitUseCase,
        selectActiveHabitUseCase: selectActiveHabitUseCase,
        loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
        loadHabitCompletionDatesForYearUseCase:
            loadHabitCompletionDatesForYearUseCase,
        toggleCompletionUseCase: toggleCompletionUseCase,
        nowBuilder: () => DateTime(2026, 4, 14),
      );

      bloc.add(const HomeLoadRequested());
      await pumpEventQueue(times: 10);

      bloc.add(const HomeCompletionToggled());
      await pumpEventQueue(times: 10);

      expect(bloc.state.completionStatus, AsyncStatus.success);
      expect(bloc.state.completionFeedbackCount, 1);
      expect(bloc.state.progressStats, _stats(currentStreak: 7));
      expect(bloc.state.completedDatesForViewedYear, <DateTime>[
        DateTime(2026, 4, 14),
      ]);
    },
  );

  test('toggle completion is blocked for dates before start date', () async {
    final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);
    bloc.add(HomeDaySelected(DateTime(2026, 4, 9)));
    await pumpEventQueue(times: 10);

    bloc.add(const HomeCompletionToggled());
    await pumpEventQueue(times: 10);

    expect(bloc.state.completionStatus, AsyncStatus.failure);
    expect(bloc.state.completionFeedbackCount, 1);
    verifyNever(
      () => toggleCompletionUseCase(
        habitId: any(named: 'habitId'),
        date: any(named: 'date'),
        today: any(named: 'today'),
      ),
    );
  });

  test('toggle completion is blocked for future dates', () async {
    final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);
    bloc.add(HomeDaySelected(DateTime(2026, 4, 15)));
    await pumpEventQueue(times: 10);

    bloc.add(const HomeCompletionToggled());
    await pumpEventQueue(times: 10);

    expect(bloc.state.completionStatus, AsyncStatus.failure);
    expect(bloc.state.completionFeedbackCount, 1);
    verifyNever(
      () => toggleCompletionUseCase(
        habitId: any(named: 'habitId'),
        date: any(named: 'date'),
        today: any(named: 'today'),
      ),
    );
  });

  test('toggle completion is blocked for dates older than 7 days', () async {
    final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);
    bloc.add(HomeDaySelected(DateTime(2026, 4, 7)));
    await pumpEventQueue(times: 10);

    bloc.add(const HomeCompletionToggled());
    await pumpEventQueue(times: 10);

    expect(bloc.state.completionStatus, AsyncStatus.failure);
    expect(bloc.state.completionFeedbackCount, 1);
    verifyNever(
      () => toggleCompletionUseCase(
        habitId: any(named: 'habitId'),
        date: any(named: 'date'),
        today: any(named: 'today'),
      ),
    );
  });

  test('toggle completion emits failure feedback on 7-day lock', () async {
    final habits = <Habit>[_habit(id: '1', title: 'Hydrate')];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[DateTime(2026, 4, 13)]);
    when(
      () => toggleCompletionUseCase(
        habitId: '1',
        date: DateTime(2026, 4, 14),
        today: any(named: 'today'),
      ),
    ).thenThrow(
      const UseCaseValidationException(
        code: UseCaseValidationCode.completionEditWindowExpired,
        message: 'Completion can only be edited within the last 7 days.',
      ),
    );
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    bloc.add(const HomeCompletionToggled());
    await pumpEventQueue(times: 10);

    expect(bloc.state.completionStatus, AsyncStatus.failure);
    expect(bloc.state.completionFeedbackCount, 1);
    expect(bloc.state.progressStats, _stats());
  });

  test('reorder saves order and updates state immediately', () async {
    final habits = <Habit>[
      _habit(id: '1', title: 'One', displayOrder: 0),
      _habit(id: '2', title: 'Two', displayOrder: 1),
      _habit(id: '3', title: 'Three', displayOrder: 2),
    ];
    when(() => loadHabitsUseCase()).thenAnswer((_) async => habits);
    when(
      () => loadActiveHabitUseCase(now: any(named: 'now')),
    ).thenAnswer((_) async => habits.first);
    when(
      () => loadHabitProgressStatsUseCase(
        habitId: '1',
        year: 2026,
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => _stats());
    when(
      () => loadHabitCompletionDatesForYearUseCase(habitId: '1', year: 2026),
    ).thenAnswer((_) async => <DateTime>[]);
    when(() => saveHabitOrderUseCase(any())).thenAnswer((_) async {});
    final bloc = HomeBloc(
      loadHabitsUseCase: loadHabitsUseCase,
      loadActiveHabitUseCase: loadActiveHabitUseCase,
      selectActiveHabitUseCase: selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: toggleCompletionUseCase,
      saveHabitOrderUseCase: saveHabitOrderUseCase,
      nowBuilder: () => DateTime(2026, 4, 14),
    );

    bloc.add(const HomeLoadRequested());
    await pumpEventQueue(times: 10);

    bloc.add(const HomeHabitOrderChanged(<String>['3', '1', '2']));
    await pumpEventQueue(times: 5);

    final capturedOrder = verify(
      () => saveHabitOrderUseCase(captureAny()),
    ).captured.single;
    expect(capturedOrder, <String>['3', '1', '2']);
    expect(bloc.state.habits.map((item) => item.id), <String>['3', '1', '2']);
    expect(bloc.state.habits.map((item) => item.displayOrder), <int>[0, 1, 2]);
    expect(bloc.state.activeHabitId, '1');
    verifyNever(() => selectActiveHabitUseCase(any(), now: any(named: 'now')));
  });
}

Habit _habit({
  required String id,
  required String title,
  int displayOrder = 0,
}) {
  return Habit(
    id: id,
    title: title,
    description: null,
    color: '#2360E9',
    startDate: DateTime(2026, 4, 10),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: DateTime(2026, 4, 10, 8),
    updatedAt: DateTime(2026, 4, 10, 8),
    displayOrder: displayOrder,
  );
}

class _MockLoadHabitsUseCase extends Mock implements LoadHabitsUseCase {}

class _MockLoadActiveHabitUseCase extends Mock
    implements LoadActiveHabitUseCase {}

class _MockSelectActiveHabitUseCase extends Mock
    implements SelectActiveHabitUseCase {}

class _MockLoadHabitProgressStatsUseCase extends Mock
    implements LoadHabitProgressStatsUseCase {}

class _MockLoadHabitCompletionDatesForYearUseCase extends Mock
    implements LoadHabitCompletionDatesForYearUseCase {}

class _MockToggleCompletionUseCase extends Mock
    implements ToggleCompletionUseCase {}

class _MockSaveHabitOrderUseCase extends Mock
    implements SaveHabitOrderUseCase {}

HabitProgressStats _stats({int currentStreak = 6}) {
  return HabitProgressStats(
    currentStreak: currentStreak,
    longestStreak: 12,
    totalCompletedCount: 50,
    completedCountForYear: 20,
    validDayCountForYear: 100,
    completionRateForYear: 0.2,
  );
}
