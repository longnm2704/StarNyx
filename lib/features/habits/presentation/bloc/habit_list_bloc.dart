import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zodia/core/constants/enums.dart';
import 'package:zodia/core/services/app_log_service.dart';
import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/usecases/count_habits_completed_on_date_use_case.dart';
import 'package:zodia/domain/usecases/load_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_completion_dates_for_year_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/domain/usecases/save_habit_order_use_case.dart';
import 'package:zodia/domain/usecases/select_active_habit_use_case.dart';

import 'habit_list_event.dart';
import 'habit_list_state.dart';

/// Owns the full-screen habit list: loading, switching the active habit, and
/// persisting a new display order.
class HabitListBloc extends Bloc<HabitListEvent, HabitListState> {
  HabitListBloc({
    required LoadHabitsUseCase loadHabitsUseCase,
    required LoadActiveHabitUseCase loadActiveHabitUseCase,
    required SelectActiveHabitUseCase selectActiveHabitUseCase,
    required SaveHabitOrderUseCase saveHabitOrderUseCase,
    required CountHabitsCompletedOnDateUseCase
    countHabitsCompletedOnDateUseCase,
    LoadHabitProgressStatsUseCase? loadProgressStatsUseCase,
    LoadHabitCompletionDatesForYearUseCase? loadCompletionDatesUseCase,
    AppLogService logger = const NoOpAppLogService(),
    DateTime Function()? nowBuilder,
  }) : _loadProgressStatsUseCase = loadProgressStatsUseCase,
       _loadCompletionDatesUseCase = loadCompletionDatesUseCase,
       _loadHabitsUseCase = loadHabitsUseCase,
       _loadActiveHabitUseCase = loadActiveHabitUseCase,
       _selectActiveHabitUseCase = selectActiveHabitUseCase,
       _saveHabitOrderUseCase = saveHabitOrderUseCase,
       _countHabitsCompletedOnDateUseCase = countHabitsCompletedOnDateUseCase,
       _logger = logger,
       _nowBuilder = nowBuilder ?? DateTime.now,
       super(const HabitListState()) {
    on<HabitListLoadRequested>(_onLoadRequested);
    on<HabitListReloadRequested>(_onLoadRequested);
    on<HabitListHabitSelected>(_onHabitSelected);
    on<HabitListOrderChanged>(_onOrderChanged);
  }

  final LoadHabitsUseCase _loadHabitsUseCase;
  final LoadActiveHabitUseCase _loadActiveHabitUseCase;
  final SelectActiveHabitUseCase _selectActiveHabitUseCase;
  final SaveHabitOrderUseCase _saveHabitOrderUseCase;
  final CountHabitsCompletedOnDateUseCase _countHabitsCompletedOnDateUseCase;
  final LoadHabitProgressStatsUseCase? _loadProgressStatsUseCase;
  final LoadHabitCompletionDatesForYearUseCase? _loadCompletionDatesUseCase;
  final AppLogService _logger;
  final DateTime Function() _nowBuilder;

  Future<void> _onLoadRequested(
    HabitListEvent event,
    Emitter<HabitListState> emit,
  ) async {
    emit(state.copyWith(status: HabitListStatus.loading));
    final today = DateUtils.nowDate(_nowBuilder());

    try {
      final habits = await _loadHabitsUseCase();
      final active = await _loadActiveHabitUseCase(now: today);
      final completedTodayCount = await _countHabitsCompletedOnDateUseCase(
        habitIds: habits.map((habit) => habit.id).toList(growable: false),
        date: today,
      );
      final habitWeeks = <String, HabitWeek>{
        for (final habit in habits) habit.id: ?await _loadWeek(habit.id, today),
      };
      if (emit.isDone) {
        return;
      }
      emit(
        state.copyWith(
          status: HabitListStatus.success,
          habits: habits,
          activeHabitId: active?.id,
          completedTodayCount: completedTodayCount,
          habitWeeks: habitWeeks,
          selectionStatus: AsyncStatus.idle,
          orderStatus: AsyncStatus.idle,
        ),
      );
    } catch (error, stackTrace) {
      if (emit.isDone) {
        return;
      }
      _logger.error(
        'HabitListBloc',
        'load failed',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          status: HabitListStatus.failure,
          habits: const <Habit>[],
          activeHabitId: null,
          completedTodayCount: 0,
        ),
      );
    }
  }

  /// Streak and last-7-days strip for one habit; null when the use cases are
  /// not wired or the load fails (the card then shows no strip).
  Future<HabitWeek?> _loadWeek(String id, DateTime today) async {
    final loadStats = _loadProgressStatsUseCase;
    final loadDates = _loadCompletionDatesUseCase;
    if (loadStats == null || loadDates == null) return null;
    try {
      final stats = await loadStats(
        habitId: id,
        year: today.year,
        today: today,
      );
      final weekStart = DateUtils.addDays(today, -6);
      final lit = <DateTime>{
        for (final year in <int>{weekStart.year, today.year})
          for (final date in await loadDates(habitId: id, year: year))
            DateUtils.dateOnly(date),
      };
      return (
        streak: stats.currentStreak,
        days: <bool>[
          for (var i = 0; i < 7; i++)
            lit.contains(DateUtils.addDays(weekStart, i)),
        ],
      );
    } catch (error, stackTrace) {
      _logger.error(
        'HabitListBloc',
        'week load failed id=$id',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> _onHabitSelected(
    HabitListHabitSelected event,
    Emitter<HabitListState> emit,
  ) async {
    // A double tap must not select (and pop) twice.
    if (state.selectionStatus == AsyncStatus.inProgress) return;
    if (event.id == state.activeHabitId) {
      emit(
        state.copyWith(
          selectionStatus: AsyncStatus.success,
          selectionFeedbackCount: state.selectionFeedbackCount + 1,
        ),
      );
      return;
    }

    emit(state.copyWith(selectionStatus: AsyncStatus.inProgress));

    try {
      await _selectActiveHabitUseCase(
        event.id,
        now: DateUtils.nowDate(_nowBuilder()),
      );
      if (emit.isDone) {
        return;
      }
      emit(
        state.copyWith(
          activeHabitId: event.id,
          selectionStatus: AsyncStatus.success,
          selectionFeedbackCount: state.selectionFeedbackCount + 1,
        ),
      );
    } catch (error, stackTrace) {
      if (emit.isDone) {
        return;
      }
      _logger.error(
        'HabitListBloc',
        'select failed id=${event.id}',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          selectionStatus: AsyncStatus.failure,
          selectionFeedbackCount: state.selectionFeedbackCount + 1,
        ),
      );
    }
  }

  Future<void> _onOrderChanged(
    HabitListOrderChanged event,
    Emitter<HabitListState> emit,
  ) async {
    final habitsById = <String, Habit>{
      for (final habit in state.habits) habit.id: habit,
    };
    final reordered = <Habit>[
      for (final id in event.orderedIds)
        if (habitsById[id] != null) habitsById[id]!,
    ];

    emit(
      state.copyWith(habits: reordered, orderStatus: AsyncStatus.inProgress),
    );

    try {
      await _saveHabitOrderUseCase(event.orderedIds);
      if (emit.isDone) {
        return;
      }
      emit(
        state.copyWith(
          orderStatus: AsyncStatus.success,
          orderFeedbackCount: state.orderFeedbackCount + 1,
        ),
      );
    } catch (error, stackTrace) {
      if (emit.isDone) {
        return;
      }
      _logger.error(
        'HabitListBloc',
        'save order failed',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          orderStatus: AsyncStatus.failure,
          orderFeedbackCount: state.orderFeedbackCount + 1,
        ),
      );
    }
  }
}
