import 'package:flutter/material.dart';
import 'package:zodia/core/utils/date_utils.dart' as core_date_utils;
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';

import 'home_shell_view.dart';

bool canToggleCompletionForSelectedDate({
  required DateTime selectedDate,
  required DateTime todayDate,
  required DateTime startDate,
}) {
  return completionBlockedReasonKey(
        selectedDate: selectedDate,
        todayDate: todayDate,
        startDate: startDate,
      ) ==
      null;
}

/// Translation key explaining why the selected day can't be checked in, or
/// null when it can.
String? completionBlockedReasonKey({
  required DateTime selectedDate,
  required DateTime todayDate,
  required DateTime startDate,
}) {
  if (core_date_utils.DateUtils.isFutureDate(selectedDate, today: todayDate)) {
    return 'home.checkin_blocked_future';
  }
  if (core_date_utils.DateUtils.isBeforeStartDate(
    selectedDate,
    startDate: startDate,
  )) {
    return 'home.checkin_blocked_before_start';
  }
  if (!core_date_utils.DateUtils.isEditableWithinDays(
    selectedDate,
    days: 7,
    today: todayDate,
  )) {
    return 'home.checkin_blocked_too_old';
  }
  return null;
}

class ActiveHabitHomeView extends StatelessWidget {
  const ActiveHabitHomeView({
    required this.activeHabit,
    required this.selectedDate,
    required this.todayDate,
    required this.viewedYear,
    required this.completedDatesForViewedYear,
    required this.onDateSelected,
    required this.onJournalPressed,
    required this.onJumpToTodayPressed,
    required this.onPreviousYearPressed,
    required this.onNextYearPressed,
    required this.onProfilePressed,
    required this.onSearchPressed,
    required this.onToggleCompletionPressed,
    required this.isCheckingIn,
    this.completionSuccessAnimationToken,
    this.progressStats,
    super.key,
  });

  final Habit activeHabit;
  final DateTime selectedDate;
  final DateTime todayDate;
  final int viewedYear;
  final List<DateTime> completedDatesForViewedYear;
  final ValueChanged<DateTime> onDateSelected;
  final VoidCallback onJournalPressed;
  final VoidCallback onJumpToTodayPressed;
  final VoidCallback onPreviousYearPressed;
  final VoidCallback onNextYearPressed;
  final VoidCallback? onProfilePressed;
  final VoidCallback? onSearchPressed;
  final VoidCallback onToggleCompletionPressed;
  final bool isCheckingIn;
  final int? completionSuccessAnimationToken;
  final HabitProgressStats? progressStats;

  @override
  Widget build(BuildContext context) {
    final blockedReasonKey = completionBlockedReasonKey(
      selectedDate: selectedDate,
      todayDate: todayDate,
      startDate: activeHabit.startDate,
    );
    final canToggleCompletion = blockedReasonKey == null;
    final canMoveToNextYear = viewedYear < todayDate.year;

    return HomeShellView(
      activeHabit: activeHabit,
      selectedDate: selectedDate,
      todayDate: todayDate,
      viewedYear: viewedYear,
      completedDatesForViewedYear: completedDatesForViewedYear,
      progressStats: progressStats,
      // No journal entries for days that have not happened yet.
      onJournalPressed:
          core_date_utils.DateUtils.isFutureDate(selectedDate, today: todayDate)
          ? null
          : onJournalPressed,
      onJumpToTodayPressed: onJumpToTodayPressed,
      onDateSelected: onDateSelected,
      onPreviousYearPressed: onPreviousYearPressed,
      onNextYearPressed: canMoveToNextYear ? onNextYearPressed : null,
      onProfilePressed: onProfilePressed,
      onSearchPressed: onSearchPressed,
      onToggleCompletionPressed: canToggleCompletion
          ? onToggleCompletionPressed
          : null,
      isCheckingIn: isCheckingIn,
      completionSuccessAnimationToken: completionSuccessAnimationToken,
      checkInBlockedReasonKey: blockedReasonKey,
    );
  }
}
