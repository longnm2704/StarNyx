import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:zodia/core/constants/core_constants.dart';
import 'package:zodia/domain/usecases/load_habits_use_case.dart';
import 'package:zodia/domain/usecases/save_habit_order_use_case.dart';
import 'package:zodia/features/home/presentation/bloc/home_bloc.dart';
import 'package:zodia/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:zodia/features/journal/presentation/bloc/journal_event.dart';
import 'package:zodia/features/journal/presentation/pages/journal_editor_page.dart';
import 'package:zodia/domain/usecases/toggle_completion_use_case.dart';
import 'package:zodia/features/home/presentation/bloc/home_event.dart';
import 'package:zodia/features/home/presentation/bloc/home_state.dart';
import 'package:zodia/domain/usecases/load_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/select_active_habit_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_progress_stats_use_case.dart';
import 'package:zodia/domain/usecases/load_habit_completion_dates_for_year_use_case.dart';
import 'package:zodia/features/habit_form/presentation/widgets/habit_form_color_utils.dart';

import 'home_body_builder.dart';

// Root screen — owns the HomeBloc lifecycle and top-level navigation callbacks.
// Presentation details (state-to-widget mapping, transition animation) are
// delegated to HomeBodyBuilder and HomeScreenSwitcher respectively.
class HomePage extends StatefulWidget {
  HomePage({
    super.key,
    LoadHabitsUseCase? loadHabitsUseCase,
    LoadActiveHabitUseCase? loadActiveHabitUseCase,
    SelectActiveHabitUseCase? selectActiveHabitUseCase,
    LoadHabitProgressStatsUseCase? loadHabitProgressStatsUseCase,
    LoadHabitCompletionDatesForYearUseCase?
    loadHabitCompletionDatesForYearUseCase,
    ToggleCompletionUseCase? toggleCompletionUseCase,
    SaveHabitOrderUseCase? saveHabitOrderUseCase,
    FutureOr<void> Function()? onCreatePressed,
    VoidCallback? onSettingsPressed,
    VoidCallback? onHabitListPressed,
    Color? initialAccentColor,
    int reloadToken = 0,
  }) : _loadHabitsUseCase =
           loadHabitsUseCase ?? serviceLocator<LoadHabitsUseCase>(),
       _loadActiveHabitUseCase =
           loadActiveHabitUseCase ?? serviceLocator<LoadActiveHabitUseCase>(),
       _selectActiveHabitUseCase =
           selectActiveHabitUseCase ??
           serviceLocator<SelectActiveHabitUseCase>(),
       _loadHabitProgressStatsUseCase =
           loadHabitProgressStatsUseCase ??
           serviceLocator<LoadHabitProgressStatsUseCase>(),
       _loadHabitCompletionDatesForYearUseCase =
           loadHabitCompletionDatesForYearUseCase ??
           serviceLocator<LoadHabitCompletionDatesForYearUseCase>(),
       _toggleCompletionUseCase =
           toggleCompletionUseCase ?? serviceLocator<ToggleCompletionUseCase>(),
       _saveHabitOrderUseCase =
           saveHabitOrderUseCase ??
           (serviceLocator.isRegistered<SaveHabitOrderUseCase>()
               ? serviceLocator<SaveHabitOrderUseCase>()
               : null),
       _onCreatePressed = onCreatePressed,
       _onSettingsPressed = onSettingsPressed,
       _onHabitListPressed = onHabitListPressed,
       _initialAccentColor = initialAccentColor,
       _reloadToken = reloadToken;

  final LoadHabitsUseCase _loadHabitsUseCase;
  final LoadActiveHabitUseCase _loadActiveHabitUseCase;
  final SelectActiveHabitUseCase _selectActiveHabitUseCase;
  final LoadHabitProgressStatsUseCase _loadHabitProgressStatsUseCase;
  final LoadHabitCompletionDatesForYearUseCase
  _loadHabitCompletionDatesForYearUseCase;
  final ToggleCompletionUseCase _toggleCompletionUseCase;
  final SaveHabitOrderUseCase? _saveHabitOrderUseCase;
  final FutureOr<void> Function()? _onCreatePressed;
  final VoidCallback? _onSettingsPressed;
  final VoidCallback? _onHabitListPressed;
  final Color? _initialAccentColor;
  final int _reloadToken;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeBloc _homeBloc;
  Color? _lastActiveAccentColor;
  Color? _lastSavedAccentColor;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _lastActiveAccentColor = widget._initialAccentColor;
    _lastSavedAccentColor = widget._initialAccentColor;
    _homeBloc = HomeBloc(
      loadHabitsUseCase: widget._loadHabitsUseCase,
      loadActiveHabitUseCase: widget._loadActiveHabitUseCase,
      selectActiveHabitUseCase: widget._selectActiveHabitUseCase,
      loadHabitProgressStatsUseCase: widget._loadHabitProgressStatsUseCase,
      loadHabitCompletionDatesForYearUseCase:
          widget._loadHabitCompletionDatesForYearUseCase,
      toggleCompletionUseCase: widget._toggleCompletionUseCase,
      saveHabitOrderUseCase: widget._saveHabitOrderUseCase,
    )..add(const HomeLoadRequested());
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._reloadToken != oldWidget._reloadToken) {
      _homeBloc.add(const HomeReloadRequested());
    }
  }

  @override
  void dispose() {
    _homeBloc.close();
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  /// Returns the active [Habit] from [state], or `null` when unavailable.
  /// Single source of truth — used by both accent-color resolution and
  /// the create bottom-sheet so the look-up logic is never duplicated.
  Habit? _resolveActiveHabit(HomeState state) {
    if (state.activeHabitId == null || state.habits.isEmpty) return null;
    return state.habits.firstWhere(
      (s) => s.id == state.activeHabitId,
      orElse: () => state.habits.first,
    );
  }

  Color? _resolveActiveAccentColor(HomeState state) {
    final habit = _resolveActiveHabit(state);
    if (habit == null) return null;
    return habitColorFromHex(habit.color);
  }

  void _cacheActiveAccentColor(Color color) {
    if (_lastSavedAccentColor == color) return;
    _lastSavedAccentColor = color;
    if (serviceLocator.isRegistered<ActiveHabitColorCache>()) {
      unawaited(serviceLocator<ActiveHabitColorCache>().saveColor(color));
    }
  }

  // ── Navigation / callback handlers ────────────────────────────────────────

  Future<void> _onCreatePressed() async {
    await Future.sync(() => widget._onCreatePressed?.call());
  }

  void _onSettingsPressed() {
    widget._onSettingsPressed?.call();
  }

  /// Opens the journal editor for the selected day of the active habit.
  Future<void> _onJournalPressed(HomeState state) async {
    final habitId = state.activeHabitId ?? state.habits.first.id;
    final bloc = serviceLocator<JournalBloc>()..add(JournalStarted(habitId));
    try {
      await JournalEditorPage.open(
        context,
        bloc: bloc,
        date: state.selectedDate,
        habit: state.habits.firstWhere(
          (h) => h.id == habitId,
          orElse: () => state.habits.first,
        ),
      );
    } finally {
      await bloc.close();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomeBloc>.value(
      value: _homeBloc,
      child: Scaffold(
        body: BlocConsumer<HomeBloc, HomeState>(
          // Fire the listener when:
          //   • feedback counters increment (selection / completion events), or
          //   • the active habit identity changes (accent colour may differ).
          listenWhen: (HomeState previous, HomeState current) =>
              previous.selectionFeedbackCount !=
                  current.selectionFeedbackCount ||
              previous.completionFeedbackCount !=
                  current.completionFeedbackCount ||
              previous.activeHabitId != current.activeHabitId ||
              previous.habits != current.habits,
          listener: _onStateChange,
          builder: (BuildContext context, HomeState state) {
            // Pure build — no side-effects. Accent colour is maintained by the
            // listener above, so _lastActiveAccentColor is always fresh before
            // this builder runs (BlocConsumer fires listener before builder).
            return HomeBodyBuilder(
              state: state,
              accentColor: _lastActiveAccentColor ?? AppColors.background,
              onRetry: () => _homeBloc.add(const HomeReloadRequested()),
              onCreatePressed: _onCreatePressed,
              onSettingsPressed: _onSettingsPressed,
              onDateSelected: (DateTime date) =>
                  _homeBloc.add(HomeDaySelected(date)),
              onJournalPressed: () => _onJournalPressed(state),
              onJumpToTodayPressed: () =>
                  _homeBloc.add(const HomeJumpToTodayRequested()),
              onPreviousYearPressed: () =>
                  _homeBloc.add(HomeYearChanged(state.viewedYear - 1)),
              onNextYearPressed: () =>
                  _homeBloc.add(HomeYearChanged(state.viewedYear + 1)),
              onProfilePressed: widget._onSettingsPressed,
              onSearchPressed: widget._onHabitListPressed,
              onToggleCompletionPressed: () =>
                  _homeBloc.add(const HomeCompletionToggled()),
            );
          },
        ),
      ),
    );
  }

  /// Handles side-effects triggered by state changes:
  ///   1. Keeps [_lastActiveAccentColor] in sync (+ persists to disk cache).
  ///   2. Shows error snackbars and triggers haptic feedback.
  void _onStateChange(BuildContext context, HomeState state) {
    // ── Accent colour ──────────────────────────────────────────────────────
    final resolvedColor = _resolveActiveAccentColor(state);
    if (resolvedColor != null) {
      _lastActiveAccentColor = resolvedColor;
      _cacheActiveAccentColor(resolvedColor);
    } else if (state.status == HomeStatus.success &&
        state.habits.isEmpty &&
        _lastSavedAccentColor != null) {
      // No habits left: the nav goes back to gold.
      _lastSavedAccentColor = null;
      if (serviceLocator.isRegistered<ActiveHabitColorCache>()) {
        unawaited(serviceLocator<ActiveHabitColorCache>().clear());
      }
    }

    // ── Selection feedback ─────────────────────────────────────────────────
    if (state.selectionStatus == AsyncStatus.failure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('home.switch_error_message'.tr()),
          action: state.lastSelectionRequestedId == null
              ? null
              : SnackBarAction(
                  label: 'home.retry'.tr(),
                  onPressed: () => _homeBloc.add(
                    HomeActiveHabitSelected(state.lastSelectionRequestedId!),
                  ),
                ),
        ),
      );
    }

    // ── Completion feedback ────────────────────────────────────────────────
    if (state.completionStatus == AsyncStatus.success) {
      HapticFeedback.lightImpact();
      final normalizedSelected = DateTime.utc(
        state.selectedDate.year,
        state.selectedDate.month,
        state.selectedDate.day,
      );
      final nowLit = state.completedDatesForViewedYear.any(
        (completed) =>
            DateTime.utc(completed.year, completed.month, completed.day) ==
            normalizedSelected,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nowLit
                  ? 'home.checkin_light_success'.tr()
                  : 'home.checkin_unlight_success'.tr(),
            ),
          ),
        );
      });
    } else if (state.completionStatus == AsyncStatus.failure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('home.checkin_error_message'.tr())),
      );
    }
  }
}
