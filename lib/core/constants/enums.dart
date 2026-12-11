enum AppConfirmActionStyle { neutral, destructive }

enum UseCaseValidationCode {
  startDateInFuture,
  startDateTooFarInPast,
  dateInFuture,
  dateBeforeStartDate,
  completionEditWindowExpired,
}

enum HabitFormMode { create, edit }

enum AsyncStatus { idle, inProgress, success, failure }

enum HabitFormTitleError { empty, tooLong }

enum HabitFormDescriptionError { tooLong }

enum HabitFormStartDateError { inFuture, tooFarInPast }

enum HabitFormReminderTimeError { missing, invalid }

enum HomeStatus { initial, loading, success, failure }

enum OverviewStatus { initial, loading, success, failure }

enum OverviewRange { week, month, year }

enum JournalStatus { initial, loading, success, failure }

enum HomeGridStarDayState { beforeStart, completed, missed, future }
