import 'package:equatable/equatable.dart';
import 'package:zodia/core/constants/core_constants.dart';
import 'package:zodia/core/constants/enums.dart';
import 'package:zodia/domain/entities/habit.dart';

/// Sentinel object used in copyWith() to distinguish null values from unmodified fields.
const Object _unset = Object();

/// Represents the complete state of the Habit form.
///
/// The form manages both user input (title, description, etc.) and validation state,
/// allowing the UI to disable the submit button and display error messages.
///
/// When submission succeeds, [savedHabit] is populated with the created/updated entity,
/// allowing the UI to navigate away or update parent widgets.
class HabitFormState extends Equatable {
  const HabitFormState({
    required this.mode,
    required this.title,
    required this.description,
    required this.color,
    required this.icon,
    required this.startDate,
    required this.reminderEnabled,
    required this.reminderTime,
    required this.titleError,
    required this.descriptionError,
    required this.startDateError,
    required this.reminderTimeError,
    required this.submissionStatus,
    required this.savedHabit,
    required this.deletionStatus,
    required this.deletedHabitId,
  });

  /// Whether the form is creating a new Habit or editing an existing one.
  final HabitFormMode mode;

  /// User-entered title text (validated: not empty after trim).
  final String title;

  /// User-entered description text (optional).
  final String description;

  /// Selected color as a hex string (e.g., '#8E5BFF').
  final String color;

  /// Selected habit symbol key (e.g., 'star', 'clover', 'flame').
  final String icon;

  /// Selected start date (validated: not in the future).
  final DateTime startDate;

  /// Whether the reminder is enabled.
  final bool reminderEnabled;

  /// Reminder time in HH:mm format (validated when reminder is enabled).
  final String reminderTime;

  /// Validation error for title (non-null if invalid).
  final HabitFormTitleError? titleError;

  /// Validation error for description (non-null if invalid).
  final HabitFormDescriptionError? descriptionError;

  /// Validation error for start date (non-null if invalid).
  final HabitFormStartDateError? startDateError;

  /// Validation error for reminder time (non-null if invalid).
  final HabitFormReminderTimeError? reminderTimeError;

  /// Current stage of the form submission process.
  final AsyncStatus submissionStatus;

  /// The successfully saved Habit entity (only populated after successful submission).
  final Habit? savedHabit;

  /// Current stage of the delete process.
  final AsyncStatus deletionStatus;

  /// Deleted Habit id when the delete action succeeds.
  final String? deletedHabitId;

  /// Convenience getter: true if form is in edit mode.
  bool get isEditing => mode == HabitFormMode.edit;

  /// Convenience getter: true if any field has a validation error.
  /// Used to disable the submit button.
  bool get hasValidationErrors =>
      titleError != null ||
      descriptionError != null ||
      startDateError != null ||
      reminderTimeError != null;

  /// Convenience getter: true if the form can be submitted (all validations pass and no request in flight).
  /// UI uses this to enable/disable the submit button.
  bool get canSubmit =>
      submissionStatus != AsyncStatus.inProgress &&
      deletionStatus != AsyncStatus.inProgress &&
      !hasValidationErrors &&
      title.trim().isNotEmpty;

  /// Convenience getter: true if delete action can run.
  bool get canDelete => isEditing && deletionStatus != AsyncStatus.inProgress;

  /// Creates a new state with specified fields replaced.
  /// Uses [_unset] sentinel to distinguish null from unmodified, enabling nullable fields to be explicitly set to null.
  /// This is necessary because the form supports optional fields like description and reminderTime.
  HabitFormState copyWith({
    HabitFormMode? mode,
    String? title,
    String? description,
    String? color,
    String? icon,
    DateTime? startDate,
    bool? reminderEnabled,
    String? reminderTime,
    Object? titleError = _unset,
    Object? descriptionError = _unset,
    Object? startDateError = _unset,
    Object? reminderTimeError = _unset,
    AsyncStatus? submissionStatus,
    Object? savedHabit = _unset,
    AsyncStatus? deletionStatus,
    Object? deletedHabitId = _unset,
  }) {
    return HabitFormState(
      mode: mode ?? this.mode,
      title: title ?? this.title,
      description: description ?? this.description,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      startDate: startDate ?? this.startDate,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      titleError: identical(titleError, _unset)
          ? this.titleError
          : titleError as HabitFormTitleError?,
      descriptionError: identical(descriptionError, _unset)
          ? this.descriptionError
          : descriptionError as HabitFormDescriptionError?,
      startDateError: identical(startDateError, _unset)
          ? this.startDateError
          : startDateError as HabitFormStartDateError?,
      reminderTimeError: identical(reminderTimeError, _unset)
          ? this.reminderTimeError
          : reminderTimeError as HabitFormReminderTimeError?,
      submissionStatus: submissionStatus ?? this.submissionStatus,
      savedHabit: identical(savedHabit, _unset)
          ? this.savedHabit
          : savedHabit as Habit?,
      deletionStatus: deletionStatus ?? this.deletionStatus,
      deletedHabitId: identical(deletedHabitId, _unset)
          ? this.deletedHabitId
          : deletedHabitId as String?,
    );
  }

  /// All properties used for structural equality via Equatable.
  /// Immutable form states are considered equal if all fields match.

  @override
  List<Object?> get props => <Object?>[
    mode,
    title,
    description,
    color,
    icon,
    startDate,
    reminderEnabled,
    reminderTime,
    titleError,
    descriptionError,
    startDateError,
    reminderTimeError,
    submissionStatus,
    savedHabit,
    deletionStatus,
    deletedHabitId,
  ];
}
