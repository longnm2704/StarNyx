import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/domain/entities/starnyx_progress_stats.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

import 'home_star_grid.dart';
import 'home_year_summary_row.dart';

export 'home_grid_utils.dart'
    show homeGridColumnCount, homeGridDateForIndex, homeGridDayCountForYear;

Color homeShellAccentColor(String starnyxHex) {
  return starnyxColorFromHex(starnyxHex);
}

int homeShellDaysLeftInViewedYear({
  required int viewedYear,
  required DateTime todayDate,
}) {
  final normalizedToday = DateTime.utc(
    todayDate.year,
    todayDate.month,
    todayDate.day,
  );
  final yearEnd = DateTime.utc(viewedYear + 1, 1, 1);
  final diff = yearEnd.difference(normalizedToday).inDays;
  return diff < 0 ? 0 : diff;
}

/// Home (Bầu trời): habit pill + profile, year header, year grid, stat
/// cards and the check-in CTA with a journal shortcut (STX-N007..N009).
class HomeShellView extends StatelessWidget {
  const HomeShellView({
    required this.activeStarnyx,
    required this.selectedDate,
    required this.todayDate,
    required this.viewedYear,
    required this.completedDatesForViewedYear,
    required this.progressStats,
    required this.onJumpToTodayPressed,
    required this.onDateSelected,
    required this.onPreviousYearPressed,
    required this.onNextYearPressed,
    required this.onProfilePressed,
    this.onSearchPressed,
    this.onJournalPressed,
    this.onToggleCompletionPressed,
    this.isCheckingIn = false,
    this.completionSuccessAnimationToken,
    this.checkInBlockedReasonKey,
    super.key,
  });

  final StarNyx activeStarnyx;
  final DateTime selectedDate;
  final DateTime todayDate;
  final int viewedYear;
  final List<DateTime> completedDatesForViewedYear;
  final StarNyxProgressStats? progressStats;
  final VoidCallback? onJumpToTodayPressed;
  final ValueChanged<DateTime>? onDateSelected;
  final VoidCallback? onPreviousYearPressed;
  final VoidCallback? onNextYearPressed;
  final VoidCallback? onProfilePressed;

  /// Opens the habit list (the habit pill).
  final VoidCallback? onSearchPressed;

  /// Opens the journal editor for the selected date.
  final VoidCallback? onJournalPressed;
  final VoidCallback? onToggleCompletionPressed;
  final bool isCheckingIn;
  final int? completionSuccessAnimationToken;

  /// Why check-in is disabled for the selected day (translation key).
  final String? checkInBlockedReasonKey;

  bool get _isTodaySelected =>
      selectedDate.year == todayDate.year &&
      selectedDate.month == todayDate.month &&
      selectedDate.day == todayDate.day;

  @override
  Widget build(BuildContext context) {
    final accentColor = homeShellAccentColor(activeStarnyx.color);
    final normalizedSelected = DateTime.utc(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final isLit = completedDatesForViewedYear.any(
      (completed) =>
          DateTime.utc(completed.year, completed.month, completed.day) ==
          normalizedSelected,
    );
    final symbol = activeStarnyx.icon;
    final signName = HabitSymbols.isZodiac(symbol)
        ? 'starnyx_form.zodiac.$symbol'.tr()
        : activeStarnyx.title;
    const sidePadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.pageHorizontal,
    );

    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        children: <Widget>[
          _HeaderGlow(color: accentColor),
          // Bottom inset (incl. the floating nav) goes inside the scroll view
          // so content scrolls under the bar.
          SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageHorizontal,
                          AppSpacing.pageTop,
                          AppSpacing.pageHorizontal,
                          0,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _HabitPill(
                                  habit: activeStarnyx,
                                  color: accentColor,
                                  onPressed: onSearchPressed,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            AppProfileButton(
                              onPressed: onProfilePressed,
                              inkKey: const Key('home-profile-button'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.airy),
                      Padding(
                        padding: sidePadding,
                        child: HomeYearSummaryRow(
                          viewedYear: viewedYear,
                          signName: signName,
                          litCount: progressStats?.totalCompletedCount ?? 0,
                          daysLeft: homeShellDaysLeftInViewedYear(
                            viewedYear: viewedYear,
                            todayDate: todayDate,
                          ),
                          accentColor: accentColor,
                          onPreviousYearPressed: onPreviousYearPressed,
                          onNextYearPressed: onNextYearPressed,
                          onJumpToTodayPressed: _isTodaySelected
                              ? null
                              : onJumpToTodayPressed,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.headerToContent),
                      Padding(
                        padding: sidePadding,
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSunken,
                            borderRadius: BorderRadius.circular(AppRadius.hero),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: HomeStarGrid(
                            viewedYear: viewedYear,
                            selectedDate: selectedDate,
                            todayDate: todayDate,
                            startDate: activeStarnyx.startDate,
                            completedDatesForViewedYear:
                                completedDatesForViewedYear,
                            accentColor: accentColor,
                            symbolKey: symbol,
                            onDateSelected: onDateSelected,
                            completionSuccessAnimationToken:
                                completionSuccessAnimationToken,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.comfy),
                      Padding(
                        padding: sidePadding,
                        child: _StatCards(stats: progressStats),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Padding(
                        padding: sidePadding,
                        child: _CheckInRow(
                          color: accentColor,
                          symbolKey: symbol,
                          isLit: isLit,
                          isToday: _isTodaySelected,
                          dateLabel: DateFormat(
                            'dd/MM',
                            context.locale.toLanguageTag(),
                          ).format(selectedDate),
                          isCheckingIn: isCheckingIn,
                          onPressed: onToggleCompletionPressed,
                          onJournalPressed: onJournalPressed,
                          blockedReason: onToggleCompletionPressed == null
                              ? checkInBlockedReasonKey?.tr()
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Static 520×360 ellipse of the habit color @ 14 % above the header.
class _HeaderGlow extends StatelessWidget {
  const _HeaderGlow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -160,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: Transform.scale(
            scaleX: 520 / 360,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    color.withValues(alpha: 0.14),
                    color.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Habit switcher: sign badge, title and chevron; opens the habit list.
class _HabitPill extends StatelessWidget {
  const _HabitPill({
    required this.habit,
    required this.color,
    required this.onPressed,
  });

  final StarNyx habit;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'home.search_semantics'.tr(),
      child: Material(
        color: AppColors.surfaceLevel1,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          key: const Key('home-search-button'),
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.snug,
              AppSpacing.snug,
              AppSpacing.sm,
              AppSpacing.snug,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: 0.16),
                  ),
                  child: Center(
                    child: AppIcon(
                      icon: HabitSymbols.iconFor(habit.icon),
                      size: 18,
                      color: color,
                      strokeWidth: 2,
                      semanticsLabel: 'home.header_semantics'.tr(
                        args: <String>[habit.title],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.cozy),
                Flexible(
                  child: Text(
                    habit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                ),
                const SizedBox(width: AppSpacing.snug),
                const AppIcon(
                  icon: HugeIconsStrokeRounded.strokeRoundedArrowDown01,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Current streak, best streak and completion rate.
class _StatCards extends StatelessWidget {
  const _StatCards({required this.stats});

  final StarNyxProgressStats? stats;

  @override
  Widget build(BuildContext context) {
    final rate = ((stats?.completionRateForYear ?? 0) * 100).round();
    final cards = <(String, String, String)>[
      ('home-stat-streak', '${stats?.currentStreak ?? 0}', 'home.stat_streak'),
      ('home-stat-best', '${stats?.longestStreak ?? 0}', 'home.stat_best'),
      ('home-stat-rate', '$rate%', 'home.stat_rate'),
    ];
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final (index, (key, value, label)) in cards.indexed) ...<Widget>[
          if (index > 0) const SizedBox(width: AppSpacing.cozy),
          Expanded(
            child: Container(
              key: Key(key),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.comfy,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceLevel1,
                borderRadius: BorderRadius.circular(AppRadius.stat),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.micro),
                  Text(label.tr(), style: textTheme.labelMedium),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Primary check-in button (habit color) plus a square journal button.
class _CheckInRow extends StatelessWidget {
  const _CheckInRow({
    required this.color,
    required this.symbolKey,
    required this.isLit,
    required this.isToday,
    required this.dateLabel,
    required this.isCheckingIn,
    required this.onPressed,
    required this.onJournalPressed,
    required this.blockedReason,
  });

  final Color color;
  final String symbolKey;
  final bool isLit;
  final bool isToday;
  final String dateLabel;
  final bool isCheckingIn;
  final VoidCallback? onPressed;
  final VoidCallback? onJournalPressed;
  final String? blockedReason;

  @override
  Widget build(BuildContext context) {
    final label = switch ((isLit, isToday)) {
      (false, true) => 'home.checkin_light_today'.tr(),
      (true, true) => 'home.checkin_lit'.tr(),
      (false, false) => 'home.checkin_light_date'.tr(args: <String>[dateLabel]),
      (true, false) => 'home.checkin_lit_date'.tr(args: <String>[dateLabel]),
    };
    final semantics = switch ((isLit, isToday)) {
      (false, true) => 'home.checkin_light_today_semantics'.tr(),
      (true, true) => 'home.checkin_lit_semantics'.tr(),
      (false, false) => 'home.checkin_light_day_semantics'.tr(),
      (true, false) => 'home.checkin_lit_day_semantics'.tr(),
    };
    // onPrimary text must reach 4.5:1 on the habit color; colors that fail
    // fall back to an outline button with primary text.
    final readable = starnyxContrastRatio(AppColors.onPrimary, color) >= 4.5;
    final variant = isLit || !readable
        ? AppPrimaryButtonVariant.outline
        : AppPrimaryButtonVariant.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Semantics(
                label: blockedReason ?? semantics,
                excludeSemantics: true,
                button: true,
                enabled: onPressed != null,
                child: AppPrimaryButton(
                  key: const Key('home-selected-date-button'),
                  label: label,
                  icon: HabitSymbols.iconFor(symbolKey),
                  variant: variant,
                  color: color,
                  foregroundColor: !isLit && !readable
                      ? AppColors.textPrimary
                      : null,
                  isLoading: isCheckingIn,
                  onPressed: onPressed,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.cozy),
            Tooltip(
              message: 'home.journal_semantics'.tr(),
              child: Material(
                color: AppColors.surfaceLevel1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.group),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: InkWell(
                  key: const Key('home-journal-button'),
                  borderRadius: BorderRadius.circular(AppRadius.group),
                  onTap: onJournalPressed,
                  child: SizedBox.square(
                    dimension: AppSize.cta,
                    child: Center(
                      child: AppIcon(
                        icon: HugeIconsStrokeRounded.strokeRoundedPencilEdit02,
                        size: 20,
                        color: onJournalPressed == null
                            ? AppColors.textDisabled
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (blockedReason != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            blockedReason!,
            key: const Key('home-checkin-blocked-reason'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
