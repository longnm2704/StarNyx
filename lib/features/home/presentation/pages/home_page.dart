import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/services/core_services.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/domain/usecases/load_starnyxs_use_case.dart';
import 'package:starnyx/domain/usecases/save_starnyx_order_use_case.dart';
import 'package:starnyx/features/home/presentation/bloc/home_bloc.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_event.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_editor_page.dart';
import 'package:starnyx/domain/usecases/toggle_completion_use_case.dart';
import 'package:starnyx/features/home/presentation/bloc/home_event.dart';
import 'package:starnyx/features/home/presentation/bloc/home_state.dart';
import 'package:starnyx/domain/usecases/load_active_starnyx_use_case.dart';
import 'package:starnyx/domain/usecases/select_active_starnyx_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyx_progress_stats_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyx_completion_dates_for_year_use_case.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

import 'home_body_builder.dart';

// Root screen — owns the HomeBloc lifecycle and top-level navigation callbacks.
// Presentation details (state-to-widget mapping, transition animation) are
// delegated to HomeBodyBuilder and HomeScreenSwitcher respectively.
class HomePage extends StatefulWidget {
  HomePage({
    super.key,
    LoadStarnyxsUseCase? loadStarnyxsUseCase,
    LoadActiveStarNyxUseCase? loadActiveStarNyxUseCase,
    SelectActiveStarNyxUseCase? selectActiveStarNyxUseCase,
    LoadStarNyxProgressStatsUseCase? loadStarNyxProgressStatsUseCase,
    LoadStarNyxCompletionDatesForYearUseCase?
    loadStarNyxCompletionDatesForYearUseCase,
    ToggleCompletionUseCase? toggleCompletionUseCase,
    SaveStarNyxOrderUseCase? saveStarNyxOrderUseCase,
    FutureOr<void> Function()? onCreatePressed,
    VoidCallback? onSettingsPressed,
    VoidCallback? onHabitListPressed,
    Color? initialAccentColor,
    int reloadToken = 0,
  }) : _loadStarnyxsUseCase =
           loadStarnyxsUseCase ?? serviceLocator<LoadStarnyxsUseCase>(),
       _loadActiveStarNyxUseCase =
           loadActiveStarNyxUseCase ??
           serviceLocator<LoadActiveStarNyxUseCase>(),
       _selectActiveStarNyxUseCase =
           selectActiveStarNyxUseCase ??
           serviceLocator<SelectActiveStarNyxUseCase>(),
       _loadStarNyxProgressStatsUseCase =
           loadStarNyxProgressStatsUseCase ??
           serviceLocator<LoadStarNyxProgressStatsUseCase>(),
       _loadStarNyxCompletionDatesForYearUseCase =
           loadStarNyxCompletionDatesForYearUseCase ??
           serviceLocator<LoadStarNyxCompletionDatesForYearUseCase>(),
       _toggleCompletionUseCase =
           toggleCompletionUseCase ?? serviceLocator<ToggleCompletionUseCase>(),
       _saveStarNyxOrderUseCase =
           saveStarNyxOrderUseCase ??
           (serviceLocator.isRegistered<SaveStarNyxOrderUseCase>()
               ? serviceLocator<SaveStarNyxOrderUseCase>()
               : null),
       _onCreatePressed = onCreatePressed,
       _onSettingsPressed = onSettingsPressed,
       _onHabitListPressed = onHabitListPressed,
       _initialAccentColor = initialAccentColor,
       _reloadToken = reloadToken;

  final LoadStarnyxsUseCase _loadStarnyxsUseCase;
  final LoadActiveStarNyxUseCase _loadActiveStarNyxUseCase;
  final SelectActiveStarNyxUseCase _selectActiveStarNyxUseCase;
  final LoadStarNyxProgressStatsUseCase _loadStarNyxProgressStatsUseCase;
  final LoadStarNyxCompletionDatesForYearUseCase
  _loadStarNyxCompletionDatesForYearUseCase;
  final ToggleCompletionUseCase _toggleCompletionUseCase;
  final SaveStarNyxOrderUseCase? _saveStarNyxOrderUseCase;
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
      loadStarnyxsUseCase: widget._loadStarnyxsUseCase,
      loadActiveStarNyxUseCase: widget._loadActiveStarNyxUseCase,
      selectActiveStarNyxUseCase: widget._selectActiveStarNyxUseCase,
      loadStarNyxProgressStatsUseCase: widget._loadStarNyxProgressStatsUseCase,
      loadStarNyxCompletionDatesForYearUseCase:
          widget._loadStarNyxCompletionDatesForYearUseCase,
      toggleCompletionUseCase: widget._toggleCompletionUseCase,
      saveStarNyxOrderUseCase: widget._saveStarNyxOrderUseCase,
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

  /// Returns the active [StarNyx] from [state], or `null` when unavailable.
  /// Single source of truth — used by both accent-color resolution and
  /// the create bottom-sheet so the look-up logic is never duplicated.
  StarNyx? _resolveActiveStarnyx(HomeState state) {
    if (state.activeStarnyxId == null || state.starnyxs.isEmpty) return null;
    return state.starnyxs.firstWhere(
      (s) => s.id == state.activeStarnyxId,
      orElse: () => state.starnyxs.first,
    );
  }

  Color? _resolveActiveAccentColor(HomeState state) {
    final starnyx = _resolveActiveStarnyx(state);
    if (starnyx == null) return null;
    return starnyxColorFromHex(starnyx.color);
  }

  void _cacheActiveAccentColor(Color color) {
    if (_lastSavedAccentColor == color) return;
    _lastSavedAccentColor = color;
    if (serviceLocator.isRegistered<ActiveStarnyxColorCache>()) {
      unawaited(serviceLocator<ActiveStarnyxColorCache>().saveColor(color));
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
    final habitId = state.activeStarnyxId ?? state.starnyxs.first.id;
    final bloc = serviceLocator<JournalBloc>()..add(JournalStarted(habitId));
    try {
      await JournalEditorPage.open(
        context,
        bloc: bloc,
        date: state.selectedDate,
        habit: state.starnyxs.firstWhere(
          (h) => h.id == habitId,
          orElse: () => state.starnyxs.first,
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
          //   • the active starnyx identity changes (accent colour may differ).
          listenWhen: (HomeState previous, HomeState current) =>
              previous.selectionFeedbackCount !=
                  current.selectionFeedbackCount ||
              previous.completionFeedbackCount !=
                  current.completionFeedbackCount ||
              previous.activeStarnyxId != current.activeStarnyxId ||
              previous.starnyxs != current.starnyxs,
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
        state.starnyxs.isEmpty &&
        _lastSavedAccentColor != null) {
      // No habits left: the nav goes back to gold.
      _lastSavedAccentColor = null;
      if (serviceLocator.isRegistered<ActiveStarnyxColorCache>()) {
        unawaited(serviceLocator<ActiveStarnyxColorCache>().clear());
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
                    HomeActiveStarnyxSelected(state.lastSelectionRequestedId!),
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
