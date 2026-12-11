import 'package:uuid/uuid.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/app/app_bloc_observer.dart';
import 'package:zodia/app/router/app_router.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/domain/entities/habit.dart' as domain;
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/features/home/presentation/bloc/home_bloc.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_bloc.dart';

// Covers the minimal DI contract expected before feature registrations grow.
/// Tests the dependency injection setup ensures all services and factories are properly registered.
/// Verifies that the service locator is accessible globally and behaves as a singleton.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() async {
    await resetDependencies();
  });

  test('registers core app dependencies', () async {
    await configureDependencies();

    expect(serviceLocator.isRegistered<Uuid>(), isTrue);
    expect(serviceLocator.isRegistered<AppRouter>(), isTrue);
    expect(serviceLocator.isRegistered<AppDatabase>(), isTrue);
    expect(serviceLocator.isRegistered<AppLogService>(), isTrue);
    expect(serviceLocator.isRegistered<AppBlocObserver>(), isTrue);
    expect(serviceLocator.isRegistered<NotificationService>(), isTrue);
    expect(serviceLocator.isRegistered<HabitRepository>(), isTrue);
    expect(serviceLocator.isRegistered<CompletionRepository>(), isTrue);
    expect(serviceLocator.isRegistered<JournalEntryRepository>(), isTrue);
    expect(serviceLocator.isRegistered<AppSettingsRepository>(), isTrue);
    expect(serviceLocator.isRegistered<CreateHabitUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<UpdateHabitUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<DeleteHabitUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<LoadHabitsUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<LoadActiveHabitUseCase>(), isTrue);
    expect(
      serviceLocator.isRegistered<LoadHabitProgressStatsUseCase>(),
      isTrue,
    );
    expect(
      serviceLocator.isRegistered<LoadHabitCompletionDatesForYearUseCase>(),
      isTrue,
    );
    expect(serviceLocator.isRegistered<SelectActiveHabitUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<ToggleCompletionUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<SaveHabitOrderUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<SaveJournalEntryUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<ExportDataUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<ImportDataUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<SyncNotificationsUseCase>(), isTrue);
    expect(serviceLocator.isRegistered<HomeBloc>(), isTrue);
    expect(serviceLocator.isRegistered<HabitFormBloc>(), isTrue);
  });

  test('keeps AppRouter as a lazy singleton', () async {
    /// Verifies that the router is created once and reused.
    await configureDependencies();

    final first = serviceLocator<AppRouter>();
    final second = serviceLocator<AppRouter>();

    expect(identical(first, second), isTrue);
  });

  test('exposes the shared GetIt instance', () {
    /// Verifies that the application's serviceLocator is the global GetIt instance.
    /// This ensures consistency across all parts of the app.
    expect(identical(serviceLocator, GetIt.instance), isTrue);
  });

  test('creates HabitFormBloc in create and edit modes', () async {
    /// Verifies that the HabitFormBloc factory correctly handles both modes:
    /// - Create mode: No initialHabit => form starts empty
    /// - Edit mode: initialHabit provided => form prefilled with entity data
    await configureDependencies();

    final createBloc = serviceLocator<HabitFormBloc>();

    /// Get a BLoC instance in create mode (no parameters)

    final editBloc = serviceLocator<HabitFormBloc>(
      param1: domain.Habit(
        id: 'habit-1',
        title: 'Hydrate',
        description: 'Drink enough water',
        color: '#8E5BFF',
        startDate: DateTime(2026, 4, 10),
        reminderEnabled: true,
        reminderTime: '09:30',
        createdAt: DateTime(2026, 4, 10, 8),
        updatedAt: DateTime(2026, 4, 10, 8),
      ),
    );

    expect(createBloc.state.mode, HabitFormMode.create);
    expect(editBloc.state.mode, HabitFormMode.edit);

    /// Verify each BLoC is in the correct mode

    await createBloc.close();
    await editBloc.close();
  });
}
