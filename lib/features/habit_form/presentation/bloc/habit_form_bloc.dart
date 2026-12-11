import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zodia/core/utils/core_utils.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/core/constants/core_constants.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';

import 'habit_form_event.dart';
import 'habit_form_state.dart';

const int _maxHabitTitleLength = 60;
const int _maxHabitDescriptionLength = 160;

/// BLoC that manages the state and business logic for creating and editing Habit entities.
///
/// The BLoC handles:
/// - Field-level validation (title, start date, reminder time)
/// - Submission logic (delegating to use cases)
/// - Use case error mapping
/// - State transitions (idle → inProgress → success/failure)
///
/// The BLoC can be instantiated in two modes:
/// 1. **Create mode**: No initial Habit provided, starts with empty form
/// 2. **Edit mode**: Habit provided, prefills all fields from the entity
///
class HabitFormBloc extends Bloc<HabitFormEvent, HabitFormState> {
  static const int maxTitleLength = _maxHabitTitleLength;
  static const int maxDescriptionLength = _maxHabitDescriptionLength;

  /// Creates a new HabitFormBloc instance.
  ///
  /// Parameters:
  /// - [createHabitUseCase]: Service to persist new Habit entities
  /// - [updateHabitUseCase]: Service to update existing Habit entities
  /// - [nowBuilder]: Callback to get the current date/time (injectable for testing)
  /// - [initialHabit]: If provided, form starts in edit mode; otherwise creates new
  HabitFormBloc({
    required CreateHabitUseCase createHabitUseCase,
    required UpdateHabitUseCase updateHabitUseCase,
    required DeleteHabitUseCase deleteHabitUseCase,
    required SyncNotificationsUseCase syncNotificationsUseCase,
    AppLogService logger = const NoOpAppLogService(),
    DateTime Function()? nowBuilder,
    Habit? initialHabit,
    String? initialColor,
    String? initialIcon,
  }) : _createHabitUseCase = createHabitUseCase,
       _updateHabitUseCase = updateHabitUseCase,
       _deleteHabitUseCase = deleteHabitUseCase,
       _syncNotificationsUseCase = syncNotificationsUseCase,
       _logger = logger,
       _nowBuilder = nowBuilder ?? DateTime.now,
       _initialHabit = initialHabit,
       super(
         _buildInitialState(
           initialHabit,
           (nowBuilder ?? DateTime.now)(),
           initialColor,
           initialIcon,
         ),
       ) {
    // Register event handlers for each event type using on<T>() pattern
    on<HabitFormTitleChanged>(_onTitleChanged);
    on<HabitFormDescriptionChanged>(_onDescriptionChanged);
    on<HabitFormColorChanged>(_onColorChanged);
    on<HabitFormIconChanged>(_onIconChanged);
    on<HabitFormStartDateChanged>(_onStartDateChanged);
    on<HabitFormReminderToggled>(_onReminderToggled);
    on<HabitFormReminderTimeChanged>(_onReminderTimeChanged);
    on<HabitFormSubmitted>(_onSubmitted);
    on<HabitFormDeleted>(_onDeleted);
  }

  /// Injected use case for creating new Habit entities.
  final CreateHabitUseCase _createHabitUseCase;

  /// Injected use case for updating existing Habit entities.
  final UpdateHabitUseCase _updateHabitUseCase;

  /// Injected use case for deleting existing Habit entities.
  final DeleteHabitUseCase _deleteHabitUseCase;

  /// Synchronizes notification schedules after Habit changes.
  final SyncNotificationsUseCase _syncNotificationsUseCase;

  /// Emits debug traces for create/update/delete flows.
  final AppLogService _logger;

  /// Callback to get current date/time (injectable for testing time-dependent logic).
  final DateTime Function() _nowBuilder;

  /// The initial Habit entity when in edit mode (null when in create mode).
  final Habit? _initialHabit;

  /// Builds the initial state for the form based on mode.
  ///
  /// For **edit mode** (when [initialHabit] is provided):
  /// - Prefills all fields from the existing entity
  /// - Sets validation errors to null since existing data is assumed valid
  ///
  /// For **create mode** (when [initialHabit] is null):
  /// - Starts with empty title and description
  /// - Sets start date to today
  /// - Reminder defaults to disabled but suggests the current time as HH:mm
  /// - Shows title validation error (empty) to prompt user input
  static HabitFormState _buildInitialState(
    Habit? initialHabit,
    DateTime now,
    String? initialColor,
    String? initialIcon,
  ) {
    final resolvedIcon =
        initialIcon ?? (initialHabit?.icon ?? HabitSymbols.newHabitKey);

    if (initialHabit != null) {
      return HabitFormState(
        mode: HabitFormMode.edit,
        title: initialHabit.title,
        description: initialHabit.description ?? '',
        color: initialHabit.color,
        icon: resolvedIcon,
        startDate: initialHabit.startDate,
        reminderEnabled: initialHabit.reminderEnabled,
        reminderTime: initialHabit.reminderTime ?? '',
        titleError: null,
        descriptionError: null,
        startDateError: null,
        reminderTimeError: null,
        submissionStatus: AsyncStatus.idle,
        savedHabit: null,
        deletionStatus: AsyncStatus.idle,
        deletedHabitId: null,
      );
    }

    final defaultReminder = ReminderTimeUtils.formatTime(now);

    return HabitFormState(
      mode: HabitFormMode.create,
      title: '',
      description: '',
      color: initialColor ?? AppColors.habitPresetColorHexes.first,
      icon: resolvedIcon,
      startDate: DateUtils.nowDate(now),
      reminderEnabled: false,
      reminderTime: defaultReminder,
      titleError: HabitFormTitleError.empty,
      descriptionError: null,
      startDateError: null,
      reminderTimeError: null,
      submissionStatus: AsyncStatus.idle,
      savedHabit: null,
      deletionStatus: AsyncStatus.idle,
      deletedHabitId: null,
    );
  }

  /// Handles title field changes.
  ///
  /// Always re-validates the form when title changes because:
  /// - It's the only required field
  /// - User needs immediate feedback when typing
  void _onTitleChanged(
    HabitFormTitleChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(
      emit,
      state.copyWith(title: event.title),
      revalidate: true,
    );
  }

  /// Handles description field changes.
  /// Description is optional, but still has a max-length validation.
  void _onDescriptionChanged(
    HabitFormDescriptionChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(
      emit,
      state.copyWith(description: event.description),
      revalidate: true,
    );
  }

  /// Handles color field changes.
  /// Color selection doesn't affect validation (any color is valid).
  void _onColorChanged(
    HabitFormColorChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(emit, state.copyWith(color: event.color));
  }

  /// Handles symbol (icon) selection changes.
  /// Selecting a symbol doesn't affect validation; it persists with the habit.
  void _onIconChanged(
    HabitFormIconChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(emit, state.copyWith(icon: event.icon));
  }

  /// Handles start date field changes.
  /// Revalidates because start date must not be in the future.
  void _onStartDateChanged(
    HabitFormStartDateChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(
      emit,
      state.copyWith(startDate: event.startDate),
      revalidate: true,
    );
  }

  /// Handles reminder toggle.
  /// When toggled on, the form validates that a time is provided.
  /// When toggled off, reminder time validation is skipped.
  void _onReminderToggled(
    HabitFormReminderToggled event,
    Emitter<HabitFormState> emit,
  ) {
    final reminderTime = event.enabled && state.reminderTime.trim().isEmpty
        ? ReminderTimeUtils.formatTime(_nowBuilder())
        : state.reminderTime;

    _emitFieldChange(
      emit,
      state.copyWith(
        reminderEnabled: event.enabled,
        reminderTime: reminderTime,
      ),
      revalidate: true,
    );
  }

  /// Handles reminder time field changes.
  /// Revalidates because time is required when reminder is enabled.
  void _onReminderTimeChanged(
    HabitFormReminderTimeChanged event,
    Emitter<HabitFormState> emit,
  ) {
    _emitFieldChange(
      emit,
      state.copyWith(reminderTime: event.reminderTime),
      revalidate: true,
    );
  }

  /// Handles form submission (Create or Update).
  ///
  /// Process:
  /// 1. Validates all fields; if invalid, emits error state and returns early
  /// 2. Sets submissionStatus to inProgress and clears previous errors
  /// 3. Calls appropriate use case (create or update) with trimmed/normalized data
  /// 4. On success: emits success state with the saved entity
  /// 5. On UseCaseValidationException: maps error code to field errors and displays message
  /// 6. On other exceptions: displays generic error message
  ///
  /// The returned [Habit] entity can be used by the UI to navigate away from the form.
  Future<void> _onSubmitted(
    HabitFormSubmitted event,
    Emitter<HabitFormState> emit,
  ) async {
    final validated = _validatedState(state);
    if (!validated.canSubmit) {
      _logger.debug(
        'HabitForm',
        'submit blocked mode=${state.mode.name} titleError=${validated.titleError} '
            'descriptionError=${validated.descriptionError} '
            'startDateError=${validated.startDateError} '
            'reminderTimeError=${validated.reminderTimeError}',
      );
      emit(validated);
      return;
    }

    emit(
      validated.copyWith(
        submissionStatus: AsyncStatus.inProgress,
        savedHabit: null,
        deletedHabitId: null,
      ),
    );

    try {
      final description = _normalizedDescription(validated.description);
      final reminderTime = validated.reminderEnabled
          ? validated.reminderTime.trim()
          : null;
      final now = _nowBuilder();
      final operation = validated.isEditing ? 'update' : 'create';

      _logger.debug(
        'HabitForm',
        '$operation submit begin initialId=${_initialHabit?.id} '
            'title="${validated.title.trim()}" color=${validated.color} '
            'startDate=${validated.startDate} '
            'reminderEnabled=${validated.reminderEnabled} '
            'reminderTime=$reminderTime now=$now',
      );

      final saved = validated.isEditing
          ? await _updateHabitUseCase(
              _initialHabit!.copyWith(
                title: validated.title.trim(),
                description: description,
                color: validated.color,
                icon: validated.icon,
                startDate: validated.startDate,
                reminderEnabled: validated.reminderEnabled,
                reminderTime: reminderTime,
              ),
              now: now,
              allowPastStartDate: _keepsInitialStartDate(validated.startDate),
            )
          : await _createHabitUseCase(
              title: validated.title.trim(),
              description: description,
              color: validated.color,
              icon: validated.icon,
              startDate: validated.startDate,
              reminderEnabled: validated.reminderEnabled,
              reminderTime: reminderTime,
              now: now,
            );
      _logger.debug(
        'HabitForm',
        '$operation persisted id=${saved.id}; syncing notification',
      );
      await _syncNotificationsUseCase.onHabitSaved(saved);
      _logger.debug('HabitForm', '$operation success id=${saved.id}');

      emit(
        validated.copyWith(
          submissionStatus: AsyncStatus.success,
          savedHabit: saved,
        ),
      );
    } on UseCaseValidationException catch (error) {
      _logger.error(
        'HabitForm',
        'submit validation failed code=${error.code}',
        error: error,
      );
      emit(
        _applyUseCaseValidation(
          validated,
          error,
        ).copyWith(submissionStatus: AsyncStatus.failure, savedHabit: null),
      );
    } catch (error, stackTrace) {
      _logger.error(
        'HabitForm',
        'submit failed mode=${validated.mode.name} initialId=${_initialHabit?.id}',
        error: error,
        stackTrace: stackTrace,
      );
      emit(
        validated.copyWith(
          submissionStatus: AsyncStatus.failure,
          savedHabit: null,
        ),
      );
    }
  }

  Future<void> _onDeleted(
    HabitFormDeleted event,
    Emitter<HabitFormState> emit,
  ) async {
    if (_initialHabit == null || !state.isEditing) {
      return;
    }

    emit(
      state.copyWith(
        deletionStatus: AsyncStatus.inProgress,
        deletedHabitId: null,
        savedHabit: null,
      ),
    );

    try {
      await _deleteHabitUseCase(_initialHabit.id, now: _nowBuilder());
      await _syncNotificationsUseCase.onHabitDeleted(_initialHabit.id);
      emit(
        state.copyWith(
          deletionStatus: AsyncStatus.success,
          deletedHabitId: _initialHabit.id,
        ),
      );
    } catch (_) {
      emit(state.copyWith(deletionStatus: AsyncStatus.failure));
    }
  }

  /// Emits a field change with optional revalidation.
  /// Always resets submission status when a field changes (clearing previous errors).
  void _emitFieldChange(
    Emitter<HabitFormState> emit,
    HabitFormState candidate, {
    bool revalidate = false,
  }) {
    final nextState = revalidate ? _validatedState(candidate) : candidate;
    emit(_resetSubmissionState(nextState));
  }

  /// Resets submission status when user modifies a field.
  /// Clears success/failure state so the submit button can be re-engaged.
  HabitFormState _resetSubmissionState(HabitFormState candidate) {
    return candidate.copyWith(
      submissionStatus: AsyncStatus.idle,
      savedHabit: null,
      deletionStatus: AsyncStatus.idle,
      deletedHabitId: null,
    );
  }

  /// Validates all form fields and returns a state with validation errors.
  ///
  /// Validation rules:
  /// - **Title**: Required (cannot be empty after trim)
  /// - **Title**: Maximum 60 characters after trim
  /// - **Description**: Optional, maximum 160 characters after trim
  /// - **Start date**: Must be within the last 7 days and not in the future
  /// - **Reminder time**: Required if reminder is enabled, must be valid HH:mm format
  HabitFormState _validatedState(HabitFormState candidate) {
    final trimmedTitle = candidate.title.trim();
    final trimmedDescription = candidate.description.trim();
    final titleError = trimmedTitle.isEmpty
        ? HabitFormTitleError.empty
        : trimmedTitle.length > _maxHabitTitleLength
        ? HabitFormTitleError.tooLong
        : null;
    final descriptionError =
        trimmedDescription.length > _maxHabitDescriptionLength
        ? HabitFormDescriptionError.tooLong
        : null;
    final today = DateUtils.nowDate(_nowBuilder());
    final earliestAllowedDate = DateUtils.addDays(today, -7);
    final normalizedStartDate = DateUtils.dateOnly(candidate.startDate);
    final keepsInitialStartDate = _keepsInitialStartDate(normalizedStartDate);
    final startDateError = normalizedStartDate.isAfter(today)
        ? HabitFormStartDateError.inFuture
        : normalizedStartDate.isBefore(earliestAllowedDate) &&
              !(candidate.isEditing && keepsInitialStartDate)
        ? HabitFormStartDateError.tooFarInPast
        : null;
    final reminderTimeError = _reminderTimeErrorFor(candidate);

    return candidate.copyWith(
      titleError: titleError,
      descriptionError: descriptionError,
      startDateError: startDateError,
      reminderTimeError: reminderTimeError,
    );
  }

  /// Maps use case validation exceptions to form field errors.
  /// Called when the use case detects a business logic violation during submission.
  /// This allows the use case to reject data that passed client-side validation.
  HabitFormState _applyUseCaseValidation(
    HabitFormState candidate,
    UseCaseValidationException error,
  ) {
    return switch (error.code) {
      UseCaseValidationCode.startDateInFuture => candidate.copyWith(
        startDateError: HabitFormStartDateError.inFuture,
      ),
      UseCaseValidationCode.startDateTooFarInPast => candidate.copyWith(
        startDateError: HabitFormStartDateError.tooFarInPast,
      ),
      _ => candidate,
    };
  }

  /// Determines if reminder time is valid based on current form state.
  ///
  /// Returns null if no error (validation passed).
  /// Returns [HabitFormReminderTimeError.missing] if reminder is enabled but time is empty.
  /// Returns [HabitFormReminderTimeError.invalid] if time format is invalid.
  HabitFormReminderTimeError? _reminderTimeErrorFor(HabitFormState candidate) {
    if (!candidate.reminderEnabled) {
      return null;
    }

    final trimmed = candidate.reminderTime.trim();
    if (trimmed.isEmpty) {
      return HabitFormReminderTimeError.missing;
    }

    if (!ReminderTimeUtils.isValidTimeString(trimmed)) {
      return HabitFormReminderTimeError.invalid;
    }

    return null;
  }

  /// Normalizes description by trimming whitespace.
  /// Returns null if description is empty (consistent with domain layer expectations).
  String? _normalizedDescription(String description) {
    final trimmed = description.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  bool _keepsInitialStartDate(DateTime startDate) {
    final initial = _initialHabit;
    if (initial == null) {
      return false;
    }

    return DateUtils.isSameDate(startDate, initial.startDate);
  }
}
