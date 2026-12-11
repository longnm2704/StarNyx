import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/journal_entry.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/domain/usecases/load_active_starnyx_use_case.dart';
import 'package:starnyx/domain/usecases/load_starnyxs_use_case.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_event.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_state.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_detail_page.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_editor_page.dart';
import 'package:starnyx/features/journal/presentation/widgets/journal_metadata.dart';
import 'package:starnyx/features/starnyx_form/presentation/pages/starnyx_form_page.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

/// Full-screen Journal tab.
///
/// Shows the entries of the active habit. Tapping the habit name in the header
/// opens the habit switcher; [reloadToken] makes the page re-read the active
/// habit (the shell bumps it whenever the tab is shown).
class JournalPage extends StatefulWidget {
  const JournalPage({
    this.bloc,
    this.loadActiveStarNyxUseCase,
    this.loadStarnyxsUseCase,
    this.reloadToken = 0,
    super.key,
  });

  final JournalBloc? bloc;
  final LoadActiveStarNyxUseCase? loadActiveStarNyxUseCase;

  /// Feeds the habit chips; without it (or with one habit) no chips show.
  final LoadStarnyxsUseCase? loadStarnyxsUseCase;
  final int reloadToken;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  late final JournalBloc _bloc;
  late final bool _ownsBloc;
  late final LoadActiveStarNyxUseCase _loadActive;
  late final LoadStarnyxsUseCase? _loadHabits;
  final TextEditingController _searchController = TextEditingController();

  StarNyx? _habit;
  List<StarNyx> _habits = const <StarNyx>[];
  bool _resolving = true;

  /// Reading the active habit failed (not the same as "no habits").
  bool _loadFailed = false;
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc = widget.bloc ?? serviceLocator<JournalBloc>();
    _loadActive =
        widget.loadActiveStarNyxUseCase ??
        serviceLocator<LoadActiveStarNyxUseCase>();
    _loadHabits =
        widget.loadStarnyxsUseCase ??
        (serviceLocator.isRegistered<LoadStarnyxsUseCase>()
            ? serviceLocator<LoadStarnyxsUseCase>()
            : null);
    _resolveHabit();
  }

  @override
  void didUpdateWidget(covariant JournalPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      _resolveHabit();
    }
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _bloc.close();
    }
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _resolveHabit() async {
    StarNyx? habit;
    var habits = _habits;
    try {
      habit = await _loadActive();
      habits = await _loadHabits?.call() ?? const <StarNyx>[];
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadFailed = true;
          _resolving = false;
        });
      }
      return;
    }
    if (!mounted) return;
    final changed = habit?.id != _habit?.id;
    setState(() {
      _habit = habit;
      _habits = habits;
      _resolving = false;
      _loadFailed = false;
    });
    if (habit != null && (changed || _bloc.state.starnyxId != habit.id)) {
      _bloc.add(JournalStarted(habit.id));
    }
  }

  Future<void> _createHabit() async {
    if (!context.isTopRoute) return;
    final result = await StarnyxFormPage.open(context);
    if (mounted && (result?.hasChanges ?? false)) await _resolveHabit();
  }

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) _searchController.clear();
    });
  }

  /// Shows another habit's entries (the chips); the active habit is kept.
  void _showHabit(StarNyx habit) {
    if (habit.id == _habit?.id) return;
    setState(() => _habit = habit);
    _bloc.add(JournalStarted(habit.id));
  }

  Future<void> _openEditor({String? hint}) =>
      JournalEditorPage.open(context, bloc: _bloc, habit: _habit, hint: hint);

  Future<void> _onDeletePressed(JournalEntry entry) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'journal.delete_confirm_title'.tr(),
      message: 'journal.delete_confirm_message'.tr(),
      confirmLabel: 'journal.delete_confirm'.tr(),
      cancelLabel: 'journal.delete_cancel'.tr(),
      actionStyle: AppConfirmActionStyle.destructive,
    );
    if (confirmed == true && mounted) {
      _bloc.add(JournalDeleteRequested(entry));
    }
  }

  void _onStateChanged(BuildContext context, JournalState state) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (state.saveStatus == AsyncStatus.failure) {
      messenger?.showSnackBar(
        SnackBar(content: Text('journal.save_general_error'.tr())),
      );
    } else if (state.deleteStatus == AsyncStatus.failure) {
      messenger?.showSnackBar(
        SnackBar(content: Text('journal.delete_general_error'.tr())),
      );
    } else if (state.deleteStatus == AsyncStatus.success &&
        state.recentlyDeletedEntry != null) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text('journal.delete_undo_message'.tr()),
          action: SnackBarAction(
            label: 'journal.delete_undo_action'.tr(),
            onPressed: () => _bloc.add(const JournalDeleteUndoRequested()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<JournalBloc>.value(
      value: _bloc,
      child: BlocListener<JournalBloc, JournalState>(
        listenWhen: (previous, current) =>
            previous.feedbackCount != current.feedbackCount,
        listener: _onStateChanged,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: <Widget>[
                BlocBuilder<JournalBloc, JournalState>(
                  buildWhen: (a, b) => a.entries.isEmpty != b.entries.isEmpty,
                  builder: (context, state) => _JournalHeader(
                    // Nothing to search while the journal is empty.
                    hasHabit: _habit != null && state.entries.isNotEmpty,
                    searchOpen: _searchOpen,
                    onSearchPressed: _toggleSearch,
                  ),
                ),
                if (_searchOpen)
                  _JournalSearchField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                  ),
                if (_habit case final habit? when _habits.length > 1)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.headerToContent,
                      AppSpacing.pageHorizontal,
                      0,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (final h in _habits)
                          AppFilterChip(
                            key: Key('journal-habit-chip-${h.id}'),
                            label: h.title,
                            selected: h.id == habit.id,
                            onTap: () => _showHabit(h),
                          ),
                      ],
                    ),
                  ),
                if (_habit != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.headerToContent,
                      AppSpacing.pageHorizontal,
                      0,
                    ),
                    child: _ComposeCard(onPressed: _openEditor),
                  ),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_resolving) {
      return const Center(child: AppLoadingIndicator());
    }
    if (_loadFailed) {
      return _CenteredPadding(
        child: AppErrorState(
          title: 'journal.load_error_title'.tr(),
          message: 'journal.load_error_message'.tr(),
          retryLabel: 'home.retry'.tr(),
          onRetry: _resolveHabit,
        ),
      );
    }
    final habit = _habit;
    if (habit == null) {
      return _CenteredPadding(
        child: AppEmptyState(
          title: 'habits.empty_title'.tr(),
          message: 'habits.empty_message'.tr(),
          icon: HugeIconsStrokeRounded.strokeRoundedBookOpen01,
          actionLabel: 'habits.empty_action'.tr(),
          onActionPressed: _createHabit,
        ),
      );
    }

    return BlocBuilder<JournalBloc, JournalState>(
      builder: (context, state) {
        if (state.status == JournalStatus.initial ||
            state.status == JournalStatus.loading) {
          return const Center(child: AppLoadingIndicator());
        }
        if (state.status == JournalStatus.failure) {
          return _CenteredPadding(
            child: AppErrorState(
              title: 'journal.load_error_title'.tr(),
              message: 'journal.load_error_message'.tr(),
              retryLabel: 'home.retry'.tr(),
              onRetry: () => _bloc.add(JournalStarted(habit.id)),
            ),
          );
        }
        if (state.entries.isEmpty) {
          return _JournalEmptyView(
            onPromptPressed: (p) => _openEditor(hint: p),
          );
        }

        // ponytail: in-memory substring match on content and tags, fine for one
        // habit's notes.
        final query = _searchController.text.trim().toLowerCase();
        final entries = query.isEmpty
            ? state.entries
            : state.entries
                  .where(
                    (e) =>
                        e.content.toLowerCase().contains(query) ||
                        e.tags.any((t) => t.toLowerCase().contains(query)),
                  )
                  .toList(growable: false);
        if (entries.isEmpty) {
          return Center(
            child: Text(
              'journal.search_empty'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          );
        }

        final accent = starnyxColorFromHex(habit.color);
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.pageHorizontal,
            AppSpacing.pageHorizontal,
            MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
          ),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return JournalEntryCard(
              key: ValueKey<int>(entry.id),
              entry: entry,
              habit: habit,
              accentColor: accent,
              onTap: () => JournalDetailPage.open(
                context,
                bloc: _bloc,
                entry: entry,
                habit: habit,
              ),
              onLongPress: () => _onDeletePressed(entry),
            );
          },
        );
      },
    );
  }
}

class _CenteredPadding extends StatelessWidget {
  const _CenteredPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.pageHorizontal,
          AppSpacing.pageHorizontal,
          AppSpacing.pageHorizontal,
          MediaQuery.paddingOf(context).bottom + AppSpacing.pageHorizontal,
        ),
        child: child,
      ),
    );
  }
}

/// "Nhật ký" 32/700 with the 44px search circle.
class _JournalHeader extends StatelessWidget {
  const _JournalHeader({
    required this.hasHabit,
    required this.searchOpen,
    required this.onSearchPressed,
  });

  final bool hasHabit;
  final bool searchOpen;
  final VoidCallback onSearchPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.pageTop,
        AppSpacing.pageHorizontal,
        0,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'journal.title'.tr(),
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          if (hasHabit)
            AppCircleIconButton(
              key: const Key('journal-search-button'),
              icon: searchOpen
                  ? HugeIconsStrokeRounded.strokeRoundedCancel01
                  : HugeIconsStrokeRounded.strokeRoundedSearch01,
              tooltip: searchOpen
                  ? 'journal.search_close_semantics'.tr()
                  : 'journal.search_semantics'.tr(),
              onPressed: onSearchPressed,
            ),
        ],
      ),
    );
  }
}

/// Quick compose: opens the full editor for today.
class _ComposeCard extends StatelessWidget {
  const _ComposeCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      button: true,
      label: 'journal.editor_open_semantics'.tr(),
      child: Material(
        color: AppColors.surfaceLevel1,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          key: const Key('journal-compose'),
          borderRadius: radius,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: AppIcon(
                      icon: HugeIconsStrokeRounded.strokeRoundedPencilEdit02,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'journal.compose_hint'.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JournalSearchField extends StatelessWidget {
  const _JournalSearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        0,
        AppSpacing.pageHorizontal,
        AppSpacing.md,
      ),
      child: TextField(
        key: const Key('journal-search-field'),
        controller: controller,
        autofocus: true,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(hintText: 'journal.search_hint'.tr()),
      ),
    );
  }
}

/// One timeline entry: a 44px date column (day, month overline) and a card
/// with the sign glyph, habit name, mood pill, text clamped to 4 lines with
/// "read more", and tag chips.
class JournalEntryCard extends StatelessWidget {
  const JournalEntryCard({
    required this.entry,
    required this.habit,
    required this.accentColor,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  static const int collapsedMaxLines = 4;

  final JournalEntry entry;
  final StarNyx habit;
  final Color accentColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The whole note; the mockup has no separate title line.
    final body = entry.content.trim();
    final mood = entry.mood;
    final tags = entry.tags;
    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.textPrimary,
    );
    final radius = BorderRadius.circular(AppRadius.group);
    final locale = context.locale.toLanguageTag();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 44,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.micro),
            child: Column(
              children: <Widget>[
                Text(
                  entry.date.day.toString().padLeft(2, '0'),
                  style: theme.textTheme.headlineSmall?.copyWith(height: 1),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  // intl's vi MMM is "Tháng 12", too wide for this column;
                  // the design shows "THG 12".
                  DateFormat.MMM(locale)
                      .format(entry.date)
                      .replaceFirst('Tháng', 'Thg')
                      .toUpperCase(),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.comfy),
        Expanded(
          child: Material(
            color: AppColors.surfaceLevel1,
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              onLongPress: onLongPress,
              child: Padding(
                padding: AppSpacing.cardRowPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        AppGlyph(
                          icon: HabitSymbols.iconFor(habit.icon),
                          color: accentColor,
                          size: 14,
                          strokeWidth: 2.2,
                          glow: 3,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            habit.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium,
                          ),
                        ),
                        if (mood != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: AppSpacing.micro,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.track,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              mood.label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final overflows =
                            (TextPainter(
                                  text: TextSpan(text: body, style: bodyStyle),
                                  maxLines: collapsedMaxLines,
                                  textDirection: Directionality.of(context),
                                  textScaler: MediaQuery.textScalerOf(context),
                                )..layout(maxWidth: constraints.maxWidth))
                                .didExceedMaxLines;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              body,
                              maxLines: collapsedMaxLines,
                              overflow: TextOverflow.ellipsis,
                              style: bodyStyle,
                            ),
                            if (overflows)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.xxs,
                                ),
                                child: Text(
                                  'journal.read_more'.tr(),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    if (tags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          for (final tag in tags)
                            JournalMetaChip(
                              label: '#$tag',
                              color: AppColors.textSecondary,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Habit exists, no entries (STX-N026): gold open-book disc, title, message
/// and three writing prompts that open the editor with the prompt as hint.
class _JournalEmptyView extends StatelessWidget {
  const _JournalEmptyView({required this.onPromptPressed});

  final ValueChanged<String> onPromptPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final prompts = <String>[
      for (var i = 1; i <= 3; i++) 'journal.prompt_$i'.tr(),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.airy,
        AppSpacing.pageHorizontal,
        MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    AppColors.primary.withValues(alpha: 0.18),
                    AppColors.primary.withValues(alpha: 0.03),
                  ],
                ),
              ),
              child: const Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  AppIcon(
                    icon: HugeIconsStrokeRounded.strokeRoundedBookOpen01,
                    size: 36,
                    strokeWidth: 1.6,
                    color: AppColors.primary,
                  ),
                  Positioned(
                    top: 10,
                    right: 12,
                    child: AppIcon(
                      icon: HugeIconsStrokeRounded.strokeRoundedSparkles,
                      size: 12,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'journal.empty_title'.tr(),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(fontSize: 22),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'journal.empty_message'.tr(),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSectionLabel('journal.prompts_title'.tr()),
          const SizedBox(height: AppSpacing.xs),
          for (final (i, prompt) in prompts.indexed) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpacing.xs),
            Material(
              color: AppColors.surfaceLevel1,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: Key('journal-prompt-$i'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => onPromptPressed(prompt),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            prompt,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const AppIcon(
                          icon:
                              HugeIconsStrokeRounded.strokeRoundedArrowRight01,
                          size: 16,
                          color: AppColors.textTertiary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
