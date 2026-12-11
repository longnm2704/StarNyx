import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/features/habits/presentation/bloc/habit_list_bloc.dart';
import 'package:starnyx/features/habits/presentation/bloc/habit_list_event.dart';
import 'package:starnyx/features/habits/presentation/bloc/habit_list_state.dart';
import 'package:starnyx/features/starnyx_form/presentation/pages/starnyx_form_page.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

/// Full-screen habit list / switcher.
class HabitListPage extends StatefulWidget {
  const HabitListPage({this.bloc, super.key});

  /// Injectable for tests. When omitted the page resolves the factory from DI.
  final HabitListBloc? bloc;

  @override
  State<HabitListPage> createState() => _HabitListPageState();
}

class _HabitListPageState extends State<HabitListPage> {
  late final HabitListBloc _bloc;
  late final bool _ownsBloc;
  late List<StarNyx> _orderedHabits;
  bool _isReorderMode = false;
  int _lastSelectionFeedbackCount = 0;
  int _lastOrderFeedbackCount = 0;
  bool _hadHabits = false;

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc = widget.bloc ?? serviceLocator<HabitListBloc>();
    _orderedHabits = <StarNyx>[];
    _bloc.add(const HabitListLoadRequested());
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  void _showMessage(String key) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(SnackBar(content: Text(key.tr())));
  }

  void _onStateChanged(BuildContext context, HabitListState state) {
    if (state.status == HabitListStatus.success) {
      // The last habit was deleted: go back to Home, which shows its empty
      // state, instead of leaving an empty list on screen.
      if (_hadHabits && state.habits.isEmpty) {
        _hadHabits = false;
        _pop();
        return;
      }
      _hadHabits = state.habits.isNotEmpty;
    }

    if (state.selectionFeedbackCount != _lastSelectionFeedbackCount) {
      _lastSelectionFeedbackCount = state.selectionFeedbackCount;
      if (state.selectionStatus == AsyncStatus.success) {
        _pop();
      } else if (state.selectionStatus == AsyncStatus.failure) {
        _showMessage('habits.select_error');
      }
    }

    if (state.orderFeedbackCount != _lastOrderFeedbackCount) {
      _lastOrderFeedbackCount = state.orderFeedbackCount;
      if (state.orderStatus == AsyncStatus.failure) {
        _showMessage('habits.order_error');
      }
    }
  }

  /// Pops once: a double tap must not pop the screen underneath (the app
  /// root, leaving a black screen).
  void _pop() {
    if (!context.isTopRoute) return;
    Navigator.of(context).pop();
  }

  /// ponytail: leaving reorder mode by back/swipe saves the new order, the
  /// same as tapping Done, so a drag is never silently thrown away.
  void _saveOrderOnPop() {
    if (!_isReorderMode) return;
    _isReorderMode = false;
    _bloc.add(
      HabitListOrderChanged(
        _orderedHabits.map((habit) => habit.id).toList(growable: false),
      ),
    );
  }

  void _toggleReorderMode(List<StarNyx> habits) {
    if (_isReorderMode) {
      final orderedIds = _orderedHabits
          .map((habit) => habit.id)
          .toList(growable: false);
      setState(() {
        _isReorderMode = false;
      });
      _bloc.add(HabitListOrderChanged(orderedIds));
      return;
    }

    setState(() {
      _orderedHabits = List<StarNyx>.of(habits);
      _isReorderMode = true;
    });
  }

  void _onReorder(int oldIndex, int newIndex) {
    if (!_isReorderMode) {
      return;
    }
    setState(() {
      final habit = _orderedHabits.removeAt(oldIndex);
      _orderedHabits.insert(newIndex, habit);
    });
  }

  Future<void> _openCreate() async {
    if (!context.isTopRoute) return;
    if (_isReorderMode) {
      setState(() {
        _isReorderMode = false;
      });
    }
    final result = await StarnyxFormPage.open(context);
    if (!mounted || result == null || !result.hasChanges) {
      return;
    }
    _bloc.add(const HabitListReloadRequested());
  }

  Future<void> _openEdit(StarNyx habit) async {
    if (!context.isTopRoute) return;
    final result = await StarnyxFormPage.open(context, starnyx: habit);
    if (!mounted || result == null || !result.hasChanges) {
      return;
    }
    _bloc.add(const HabitListReloadRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HabitListBloc>.value(
      value: _bloc,
      child: PopScope<Object?>(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _saveOrderOnPop();
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            // Top-aligned: Center would float a short page (the empty state)
            // to the middle of the screen.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: BlocConsumer<HabitListBloc, HabitListState>(
                  listener: _onStateChanged,
                  builder: (BuildContext context, HabitListState state) {
                    if (state.status == HabitListStatus.failure) {
                      return _HabitListMessageView(
                        icon: HugeIconsStrokeRounded.strokeRoundedAlert01,
                        title: 'habits.load_error_title'.tr(),
                        message: 'habits.load_error_message'.tr(),
                        actionLabel: 'habits.retry'.tr(),
                        onActionPressed: () =>
                            _bloc.add(const HabitListReloadRequested()),
                      );
                    }

                    final isLoading =
                        state.status == HabitListStatus.initial ||
                        state.status == HabitListStatus.loading;
                    if (isLoading && state.habits.isEmpty) {
                      return const AppLoadingIndicator();
                    }

                    if (state.habits.isEmpty) {
                      return _HabitListMessageView(
                        icon: HugeIconsStrokeRounded
                            .strokeRoundedCheckmarkCircle02,
                        title: 'habits.empty_title'.tr(),
                        message: 'habits.empty_message'.tr(),
                        actionLabel: 'habits.empty_action'.tr(),
                        onActionPressed: _openCreate,
                        header: _buildHeader(context, state),
                      );
                    }

                    final habits = _isReorderMode
                        ? _orderedHabits
                        : state.habits;

                    return ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.pageTop,
                        AppSpacing.pageHorizontal,
                        AppSpacing.xl,
                      ),
                      buildDefaultDragHandles: false,
                      header: _buildHeader(context, state),
                      itemCount: habits.length,
                      onReorderItem: _onReorder,
                      proxyDecorator:
                          (Widget child, int index, Animation<double> _) {
                            return Material(
                              color: Colors.transparent,
                              elevation: 8,
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                              child: child,
                            );
                          },
                      itemBuilder: (BuildContext context, int index) {
                        final habit = habits[index];
                        return Padding(
                          key: ValueKey<String>('habit-list-row-${habit.id}'),
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.cozy,
                          ),
                          child: _HabitRow(
                            habit: habit,
                            week: state.habitWeeks[habit.id],
                            isActive: habit.id == state.activeHabitId,
                            isReorderMode: _isReorderMode,
                            dragIndex: index,
                            onTap: () =>
                                _bloc.add(HabitListHabitSelected(habit.id)),
                            onEditPressed: () => _openEdit(habit),
                          ),
                        );
                      },
                      footer: _buildFooter(context, state),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, HabitListState state) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.loose),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AppPageHeader(
            title: 'habits.title'.tr(),
            backKey: const Key('habit-list-back'),
            onBack: _pop,
            trailing: TextButton(
              key: const Key('habit-list-edit-toggle'),
              onPressed: state.habits.length > 1
                  ? () => _toggleReorderMode(state.habits)
                  : null,
              style: TextButton.styleFrom(
                foregroundColor: _isReorderMode
                    ? AppColors.primary
                    : AppColors.textSecondary,
                textStyle: textTheme.titleSmall,
              ),
              child: Text(
                _isReorderMode ? 'habits.done'.tr() : 'habits.edit'.tr(),
              ),
            ),
          ),
          if (state.habits.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.snug),
            Text(
              'habits.subtitle'.tr(
                args: <String>[
                  '${state.completedTodayCount}',
                  '${state.habits.length}',
                ],
              ),
              key: const Key('habit-list-subtitle'),
              style: textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, HabitListState state) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.snug),
      child: AppPrimaryButton(
        key: const Key('habit-list-add'),
        label: 'habits.add_action'.tr(),
        icon: HugeIconsStrokeRounded.strokeRoundedPlusSign,
        variant: AppPrimaryButtonVariant.dashed,
        onPressed: _openCreate,
      ),
    );
  }
}

/// Habit card: sign badge, title, `{sign} · {N} day streak` and a 7-day dot
/// strip. The active habit gets `surfaceActive` and a habit-color border.
class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.habit,
    required this.week,
    required this.isActive,
    required this.isReorderMode,
    required this.dragIndex,
    required this.onTap,
    required this.onEditPressed,
  });

  final StarNyx habit;
  final HabitWeek? week;
  final bool isActive;
  final bool isReorderMode;
  final int dragIndex;
  final VoidCallback onTap;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = starnyxColorFromHex(habit.color);
    final radius = BorderRadius.circular(AppRadius.card);

    return Semantics(
      button: !isReorderMode,
      selected: isActive,
      label: isActive
          ? 'habits.active_habit_semantics'.tr(args: <String>[habit.title])
          : null,
      child: Material(
        color: isActive ? AppColors.surfaceActive : AppColors.surfaceLevel1,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isActive
                ? accent.withValues(alpha: 0.4)
                : AppColors.borderSubtle,
          ),
        ),
        child: InkWell(
          onTap: isReorderMode ? null : onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.comfy,
              AppSpacing.xs,
              AppSpacing.comfy,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(AppRadius.tile),
                  ),
                  child: Center(
                    child: AppIcon(
                      icon: HabitSymbols.iconFor(habit.icon),
                      color: accent,
                      size: 22,
                      strokeWidth: 2,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        habit.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.micro),
                      Text(
                        _meta(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (week case final week?) ...<Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  _WeekStrip(days: week.days, color: accent),
                ],
                if (isReorderMode)
                  ReorderableDragStartListener(
                    key: Key('habit-list-drag-${habit.id}'),
                    index: dragIndex,
                    child: Semantics(
                      label: 'habits.reorder_habit_semantics'.tr(
                        args: <String>[habit.title],
                      ),
                      child: const SizedBox.square(
                        dimension: AppSize.iconButton,
                        child: Center(
                          child: AppIcon(
                            icon: HugeIconsStrokeRounded
                                .strokeRoundedDragDropVertical,
                            size: 20,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Semantics(
                    button: true,
                    label: 'habits.edit_habit_semantics'.tr(
                      args: <String>[habit.title],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: Key('habit-list-edit-${habit.id}'),
                        onTap: onEditPressed,
                        customBorder: const CircleBorder(),
                        child: const SizedBox.square(
                          dimension: AppSize.iconButton,
                          child: Center(
                            child: AppIcon(
                              icon: HugeIconsStrokeRounded
                                  .strokeRoundedPencilEdit02,
                              size: 18,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _meta() {
    final sign = HabitSymbols.isZodiac(habit.icon)
        ? 'starnyx_form.zodiac.${habit.icon}'.tr()
        : null;
    final streak = week?.streak ?? 0;
    final streakText = streak > 0
        ? 'habits.streak'.plural(streak)
        : 'habits.no_streak'.tr();
    return sign == null ? streakText : '$sign · $streakText';
  }
}

/// Last 7 days, oldest first: 6px dots, lit in the habit color with a glow.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.days, required this.color});

  final List<bool> days;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final (i, lit) in days.indexed) ...<Widget>[
            if (i > 0) const SizedBox(width: AppSpacing.xxs),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: lit ? color : AppColors.dotMissed,
                boxShadow: lit
                    ? <BoxShadow>[BoxShadow(color: color, blurRadius: 6)]
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HabitListMessageView extends StatelessWidget {
  const _HabitListMessageView({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onActionPressed,
    this.header,
  });

  final List<List<dynamic>> icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onActionPressed;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.xs,
        AppSpacing.pageHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (header != null) ...<Widget>[
            header!,
            const SizedBox(height: AppSpacing.lg),
          ],
          AppEmptyState(
            icon: icon,
            title: title,
            message: message,
            actionLabel: actionLabel,
            onActionPressed: onActionPressed,
          ),
        ],
      ),
    );
  }
}
