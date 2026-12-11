import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zodia/core/utils/date_utils.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/domain/usecases/save_habit_order_use_case.dart';
import 'package:zodia/domain/usecases/toggle_completion_use_case.dart';
import 'package:zodia/features/home/presentation/bloc/home_event.dart';
import 'package:zodia/features/home/presentation/bloc/home_state.dart';
import 'package:zodia/domain/usecases/load_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/select_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_completion_dates_for_year_use_case.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required LoadHabitsUseCase loadHabitsUseCase,
    required LoadActiveHabitUseCase loadActiveHabitUseCase,
    required SelectActiveHabitUseCase selectActiveHabitUseCase,
    required LoadHabitProgressStatsUseCase loadHabitProgressStatsUseCase,
    required LoadHabitCompletionDatesForYearUseCase
    loadHabitCompletionDatesForYearUseCase,
    required ToggleCompletionUseCase toggleCompletionUseCase,
    SaveHabitOrderUseCase? saveHabitOrderUseCase,
    AppLogService logger = const NoOpAppLogService(),
    DateTime Function()? nowBuilder,
  }) : _loadHabitsUseCase = loadHabitsUseCase,
       _loadActiveHabitUseCase = loadActiveHabitUseCase,
       _selectActiveHabitUseCase = selectActiveHabitUseCase,
       _loadHabitProgressStatsUseCase = loadHabitProgressStatsUseCase,
       _loadHabitCompletionDatesForYearUseCase =
           loadHabitCompletionDatesForYearUseCase,
       _toggleCompletionUseCase = toggleCompletionUseCase,
       _saveHabitOrderUseCase = saveHabitOrderUseCase,
       _logger = logger,
       _nowBuilder = nowBuilder ?? DateTime.now,
       super(HomeState.initial()) {
    on<HomeLoadRequested>(_onLoadRequested);
    on<HomeReloadRequested>(_onLoadRequested);
    on<HomeActiveHabitSelected>(_onActiveHabitSelected);
    on<HomeDaySelected>(_onDaySelected);
    on<HomeJumpToTodayRequested>(_onJumpToTodayRequested);
    on<HomeYearChanged>(_onYearChanged);
    on<HomeCompletionToggled>(_onCompletionToggled);
    on<HomeHabitOrderChanged>(_onHabitOrderChanged);
  }

  final LoadHabitsUseCase _loadHabitsUseCase;
  final LoadActiveHabitUseCase _loadActiveHabitUseCase;
  final SelectActiveHabitUseCase _selectActiveHabitUseCase;
  final LoadHabitProgressStatsUseCase _loadHabitProgressStatsUseCase;
  final LoadHabitCompletionDatesForYearUseCase
  _loadHabitCompletionDatesForYearUseCase;
  final ToggleCompletionUseCase _toggleCompletionUseCase;
  final SaveHabitOrderUseCase? _saveHabitOrderUseCase;
  final AppLogService _logger;
  final DateTime Function() _nowBuilder;
  int _latestDataRequestId = 0;

  /// The "today" of the last load, to notice the date rolling over.
  DateTime? _loadedToday;

  Future<void> _onLoadRequested(
    HomeEvent event,
    Emitter<HomeState> emit,
  ) async {
    final today = DateUtils.nowDate(_nowBuilder());
    final context = _resolveLoadContext(event: event, today: today);
    _loadedToday = today;
    // A reload of a screen already showing data refreshes in place instead of
    // flashing the loading skeleton.
    final silent =
        event is HomeReloadRequested && state.status == HomeStatus.success;
    final requestId = _nextDataRequestId();
    _logger.debug(
      'HomeBloc',
      'load begin event=${event.runtimeType} requestId=$requestId '
          'selectedDate=${context.selectedDate} viewedYear=${context.viewedYear}',
    );
    if (!silent) {
      emit(
        state.copyWith(
          status: HomeStatus.loading,
          selectionStatus: AsyncStatus.idle,
          completionStatus: AsyncStatus.idle,
          selectedDate: context.selectedDate,
          viewedYear: context.viewedYear,
        ),
      );
    }

    try {
      final habits = await _loadHabitsUseCase();
      final activeHabit = await _loadActiveHabitUseCase(now: today);
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        _logger.debug('HomeBloc', 'load ignored stale requestId=$requestId');
        return;
      }
      if (!silent) {
        emit(
          state.copyWith(
            status: HomeStatus.loading,
            habits: habits,
            activeHabitId: activeHabit?.id,
          ),
        );
      }

      final data = await _loadHomeDataForActiveHabit(
        habits: habits,
        activeHabit: activeHabit,
        viewedYear: context.viewedYear,
        today: today,
      );
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        _logger.debug('HomeBloc', 'load ignored stale requestId=$requestId');
        return;
      }
      _logger.debug(
        'HomeBloc',
        'load success requestId=$requestId habits=${data.habits.length} '
            'activeId=${data.activeHabit?.id}',
      );
      emit(
        state.copyWith(
          status: HomeStatus.success,
          selectionStatus: AsyncStatus.idle,
          completionStatus: AsyncStatus.idle,
          habits: data.habits,
          activeHabitId: data.activeHabit?.id,
          selectedDate: context.selectedDate,
          viewedYear: context.viewedYear,
          progressStats: data.progressStats,
          completedDatesForViewedYear: data.completedDatesForViewedYear,
        ),
      );
    } catch (error, stackTrace) {
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.error(
        'HomeBloc',
        'load failed requestId=$requestId',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          status: HomeStatus.failure,
          selectionStatus: AsyncStatus.idle,
          completionStatus: AsyncStatus.idle,
          habits: const <Habit>[],
          activeHabitId: null,
          progressStats: null,
          completedDatesForViewedYear: const <DateTime>[],
        ),
      );
    }
  }

  Future<void> _onActiveHabitSelected(
    HomeActiveHabitSelected event,
    Emitter<HomeState> emit,
  ) async {
    final today = DateUtils.nowDate(_nowBuilder());
    final requestId = _nextDataRequestId();
    _logger.debug(
      'HomeBloc',
      'select active begin id=${event.id} requestId=$requestId',
    );
    emit(
      state.copyWith(
        selectionStatus: AsyncStatus.inProgress,
        lastSelectionRequestedId: event.id,
      ),
    );

    try {
      await _selectActiveHabitUseCase(event.id, now: today);
      final data = await _loadHomeData(
        viewedYear: state.viewedYear,
        today: today,
      );
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.debug('HomeBloc', 'select active success id=${event.id}');
      emit(
        state.copyWith(
          status: HomeStatus.success,
          selectionStatus: AsyncStatus.success,
          habits: data.habits,
          activeHabitId: data.activeHabit?.id,
          progressStats: data.progressStats,
          completedDatesForViewedYear: data.completedDatesForViewedYear,
          lastSelectionRequestedId: null,
          selectionFeedbackCount: state.selectionFeedbackCount + 1,
        ),
      );
    } catch (error, stackTrace) {
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.error(
        'HomeBloc',
        'select active failed id=${event.id}',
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

  void _onDaySelected(HomeDaySelected event, Emitter<HomeState> emit) {
    final selectedDate = DateUtils.dateOnly(event.date);
    final nextYear = selectedDate.year;
    _logger.debug(
      'HomeBloc',
      'day selected date=$selectedDate previous=${state.selectedDate}',
    );
    if (nextYear != state.viewedYear) {
      add(HomeYearChanged(nextYear));
      emit(state.copyWith(selectedDate: selectedDate, viewedYear: nextYear));
      return;
    }

    emit(state.copyWith(selectedDate: selectedDate, viewedYear: nextYear));
  }

  void _onJumpToTodayRequested(
    HomeJumpToTodayRequested event,
    Emitter<HomeState> emit,
  ) {
    add(HomeDaySelected(DateUtils.nowDate(_nowBuilder())));
  }

  Future<void> _onYearChanged(
    HomeYearChanged event,
    Emitter<HomeState> emit,
  ) async {
    final normalizedToday = DateUtils.nowDate(_nowBuilder());
    final requestId = _nextDataRequestId();
    final nextSelectedDate = _sameMonthDayInYear(
      date: state.selectedDate,
      year: event.year,
    );
    _logger.debug(
      'HomeBloc',
      'year changed year=${event.year} requestId=$requestId',
    );
    emit(
      state.copyWith(viewedYear: event.year, selectedDate: nextSelectedDate),
    );

    final activeId = state.activeHabitId;
    if (activeId == null) {
      emit(
        state.copyWith(
          completedDatesForViewedYear: const <DateTime>[],
          progressStats: null,
        ),
      );
      return;
    }

    try {
      final stats = await _loadHabitProgressStatsUseCase(
        habitId: activeId,
        year: event.year,
        today: normalizedToday,
      );
      final completedDates = await _loadHabitCompletionDatesForYearUseCase(
        habitId: activeId,
        year: event.year,
      );
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      emit(
        state.copyWith(
          progressStats: stats,
          completedDatesForViewedYear: completedDates,
        ),
      );
    } catch (error, stackTrace) {
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.error(
        'HomeBloc',
        'year load failed year=${event.year}',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          progressStats: null,
          completedDatesForViewedYear: const <DateTime>[],
        ),
      );
    }
  }

  Future<void> _onCompletionToggled(
    HomeCompletionToggled event,
    Emitter<HomeState> emit,
  ) async {
    final activeId = state.activeHabitId;
    if (activeId == null) {
      _logger.debug('HomeBloc', 'completion toggle ignored: no active habit');
      return;
    }
    final today = DateUtils.nowDate(_nowBuilder());
    final activeHabit = _findActiveHabitById(activeId);
    if (_isBlockedCompletionDate(
      selectedDate: state.selectedDate,
      activeHabit: activeHabit,
      today: today,
    )) {
      _logger.debug(
        'HomeBloc',
        'completion toggle blocked activeId=$activeId date=${state.selectedDate}',
      );
      emit(
        state.copyWith(
          completionStatus: AsyncStatus.failure,
          completionFeedbackCount: state.completionFeedbackCount + 1,
        ),
      );
      return;
    }
    final requestId = _nextDataRequestId();
    _logger.debug(
      'HomeBloc',
      'completion toggle begin activeId=$activeId date=${state.selectedDate} '
          'requestId=$requestId',
    );
    emit(state.copyWith(completionStatus: AsyncStatus.inProgress));

    try {
      await _toggleCompletionUseCase(
        habitId: activeId,
        date: state.selectedDate,
        today: today,
      );

      final data = await _loadHomeData(
        viewedYear: state.viewedYear,
        today: today,
      );
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.debug(
        'HomeBloc',
        'completion toggle success activeId=$activeId date=${state.selectedDate}',
      );
      emit(
        state.copyWith(
          completionStatus: AsyncStatus.success,
          completionFeedbackCount: state.completionFeedbackCount + 1,
          progressStats: data.progressStats,
          completedDatesForViewedYear: data.completedDatesForViewedYear,
          habits: data.habits,
          activeHabitId: data.activeHabit?.id,
        ),
      );
    } catch (error, stackTrace) {
      if (!_isLatestDataRequest(requestId) || emit.isDone) {
        return;
      }
      _logger.error(
        'HomeBloc',
        'completion toggle failed activeId=$activeId date=${state.selectedDate}',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        state.copyWith(
          completionStatus: AsyncStatus.failure,
          completionFeedbackCount: state.completionFeedbackCount + 1,
        ),
      );
    }
  }

  Future<void> _onHabitOrderChanged(
    HomeHabitOrderChanged event,
    Emitter<HomeState> emit,
  ) async {
    final ordered = _orderStateHabits(event.orderedIds);
    if (ordered.isEmpty) {
      return;
    }

    emit(state.copyWith(habits: ordered));

    final saveOrder = _saveHabitOrderUseCase;
    if (saveOrder == null) {
      return;
    }

    final orderedIds = ordered.map((item) => item.id).toList(growable: false);
    try {
      _logger.debug(
        'HomeBloc',
        'habit order save begin count=${orderedIds.length}',
      );
      await saveOrder(orderedIds);
      _logger.debug('HomeBloc', 'habit order save success');
    } catch (error, stackTrace) {
      _logger.error(
        'HomeBloc',
        'habit order save failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<_HomeData> _loadHomeData({
    required int viewedYear,
    required DateTime today,
  }) async {
    final habits = await _loadHabitsUseCase();
    final activeHabit = await _loadActiveHabitUseCase(now: today);

    return _loadHomeDataForActiveHabit(
      habits: habits,
      activeHabit: activeHabit,
      viewedYear: viewedYear,
      today: today,
    );
  }

  Future<_HomeData> _loadHomeDataForActiveHabit({
    required List<Habit> habits,
    required Habit? activeHabit,
    required int viewedYear,
    required DateTime today,
  }) async {
    if (activeHabit == null) {
      return _HomeData(
        habits: habits,
        activeHabit: null,
        completedDatesForViewedYear: const <DateTime>[],
        progressStats: null,
      );
    }

    final progressStats = await _loadHabitProgressStatsUseCase(
      habitId: activeHabit.id,
      year: viewedYear,
      today: today,
    );
    final completedDatesForViewedYear =
        await _loadHabitCompletionDatesForYearUseCase(
          habitId: activeHabit.id,
          year: viewedYear,
        );
    return _HomeData(
      habits: habits,
      activeHabit: activeHabit,
      completedDatesForViewedYear: completedDatesForViewedYear,
      progressStats: progressStats,
    );
  }

  DateTime _sameMonthDayInYear({required DateTime date, required int year}) {
    final maxDay = DateTime(year, date.month + 1, 0).day;
    final day = date.day <= maxDay ? date.day : maxDay;
    return DateTime(year, date.month, day);
  }

  _HomeLoadContext _resolveLoadContext({
    required HomeEvent event,
    required DateTime today,
  }) {
    final previousToday = _loadedToday;
    final rolledOver =
        previousToday != null &&
        !DateUtils.isSameDate(previousToday, today) &&
        DateUtils.isSameDate(state.selectedDate, previousToday);
    // Reloads keep the user's day, unless they were on "today" and the date
    // has since rolled over: then follow today.
    if (event is HomeReloadRequested &&
        state.status != HomeStatus.initial &&
        !rolledOver) {
      return _HomeLoadContext(
        selectedDate: state.selectedDate,
        viewedYear: state.viewedYear,
      );
    }

    return _HomeLoadContext(selectedDate: today, viewedYear: today.year);
  }

  int _nextDataRequestId() => ++_latestDataRequestId;

  bool _isLatestDataRequest(int requestId) => requestId == _latestDataRequestId;

  Habit? _findActiveHabitById(String activeId) {
    for (final habit in state.habits) {
      if (habit.id == activeId) {
        return habit;
      }
    }
    return null;
  }

  List<Habit> _orderStateHabits(List<String> orderedIds) {
    if (orderedIds.isEmpty || state.habits.isEmpty) {
      return state.habits;
    }

    final byId = <String, Habit>{
      for (final habit in state.habits) habit.id: habit,
    };
    final ordered = <Habit>[];
    final usedIds = <String>{};
    for (final id in orderedIds) {
      final habit = byId[id];
      if (habit != null && usedIds.add(id)) {
        ordered.add(habit);
      }
    }

    for (final habit in state.habits) {
      if (usedIds.add(habit.id)) {
        ordered.add(habit);
      }
    }

    return <Habit>[
      for (var index = 0; index < ordered.length; index += 1)
        ordered[index].copyWith(displayOrder: index),
    ];
  }

  bool _isBlockedCompletionDate({
    required DateTime selectedDate,
    required Habit? activeHabit,
    required DateTime today,
  }) {
    if (DateUtils.isFutureDate(selectedDate, today: today)) {
      return true;
    }
    if (activeHabit == null) {
      return false;
    }
    if (DateUtils.isBeforeStartDate(
      selectedDate,
      startDate: activeHabit.startDate,
    )) {
      return true;
    }

    return !DateUtils.isEditableWithinDays(selectedDate, days: 7, today: today);
  }
}

class _HomeData {
  const _HomeData({
    required this.habits,
    required this.activeHabit,
    required this.completedDatesForViewedYear,
    required this.progressStats,
  });

  final List<Habit> habits;
  final Habit? activeHabit;
  final List<DateTime> completedDatesForViewedYear;
  final HabitProgressStats? progressStats;
}

class _HomeLoadContext {
  const _HomeLoadContext({
    required this.selectedDate,
    required this.viewedYear,
  });

  final DateTime selectedDate;
  final int viewedYear;
}
