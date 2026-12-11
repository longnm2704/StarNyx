import 'package:equatable/equatable.dart';
import 'package:zodia/core/constants/enums.dart';
export 'package:zodia/core/constants/enums.dart';
import 'package:zodia/domain/entities/habit.dart';
import 'package:zodia/domain/entities/habit_progress_stats.dart';

class HomeState extends Equatable {
  const HomeState({
    required this.status,
    required this.selectionStatus,
    required this.completionStatus,
    required this.habits,
    required this.selectionFeedbackCount,
    required this.completionFeedbackCount,
    required this.selectedDate,
    required this.viewedYear,
    required this.completedDatesForViewedYear,
    this.lastSelectionRequestedId,
    this.activeHabitId,
    this.progressStats,
  });

  HomeState.initial()
    : this(
        status: HomeStatus.initial,
        selectionStatus: AsyncStatus.idle,
        completionStatus: AsyncStatus.idle,
        habits: const <Habit>[],
        selectionFeedbackCount: 0,
        completionFeedbackCount: 0,
        selectedDate: DateTime(1970, 1, 1),
        viewedYear: 1970,
        completedDatesForViewedYear: const <DateTime>[],
      );

  final HomeStatus status;
  final AsyncStatus selectionStatus;
  final AsyncStatus completionStatus;
  final List<Habit> habits;
  final String? activeHabitId;
  final int selectionFeedbackCount;
  final int completionFeedbackCount;
  final DateTime selectedDate;
  final int viewedYear;
  final List<DateTime> completedDatesForViewedYear;
  final String? lastSelectionRequestedId;
  final HabitProgressStats? progressStats;

  bool get hasData => habits.isNotEmpty;

  HomeState copyWith({
    HomeStatus? status,
    AsyncStatus? selectionStatus,
    AsyncStatus? completionStatus,
    List<Habit>? habits,
    Object? activeHabitId = _unset,
    int? selectionFeedbackCount,
    int? completionFeedbackCount,
    DateTime? selectedDate,
    int? viewedYear,
    List<DateTime>? completedDatesForViewedYear,
    Object? lastSelectionRequestedId = _unset,
    Object? progressStats = _unset,
  }) {
    return HomeState(
      status: status ?? this.status,
      selectionStatus: selectionStatus ?? this.selectionStatus,
      completionStatus: completionStatus ?? this.completionStatus,
      habits: habits ?? this.habits,
      activeHabitId: identical(activeHabitId, _unset)
          ? this.activeHabitId
          : activeHabitId as String?,
      selectionFeedbackCount:
          selectionFeedbackCount ?? this.selectionFeedbackCount,
      completionFeedbackCount:
          completionFeedbackCount ?? this.completionFeedbackCount,
      selectedDate: selectedDate ?? this.selectedDate,
      viewedYear: viewedYear ?? this.viewedYear,
      completedDatesForViewedYear:
          completedDatesForViewedYear ?? this.completedDatesForViewedYear,
      lastSelectionRequestedId: identical(lastSelectionRequestedId, _unset)
          ? this.lastSelectionRequestedId
          : lastSelectionRequestedId as String?,
      progressStats: identical(progressStats, _unset)
          ? this.progressStats
          : progressStats as HabitProgressStats?,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    selectionStatus,
    completionStatus,
    habits,
    activeHabitId,
    selectionFeedbackCount,
    completionFeedbackCount,
    selectedDate,
    viewedYear,
    completedDatesForViewedYear,
    lastSelectionRequestedId,
    progressStats,
  ];
}

const Object _unset = Object();
