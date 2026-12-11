import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:zodia/core/constants/enums.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/repositories/habit_repository.dart';
import 'package:zodia/domain/usecases/count_habits_completed_on_date_use_case.dart';
import 'package:zodia/domain/usecases/load_active_habit_use_case.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';
import 'package:zodia/domain/usecases/load_habit_completion_dates_for_year_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/domain/usecases/save_habit_order_use_case.dart';
import 'package:zodia/domain/usecases/select_active_habit_use_case.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_bloc.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_event.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_state.dart';

class _MockLoad extends Mock implements LoadHabitsUseCase {}

class _MockLoadActive extends Mock implements LoadActiveHabitUseCase {}

class _MockSelect extends Mock implements SelectActiveHabitUseCase {}

class _MockSaveOrder extends Mock implements SaveHabitOrderUseCase {}

class _MockCount extends Mock implements CountHabitsCompletedOnDateUseCase {}

class _MockRepository extends Mock implements HabitRepository {}

class _MockStats extends Mock implements LoadHabitProgressStatsUseCase {}

class _MockDates extends Mock
    implements LoadHabitCompletionDatesForYearUseCase {}

Habit _habit(String id) => Habit(
  id: id,
  title: 'Habit $id',
  description: null,
  color: '#10B981',
  startDate: DateTime(2026, 4, 1),
  reminderEnabled: false,
  reminderTime: null,
  createdAt: DateTime(2026, 4, 1),
  updatedAt: DateTime(2026, 4, 1),
);

void main() {
  late _MockLoad load;
  late _MockLoadActive loadActive;
  late _MockSelect select;
  late _MockSaveOrder saveOrder;
  late _MockCount count;
  late HabitListBloc bloc;

  setUp(() {
    load = _MockLoad();
    loadActive = _MockLoadActive();
    select = _MockSelect();
    saveOrder = _MockSaveOrder();
    count = _MockCount();
    when(() => load()).thenAnswer((_) async => [_habit('1'), _habit('2')]);
    when(
      () => loadActive(now: any(named: 'now')),
    ).thenAnswer((_) async => _habit('1'));
    when(
      () => count(
        habitIds: any(named: 'habitIds'),
        date: any(named: 'date'),
      ),
    ).thenAnswer((_) async => 1);
    bloc = HabitListBloc(
      loadHabitsUseCase: load,
      loadActiveHabitUseCase: loadActive,
      selectActiveHabitUseCase: select,
      saveHabitOrderUseCase: saveOrder,
      countHabitsCompletedOnDateUseCase: count,
      nowBuilder: () => DateTime(2026, 4, 19, 10),
    );
  });

  tearDown(() => bloc.close());

  Future<HabitListState> settle() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    return bloc.state;
  }

  test('load success exposes habits, active id and completed count', () async {
    bloc.add(const HabitListLoadRequested());
    final state = await settle();

    expect(state.status, HabitListStatus.success);
    expect(state.habits.map((h) => h.id), <String>['1', '2']);
    expect(state.activeHabitId, '1');
    expect(state.completedTodayCount, 1);
  });

  test('load success with no habits is an empty success', () async {
    when(() => load()).thenAnswer((_) async => <Habit>[]);
    when(
      () => loadActive(now: any(named: 'now')),
    ).thenAnswer((_) async => null);
    bloc.add(const HabitListLoadRequested());
    final state = await settle();

    expect(state.status, HabitListStatus.success);
    expect(state.habits, isEmpty);
    expect(state.activeHabitId, isNull);
  });

  test('load failure emits failure with no habits', () async {
    when(() => load()).thenThrow(StateError('db'));
    bloc.add(const HabitListLoadRequested());
    final state = await settle();

    expect(state.status, HabitListStatus.failure);
    expect(state.habits, isEmpty);
  });

  test('selecting a habit stores it; failure keeps the old one', () async {
    when(() => select('2', now: any(named: 'now'))).thenAnswer((_) async {});
    bloc.add(const HabitListLoadRequested());
    await settle();

    bloc.add(const HabitListHabitSelected('2'));
    var state = await settle();
    expect(state.activeHabitId, '2');
    expect(state.selectionStatus, AsyncStatus.success);

    when(() => select('1', now: any(named: 'now'))).thenThrow(StateError('db'));
    bloc.add(const HabitListHabitSelected('1'));
    state = await settle();
    expect(state.activeHabitId, '2');
    expect(state.selectionStatus, AsyncStatus.failure);
  });

  test('taps while a selection is saving are ignored (one pop)', () async {
    final pending = Completer<void>();
    when(
      () => select('2', now: any(named: 'now')),
    ).thenAnswer((_) => pending.future);
    bloc.add(const HabitListLoadRequested());
    await settle();

    bloc.add(const HabitListHabitSelected('2'));
    await settle();
    bloc.add(const HabitListHabitSelected('2'));
    await settle();
    pending.complete();
    final state = await settle();
    expect(state.selectionFeedbackCount, 1);
    verify(() => select('2', now: any(named: 'now'))).called(1);
  });

  test('reorder applies the new order and reports save failures', () async {
    when(() => saveOrder(<String>['2', '1'])).thenAnswer((_) async {});
    bloc.add(const HabitListLoadRequested());
    await settle();

    bloc.add(const HabitListOrderChanged(<String>['2', '1']));
    var state = await settle();
    expect(state.habits.map((h) => h.id), <String>['2', '1']);
    expect(state.orderStatus, AsyncStatus.success);

    when(() => saveOrder(any())).thenThrow(StateError('db'));
    bloc.add(const HabitListOrderChanged(<String>['1', '2']));
    state = await settle();
    expect(state.orderStatus, AsyncStatus.failure);
  });

  test('SaveHabitOrderUseCase persists the order via the repository', () async {
    final repository = _MockRepository();
    when(() => repository.reorderHabits(any())).thenAnswer((_) async {});

    await SaveHabitOrderUseCase(repository)(<String>['b', 'a']);

    verify(() => repository.reorderHabits(<String>['b', 'a'])).called(1);
  });

  test(
    'loads each habit streak and the last 7 days across a year edge',
    () async {
      final stats = _MockStats();
      final dates = _MockDates();
      when(
        () => stats(
          habitId: any(named: 'habitId'),
          year: any(named: 'year'),
          today: any(named: 'today'),
        ),
      ).thenAnswer(
        (_) async => const HabitProgressStats(
          currentStreak: 3,
          longestStreak: 3,
          totalCompletedCount: 3,
          completedCountForYear: 1,
          validDayCountForYear: 2,
          completionRateForYear: 0.5,
        ),
      );
      when(
        () => dates(habitId: any(named: 'habitId'), year: 2025),
      ).thenAnswer((_) async => <DateTime>[DateTime(2025, 12, 31)]);
      when(
        () => dates(habitId: any(named: 'habitId'), year: 2026),
      ).thenAnswer((_) async => <DateTime>[DateTime(2026, 1, 2)]);
      final weekBloc = HabitListBloc(
        loadHabitsUseCase: load,
        loadActiveHabitUseCase: loadActive,
        selectActiveHabitUseCase: select,
        saveHabitOrderUseCase: saveOrder,
        countHabitsCompletedOnDateUseCase: count,
        loadProgressStatsUseCase: stats,
        loadCompletionDatesUseCase: dates,
        nowBuilder: () => DateTime(2026, 1, 2, 10),
      );
      addTearDown(weekBloc.close);

      weekBloc.add(const HabitListLoadRequested());
      final state = await weekBloc.stream.firstWhere(
        (s) => s.status == HabitListStatus.success,
      );

      // Week = 27 Dec .. 2 Jan, oldest first.
      expect(state.habitWeeks['1']?.streak, 3);
      expect(state.habitWeeks['1']?.days, <bool>[
        false,
        false,
        false,
        false,
        true,
        false,
        true,
      ]);
      expect(state.habitWeeks.keys, <String>['1', '2']);
    },
  );
}
