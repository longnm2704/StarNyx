import 'package:uuid/uuid.dart';
import 'package:get_it/get_it.dart';
import 'package:zodia/data/db/app_database.dart';
import 'package:zodia/app/app_bloc_observer.dart';
import 'package:zodia/app/router/app_router.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/domain/entities/habit.dart' as domain;
import 'package:zodia/data/repositories/data_repositories.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_bloc.dart';
import 'package:zodia/features/home/presentation/bloc/home_bloc.dart';
import 'package:zodia/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:zodia/features/overview/presentation/bloc/overview_bloc.dart';
import 'package:zodia/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_bloc.dart';

final GetIt serviceLocator = GetIt.instance;

/// Registers all application dependencies in a single setup call.
/// Organizes registration into layers:
/// 1. Repositories (data layer)
/// 2. Use cases (domain layer)
/// 3. BLoC factories (presentation layer)
/// 4. Router and app infrastructure
Future<void> configureDependencies() async {
  // This guard keeps hot restart / repeated bootstrap from double-registering.
  if (serviceLocator.isRegistered<AppRouter>()) {
    return;
  }

  final preferences = await SharedPreferences.getInstance();
  _registerCoreDependencies(preferences);
  _registerServices();
  _registerRepositories();
  _registerUseCases();
  _registerBlocFactories();
}

Future<void> resetDependencies() {
  return serviceLocator.reset();
}

void _registerCoreDependencies(SharedPreferences preferences) {
  // Uuid is a simple utility that doesn't need to be recreated every time, so we can register it as a singleton.
  serviceLocator.registerLazySingleton<Uuid>(Uuid.new);
  // One shared database instance keeps SQLite access consistent across the app.
  serviceLocator.registerLazySingleton<AppDatabase>(AppDatabase.new);
  // Keeping AppRouter injectable makes later navigation changes easier.
  serviceLocator.registerLazySingleton<AppRouter>(AppRouter.new);
  serviceLocator.registerLazySingleton<ActiveHabitColorCache>(
    () => ActiveHabitColorCache(preferences),
  );
  serviceLocator.registerLazySingleton<OnboardingPreferences>(
    () => OnboardingPreferences(preferences),
  );
  serviceLocator.registerLazySingleton<PausedRemindersStore>(
    () => PausedRemindersStore(preferences),
  );
  serviceLocator.registerLazySingleton<AppBlocObserver>(
    () => AppBlocObserver(serviceLocator<AppLogService>()),
  );
}

void _registerServices() {
  serviceLocator.registerLazySingleton<AppLogService>(ConsoleAppLogService.new);
  serviceLocator.registerLazySingleton<NotificationService>(
    () => LocalNotificationService(
      logger: serviceLocator<AppLogService>(),
      tr: (key, {namedArgs}) {
        if (key == 'home.reminder_body') {
          final title = namedArgs?['title'] ?? '';
          return '$title: ready to light today?';
        }
        return key;
      },
    ),
  );
}

void _registerRepositories() {
  // Domain code depends on abstractions while DI wires the Drift implementations.
  serviceLocator.registerLazySingleton<HabitRepository>(
    () => DriftHabitRepository(
      serviceLocator<AppDatabase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<CompletionRepository>(
    () => DriftCompletionRepository(
      serviceLocator<AppDatabase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<JournalEntryRepository>(
    () => DriftJournalEntryRepository(
      serviceLocator<AppDatabase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<AppSettingsRepository>(
    () => DriftAppSettingsRepository(
      serviceLocator<AppDatabase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
}

void _registerUseCases() {
  // Use cases keep UI and blocs focused on orchestration instead of repository details.
  serviceLocator.registerLazySingleton<CreateHabitUseCase>(
    () => CreateHabitUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<Uuid>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<UpdateHabitUseCase>(
    () => UpdateHabitUseCase(
      serviceLocator<HabitRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<DeleteHabitUseCase>(
    () => DeleteHabitUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadHabitsUseCase>(
    () => LoadHabitsUseCase(
      serviceLocator<HabitRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadActiveHabitUseCase>(
    () => LoadActiveHabitUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadHabitProgressStatsUseCase>(
    () => LoadHabitProgressStatsUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadHabitCompletionDatesForYearUseCase>(
    () => LoadHabitCompletionDatesForYearUseCase(
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SelectActiveHabitUseCase>(
    () => SelectActiveHabitUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ToggleCompletionUseCase>(
    () => ToggleCompletionUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SaveHabitOrderUseCase>(
    () => SaveHabitOrderUseCase(
      serviceLocator<HabitRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<CountHabitsCompletedOnDateUseCase>(
    () => CountHabitsCompletedOnDateUseCase(
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadOverviewStatsUseCase>(
    () => LoadOverviewStatsUseCase(
      serviceLocator<LoadHabitsUseCase>(),
      serviceLocator<CompletionRepository>(),
      serviceLocator<LoadHabitProgressStatsUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SaveJournalEntryUseCase>(
    () => SaveJournalEntryUseCase(
      serviceLocator<JournalEntryRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<DeleteJournalEntryUseCase>(
    () => DeleteJournalEntryUseCase(
      serviceLocator<JournalEntryRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<WatchJournalEntriesForHabitUseCase>(
    () => WatchJournalEntriesForHabitUseCase(
      serviceLocator<JournalEntryRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ExportDataUseCase>(
    () => ExportDataUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<CompletionRepository>(),
      serviceLocator<JournalEntryRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ImportDataUseCase>(
    () => ImportDataUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<CompletionRepository>(),
      serviceLocator<JournalEntryRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
      transactionRunner: <T>(Future<T> Function() action) =>
          serviceLocator<AppDatabase>().transaction<T>(action),
    ),
  );
  serviceLocator.registerLazySingleton<SyncNotificationsUseCase>(
    () => SyncNotificationsUseCase(
      serviceLocator<NotificationService>(),
      serviceLocator<HabitRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<DeleteAllDataUseCase>(
    () => DeleteAllDataUseCase(
      serviceLocator<AppDatabase>().clearAll,
      serviceLocator<SyncNotificationsUseCase>(),
      serviceLocator<ActiveHabitColorCache>(),
      serviceLocator<OnboardingPreferences>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SetAllRemindersEnabledUseCase>(
    () => SetAllRemindersEnabledUseCase(
      serviceLocator<HabitRepository>(),
      serviceLocator<SyncNotificationsUseCase>(),
      pausedStore: serviceLocator<PausedRemindersStore>(),
    ),
  );
}

void _registerBlocFactories() {
  serviceLocator.registerFactory<HomeBloc>(
    () => HomeBloc(
      loadHabitsUseCase: serviceLocator<LoadHabitsUseCase>(),
      loadActiveHabitUseCase: serviceLocator<LoadActiveHabitUseCase>(),
      selectActiveHabitUseCase: serviceLocator<SelectActiveHabitUseCase>(),
      loadHabitProgressStatsUseCase:
          serviceLocator<LoadHabitProgressStatsUseCase>(),
      loadHabitCompletionDatesForYearUseCase:
          serviceLocator<LoadHabitCompletionDatesForYearUseCase>(),
      toggleCompletionUseCase: serviceLocator<ToggleCompletionUseCase>(),
      saveHabitOrderUseCase: serviceLocator<SaveHabitOrderUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<HabitListBloc>(
    () => HabitListBloc(
      loadHabitsUseCase: serviceLocator<LoadHabitsUseCase>(),
      loadActiveHabitUseCase: serviceLocator<LoadActiveHabitUseCase>(),
      selectActiveHabitUseCase: serviceLocator<SelectActiveHabitUseCase>(),
      saveHabitOrderUseCase: serviceLocator<SaveHabitOrderUseCase>(),
      countHabitsCompletedOnDateUseCase:
          serviceLocator<CountHabitsCompletedOnDateUseCase>(),
      loadProgressStatsUseCase: serviceLocator<LoadHabitProgressStatsUseCase>(),
      loadCompletionDatesUseCase:
          serviceLocator<LoadHabitCompletionDatesForYearUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<OverviewBloc>(
    () => OverviewBloc(
      loadOverviewStatsUseCase: serviceLocator<LoadOverviewStatsUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<JournalBloc>(
    () => JournalBloc(
      saveJournalEntryUseCase: serviceLocator<SaveJournalEntryUseCase>(),
      watchJournalEntriesForHabitUseCase:
          serviceLocator<WatchJournalEntriesForHabitUseCase>(),
      deleteJournalEntryUseCase: serviceLocator<DeleteJournalEntryUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<SettingsBloc>(
    () => SettingsBloc(
      exportDataUseCase: serviceLocator<ExportDataUseCase>(),
      importDataUseCase: serviceLocator<ImportDataUseCase>(),
      syncNotificationsUseCase: serviceLocator<SyncNotificationsUseCase>(),
      loadHabitsUseCase: serviceLocator<LoadHabitsUseCase>(),
      loadActiveHabitUseCase: serviceLocator<LoadActiveHabitUseCase>(),
      loadHabitProgressStatsUseCase:
          serviceLocator<LoadHabitProgressStatsUseCase>(),
      setAllRemindersEnabledUseCase:
          serviceLocator<SetAllRemindersEnabledUseCase>(),
      deleteAllDataUseCase: serviceLocator<DeleteAllDataUseCase>(),
      loadStorageStats: serviceLocator<AppDatabase>().loadStorageStats,
      loadCompletionDatesForYearUseCase:
          serviceLocator<LoadHabitCompletionDatesForYearUseCase>(),
      hasNotificationPermission:
          serviceLocator<NotificationService>().hasPermission,
      logger: serviceLocator<AppLogService>(),
    ),
  );

  /// Registers HabitFormBloc as a factory with optional parameter support.
  ///
  /// GetIt's registerFactoryParam allows the BLoC to be created in two modes:
  /// - **Create mode**: Called with no parameters or param1=null → new form
  /// - **Edit mode**: Called with param1=Habit → form prefilled with entity data
  ///
  /// Usage:
  /// ```dart
  /// // Create mode
  /// final bloc = serviceLocator<HabitFormBloc>();
  ///
  /// // Edit mode
  /// final bloc = serviceLocator<HabitFormBloc>(param1: existingHabit);
  /// ```
  ///
  /// The factory automatically injects use cases from the service locator.
  serviceLocator.registerFactoryParam<HabitFormBloc, domain.Habit?, String?>((
    initialHabit,
    initialColor,
  ) {
    return HabitFormBloc(
      createHabitUseCase: serviceLocator<CreateHabitUseCase>(),
      updateHabitUseCase: serviceLocator<UpdateHabitUseCase>(),
      deleteHabitUseCase: serviceLocator<DeleteHabitUseCase>(),
      syncNotificationsUseCase: serviceLocator<SyncNotificationsUseCase>(),
      logger: serviceLocator<AppLogService>(),
      initialHabit: initialHabit,
      initialColor: initialColor,
    );
  });
}
