import 'package:uuid/uuid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_bloc.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_event.dart';

/// Tests for HabitFormBloc covering:
/// - Create and edit mode initialization
/// - Field-level validation (title, date, reminder time)
/// - Form submission with create/update use cases
/// - Use case error handling and mapping
/// - Edge cases (empty description, whitespace trimming, etc.)
void main() {
  late _InMemoryHabitRepository repository;
  late _InMemoryAppSettingsRepository appSettingsRepository;
  late CreateHabitUseCase createUseCase;
  late UpdateHabitUseCase updateUseCase;
  late DeleteHabitUseCase deleteUseCase;
  late SyncNotificationsUseCase syncNotificationsUseCase;

  /// Sets up mock repository and use cases before each test.
  /// This ensures each test starts with a clean state.
  setUp(() {
    repository = _InMemoryHabitRepository();
    appSettingsRepository = _InMemoryAppSettingsRepository();
    createUseCase = CreateHabitUseCase(repository, const Uuid());
    updateUseCase = UpdateHabitUseCase(repository);
    deleteUseCase = DeleteHabitUseCase(repository, appSettingsRepository);
    syncNotificationsUseCase = SyncNotificationsUseCase(
      _FakeNotificationService(),
      repository,
    );
  });

  test(
    'create mode starts with today and preserves the current reminder time',
    () {
      /// Verifies that create mode:
      /// - Starts with today's date
      /// - Disables reminder by default
      /// - Suggests the current reminder time without rounding
      /// - Shows title validation error (required field)
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      expect(bloc.state.mode, HabitFormMode.create);
      expect(bloc.state.startDate, DateTime(2026, 4, 13));
      expect(bloc.state.reminderEnabled, isFalse);
      expect(bloc.state.reminderTime, '10:20');
      expect(bloc.state.titleError, HabitFormTitleError.empty);
    },
  );

  test('edit mode prefills fields from the existing Habit', () {
    /// Verifies that edit mode:
    /// - Loads all fields from the provided entity
    /// - Sets validation to null (existing data is assumed valid)
    /// - Has null errors initially
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: 'Drink enough water',
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: true,
      reminderTime: '09:30',
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
    );
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    expect(bloc.state.mode, HabitFormMode.edit);
    expect(bloc.state.title, 'Hydrate');
    expect(bloc.state.description, 'Drink enough water');
    expect(bloc.state.color, '#102030');
    expect(bloc.state.startDate, DateTime(2026, 4, 10));
    expect(bloc.state.reminderEnabled, isTrue);
    expect(bloc.state.reminderTime, '09:30');
  });

  test('edit mode preserves an existing reminder time exactly', () {
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: 'Drink enough water',
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: true,
      reminderTime: '09:20',
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
    );
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    expect(bloc.state.reminderTime, '09:20');
  });

  test('changing fields updates validation state', () async {
    /// Verifies that:
    /// - Title changes trigger revalidation (shows error when empty)
    /// - Reminder toggle enables time validation
    /// - Reminder time can be cleared (shows missing error when reminder ON)
    /// - Setting valid time clears the error
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Read'));
    await pumpEventQueue();
    expect(bloc.state.title, 'Read');
    expect(bloc.state.titleError, isNull);

    bloc.add(const HabitFormReminderToggled(true));
    bloc.add(const HabitFormReminderTimeChanged(''));
    await pumpEventQueue();
    expect(bloc.state.reminderTimeError, HabitFormReminderTimeError.missing);

    bloc.add(const HabitFormReminderTimeChanged('07:30'));
    await pumpEventQueue();
    expect(bloc.state.reminderTimeError, isNull);
  });

  test('changing reminder time preserves the selected minutes', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormReminderToggled(true));
    bloc.add(const HabitFormReminderTimeChanged('07:44'));
    await pumpEventQueue();

    expect(bloc.state.reminderTime, '07:44');

    bloc.add(const HabitFormReminderTimeChanged('07:45'));
    await pumpEventQueue();

    expect(bloc.state.reminderTime, '07:45');
  });

  test(
    'enabling reminder fills current time when reminder time is empty',
    () async {
      final existing = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4, 10),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 10, 8),
        updatedAt: DateTime(2026, 4, 10, 8),
      );
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        initialHabit: existing,
        nowBuilder: () => DateTime(2026, 4, 13, 21, 7),
      );

      expect(bloc.state.reminderTime, isEmpty);

      bloc.add(const HabitFormReminderToggled(true));
      await pumpEventQueue();

      expect(bloc.state.reminderEnabled, isTrue);
      expect(bloc.state.reminderTime, '21:07');
      expect(bloc.state.reminderTimeError, isNull);
    },
  );

  test('enabling reminder preserves existing reminder time', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 21, 7),
    );

    bloc.add(const HabitFormReminderTimeChanged('07:45'));
    await pumpEventQueue();
    bloc.add(const HabitFormReminderToggled(true));
    await pumpEventQueue();

    expect(bloc.state.reminderEnabled, isTrue);
    expect(bloc.state.reminderTime, '07:45');
  });

  test('start date older than 7 days surfaces a form error', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Hydrate'));
    bloc.add(HabitFormStartDateChanged(DateTime(2026, 4, 5)));
    await pumpEventQueue();

    expect(bloc.state.startDateError, HabitFormStartDateError.tooFarInPast);
  });

  test('create mode defaults icon to aries', () {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    expect(bloc.state.icon, 'aries');
  });

  test('edit mode loads the saved icon from the initial Habit', () {
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
      icon: 'flame',
    );
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    expect(bloc.state.icon, 'flame');
  });

  test('changing icon updates state without validation errors', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormIconChanged('clover'));
    await pumpEventQueue();

    expect(bloc.state.icon, 'clover');
    expect(bloc.state.canSubmit, isFalse);
  });

  test('submit passes the selected icon to the created Habit', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Read'));
    bloc.add(const HabitFormIconChanged('clover'));
    await pumpEventQueue();

    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.success);
    expect(bloc.state.savedHabit?.icon, 'clover');
    final saved = await repository.getHabitById(bloc.state.savedHabit!.id);
    expect(saved?.icon, 'clover');
  });

  test('submit persists the edited icon on update', () async {
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
      icon: 'star',
    );
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormIconChanged('flame'));
    await pumpEventQueue();

    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.success);
    expect(bloc.state.savedHabit?.icon, 'flame');
    final saved = await repository.getHabitById('habit-1');
    expect(saved?.icon, 'flame');
  });

  test('title longer than 60 characters surfaces a form error', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(HabitFormTitleChanged('a' * 61));
    await pumpEventQueue();

    expect(bloc.state.titleError, HabitFormTitleError.tooLong);
    expect(bloc.state.canSubmit, isFalse);
  });

  test(
    'description longer than 160 characters surfaces a form error',
    () async {
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      bloc.add(const HabitFormTitleChanged('Hydrate'));
      bloc.add(HabitFormDescriptionChanged('a' * 161));
      await pumpEventQueue();

      expect(bloc.state.descriptionError, HabitFormDescriptionError.tooLong);
      expect(bloc.state.canSubmit, isFalse);
    },
  );

  test(
    'correcting long title and description clears their form errors',
    () async {
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      bloc.add(HabitFormTitleChanged('a' * 61));
      bloc.add(HabitFormDescriptionChanged('a' * 161));
      await pumpEventQueue();

      expect(bloc.state.titleError, HabitFormTitleError.tooLong);
      expect(bloc.state.descriptionError, HabitFormDescriptionError.tooLong);

      bloc.add(const HabitFormTitleChanged('Hydrate'));
      bloc.add(const HabitFormDescriptionChanged('Daily check-in'));
      await pumpEventQueue();

      expect(bloc.state.titleError, isNull);
      expect(bloc.state.descriptionError, isNull);
      expect(bloc.state.canSubmit, isTrue);
    },
  );

  test('submit creates a new Habit when the form is valid', () async {
    /// Verifies the complete submit flow:
    /// - Valid form → inProgress → success state
    /// - Whitespace is trimmed (title and description)
    /// - Empty description becomes null (optional field)
    /// - Reminder time is saved when enabled
    /// - Returned entity is populated in savedHabit
    /// - Repository contains the new item
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged(' Read 20 pages '));
    bloc.add(const HabitFormDescriptionChanged('  Before bed  '));
    bloc.add(const HabitFormColorChanged('#ABCDEF'));
    bloc.add(const HabitFormReminderToggled(true));
    bloc.add(const HabitFormReminderTimeChanged('21:00'));
    await pumpEventQueue();

    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.success);
    expect(bloc.state.savedHabit, isNotNull);
    expect(bloc.state.savedHabit?.title, 'Read 20 pages');
    expect(bloc.state.savedHabit?.description, 'Before bed');
    expect(bloc.state.savedHabit?.reminderTime, '21:00');
    expect(await repository.getAllHabits(), hasLength(1));
  });

  test(
    'submit persists the exact reminder time selected by the user',
    () async {
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      bloc.add(const HabitFormTitleChanged('Read 20 pages'));
      bloc.add(const HabitFormReminderToggled(true));
      bloc.add(const HabitFormReminderTimeChanged('21:20'));
      await pumpEventQueue();

      bloc.add(const HabitFormSubmitted());
      await pumpEventQueue(times: 10);

      expect(bloc.state.submissionStatus, AsyncStatus.success);
      expect(bloc.state.savedHabit?.reminderTime, '21:20');
    },
  );

  test('submit updates an existing Habit in edit mode', () async {
    /// Verifies that:
    /// - Edit mode calls updateUseCase instead of createHabitUseCase
    /// - Entity ID is preserved
    /// - Fields are updated correctly
    /// - Success state includes the updated entity
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
    );
    await repository.saveHabit(existing);

    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Hydrate Daily'));
    await pumpEventQueue();
    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.success);
    expect(bloc.state.savedHabit?.id, 'habit-1');
    expect(bloc.state.savedHabit?.title, 'Hydrate Daily');
  });

  test(
    'submit updates an old existing Habit when start date is unchanged',
    () async {
      final existing = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4),
        reminderEnabled: true,
        reminderTime: '09:30',
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      );
      await repository.saveHabit(existing);

      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        initialHabit: existing,
        nowBuilder: () => DateTime(2026, 5, 4, 21),
      );

      bloc.add(const HabitFormTitleChanged('Hydrate Updated'));
      await pumpEventQueue();
      bloc.add(const HabitFormSubmitted());
      await pumpEventQueue(times: 10);

      expect(bloc.state.startDateError, isNull);
      expect(bloc.state.submissionStatus, AsyncStatus.success);
      expect(bloc.state.savedHabit?.id, existing.id);
      expect(bloc.state.savedHabit?.title, 'Hydrate Updated');
      expect(bloc.state.savedHabit?.startDate, DateTime(2026, 4));
      expect(bloc.state.savedHabit?.reminderEnabled, isTrue);
    },
  );

  test(
    'edit mode blocks changing start date to an old different date',
    () async {
      final existing = Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: null,
        color: '#102030',
        startDate: DateTime(2026, 4),
        reminderEnabled: false,
        reminderTime: null,
        createdAt: DateTime(2026, 4, 1, 8),
        updatedAt: DateTime(2026, 4, 1, 8),
      );
      await repository.saveHabit(existing);

      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        initialHabit: existing,
        nowBuilder: () => DateTime(2026, 5, 4, 21),
      );

      bloc.add(HabitFormStartDateChanged(DateTime(2026, 4, 2)));
      await pumpEventQueue();
      bloc.add(const HabitFormSubmitted());
      await pumpEventQueue(times: 10);

      expect(bloc.state.submissionStatus, AsyncStatus.idle);
      expect(bloc.state.startDateError, HabitFormStartDateError.tooFarInPast);
    },
  );

  test('submit drops reminder time when reminder is disabled', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Stretch'));
    bloc.add(const HabitFormReminderTimeChanged('21:00'));
    await pumpEventQueue();
    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.success);
    expect(bloc.state.savedHabit?.reminderEnabled, isFalse);
    expect(bloc.state.savedHabit?.reminderTime, isNull);
  });

  test(
    'submit surfaces validation errors instead of calling use cases',
    () async {
      /// Verifies that:
      /// - Submitting an invalid form (empty title) doesn't call use cases
      /// - Submission status stays idle (no network request)
      /// - Validation errors are displayed immediately
      /// - Repository remains unchanged
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      bloc.add(const HabitFormSubmitted());
      await pumpEventQueue();

      expect(bloc.state.submissionStatus, AsyncStatus.idle);
      expect(bloc.state.titleError, HabitFormTitleError.empty);
      expect(await repository.getAllHabits(), isEmpty);
    },
  );

  test(
    'submit is blocked when description is longer than 160 characters',
    () async {
      final bloc = HabitFormBloc(
        createHabitUseCase: createUseCase,
        updateHabitUseCase: updateUseCase,
        deleteHabitUseCase: deleteUseCase,
        syncNotificationsUseCase: syncNotificationsUseCase,
        nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
      );

      bloc.add(const HabitFormTitleChanged('Hydrate'));
      bloc.add(HabitFormDescriptionChanged('a' * 161));
      await pumpEventQueue();

      bloc.add(const HabitFormSubmitted());
      await pumpEventQueue();

      expect(bloc.state.submissionStatus, AsyncStatus.idle);
      expect(bloc.state.descriptionError, HabitFormDescriptionError.tooLong);
      expect(await repository.getAllHabits(), isEmpty);
    },
  );

  test('submit maps future start dates to form errors', () async {
    /// Verifies that:
    /// - Start dates in the future are rejected
    /// - Error is mapped to form state (not thrown as exception)
    /// - Submission status stays idle (validation error, no use case call)
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Hydrate'));
    bloc.add(HabitFormStartDateChanged(DateTime(2026, 4, 14)));
    await pumpEventQueue();
    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.idle);
    expect(bloc.state.startDateError, HabitFormStartDateError.inFuture);
  });

  test('submit maps start dates older than 7 days to form errors', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormTitleChanged('Hydrate'));
    bloc.add(HabitFormStartDateChanged(DateTime(2026, 4, 5)));
    await pumpEventQueue();
    bloc.add(const HabitFormSubmitted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.submissionStatus, AsyncStatus.idle);
    expect(bloc.state.startDateError, HabitFormStartDateError.tooFarInPast);
  });

  test('delete removes an existing Habit in edit mode', () async {
    final existing = Habit(
      id: 'habit-1',
      title: 'Hydrate',
      description: null,
      color: '#102030',
      startDate: DateTime(2026, 4, 10),
      reminderEnabled: false,
      reminderTime: null,
      createdAt: DateTime(2026, 4, 10, 8),
      updatedAt: DateTime(2026, 4, 10, 8),
    );
    await repository.saveHabit(existing);
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: 'habit-1',
        updatedAt: DateTime(2026, 4, 12, 9),
      ),
    );

    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      initialHabit: existing,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormDeleted());
    await pumpEventQueue(times: 10);

    expect(bloc.state.deletionStatus, AsyncStatus.success);
    expect(bloc.state.deletedHabitId, 'habit-1');
    expect(await repository.getHabitById('habit-1'), isNull);
    expect(
      (await appSettingsRepository.getAppSettings())?.lastSelectedHabitId,
      isNull,
    );
  });

  test('delete event is ignored in create mode', () async {
    final bloc = HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncNotificationsUseCase,
      nowBuilder: () => DateTime(2026, 4, 13, 10, 20),
    );

    bloc.add(const HabitFormDeleted());
    await pumpEventQueue();

    expect(bloc.state.deletionStatus, AsyncStatus.idle);
  });
}

/// In-memory mock repository for testing BLoC logic without database.
/// Implements HabitRepository interface to simulate persistence.
class _InMemoryHabitRepository implements HabitRepository {
  /// Storage map for mocked entities.
  final Map<String, Habit> _items = <String, Habit>{};

  /// Deletes a Habit by ID.
  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  /// Returns all stored Habits sorted by creation date.
  @override
  Future<List<Habit>> getAllHabits() async {
    final items = _items.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  /// Retrieves a single Habit by ID (returns null if not found).
  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  /// Saves (inserts or updates) a Habit entity.
  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  /// Watches all Habits for real-time updates (streams the list once for testing).
  @override
  Stream<List<Habit>> watchAllHabits() async* {
    yield _items.values.toList();
  }
}

class _InMemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings? _settings;

  @override
  Future<AppSettings?> getAppSettings() async => _settings;

  @override
  Future<void> saveAppSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  Stream<AppSettings?> watchAppSettings() async* {
    yield _settings;
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> createReminder(Habit habit) async {}

  @override
  Future<void> updateReminder(Habit habit) async {}

  @override
  Future<void> cancelReminder(String habitId) async {}

  @override
  Future<void> cancelAllReminders() async {}

  @override
  void setTranslator(
    String Function(String key, {Map<String, dynamic>? namedArgs}) tr,
  ) {}
}
