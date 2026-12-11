import 'package:uuid/uuid.dart';
import 'package:get_it/get_it.dart';
import 'package:starnyx/data/db/app_database.dart';
import 'package:starnyx/app/app_bloc_observer.dart';
import 'package:starnyx/app/router/app_router.dart';
import 'package:starnyx/core/services/core_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/domain/usecases/domain_usecases.dart';
import 'package:starnyx/domain/entities/starnyx.dart' as domain;
import 'package:starnyx/data/repositories/data_repositories.dart';
import 'package:starnyx/domain/repositories/domain_repositories.dart';
import 'package:starnyx/features/habits/presentation/bloc/habit_list_bloc.dart';
import 'package:starnyx/features/home/presentation/bloc/home_bloc.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:starnyx/features/overview/presentation/bloc/overview_bloc.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/starnyx_form/presentation/bloc/starnyx_form_bloc.dart';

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
  serviceLocator.registerLazySingleton<ActiveStarnyxColorCache>(
    () => ActiveStarnyxColorCache(preferences),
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
  serviceLocator.registerLazySingleton<StarNyxRepository>(
    () => DriftStarNyxRepository(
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
  serviceLocator.registerLazySingleton<CreateStarNyxUseCase>(
    () => CreateStarNyxUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<Uuid>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<UpdateStarNyxUseCase>(
    () => UpdateStarNyxUseCase(
      serviceLocator<StarNyxRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<DeleteStarNyxUseCase>(
    () => DeleteStarNyxUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadStarnyxsUseCase>(
    () => LoadStarnyxsUseCase(
      serviceLocator<StarNyxRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadActiveStarNyxUseCase>(
    () => LoadActiveStarNyxUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<LoadStarNyxProgressStatsUseCase>(
    () => LoadStarNyxProgressStatsUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator
      .registerLazySingleton<LoadStarNyxCompletionDatesForYearUseCase>(
        () => LoadStarNyxCompletionDatesForYearUseCase(
          serviceLocator<CompletionRepository>(),
          logger: serviceLocator<AppLogService>(),
        ),
      );
  serviceLocator.registerLazySingleton<SelectActiveStarNyxUseCase>(
    () => SelectActiveStarNyxUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ToggleCompletionUseCase>(
    () => ToggleCompletionUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<CompletionRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SaveStarNyxOrderUseCase>(
    () => SaveStarNyxOrderUseCase(
      serviceLocator<StarNyxRepository>(),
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
      serviceLocator<LoadStarnyxsUseCase>(),
      serviceLocator<CompletionRepository>(),
      serviceLocator<LoadStarNyxProgressStatsUseCase>(),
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
  serviceLocator.registerLazySingleton<WatchJournalEntriesForStarnyxUseCase>(
    () => WatchJournalEntriesForStarnyxUseCase(
      serviceLocator<JournalEntryRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ExportDataUseCase>(
    () => ExportDataUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<CompletionRepository>(),
      serviceLocator<JournalEntryRepository>(),
      serviceLocator<AppSettingsRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<ImportDataUseCase>(
    () => ImportDataUseCase(
      serviceLocator<StarNyxRepository>(),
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
      serviceLocator<StarNyxRepository>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<DeleteAllDataUseCase>(
    () => DeleteAllDataUseCase(
      serviceLocator<AppDatabase>().clearAll,
      serviceLocator<SyncNotificationsUseCase>(),
      serviceLocator<ActiveStarnyxColorCache>(),
      serviceLocator<OnboardingPreferences>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerLazySingleton<SetAllRemindersEnabledUseCase>(
    () => SetAllRemindersEnabledUseCase(
      serviceLocator<StarNyxRepository>(),
      serviceLocator<SyncNotificationsUseCase>(),
      pausedStore: serviceLocator<PausedRemindersStore>(),
    ),
  );
}

void _registerBlocFactories() {
  serviceLocator.registerFactory<HomeBloc>(
    () => HomeBloc(
      loadStarnyxsUseCase: serviceLocator<LoadStarnyxsUseCase>(),
      loadActiveStarNyxUseCase: serviceLocator<LoadActiveStarNyxUseCase>(),
      selectActiveStarNyxUseCase: serviceLocator<SelectActiveStarNyxUseCase>(),
      loadStarNyxProgressStatsUseCase:
          serviceLocator<LoadStarNyxProgressStatsUseCase>(),
      loadStarNyxCompletionDatesForYearUseCase:
          serviceLocator<LoadStarNyxCompletionDatesForYearUseCase>(),
      toggleCompletionUseCase: serviceLocator<ToggleCompletionUseCase>(),
      saveStarNyxOrderUseCase: serviceLocator<SaveStarNyxOrderUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<HabitListBloc>(
    () => HabitListBloc(
      loadStarnyxsUseCase: serviceLocator<LoadStarnyxsUseCase>(),
      loadActiveStarNyxUseCase: serviceLocator<LoadActiveStarNyxUseCase>(),
      selectActiveStarNyxUseCase: serviceLocator<SelectActiveStarNyxUseCase>(),
      saveStarNyxOrderUseCase: serviceLocator<SaveStarNyxOrderUseCase>(),
      countHabitsCompletedOnDateUseCase:
          serviceLocator<CountHabitsCompletedOnDateUseCase>(),
      loadProgressStatsUseCase:
          serviceLocator<LoadStarNyxProgressStatsUseCase>(),
      loadCompletionDatesUseCase:
          serviceLocator<LoadStarNyxCompletionDatesForYearUseCase>(),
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
      watchJournalEntriesForStarnyxUseCase:
          serviceLocator<WatchJournalEntriesForStarnyxUseCase>(),
      deleteJournalEntryUseCase: serviceLocator<DeleteJournalEntryUseCase>(),
      logger: serviceLocator<AppLogService>(),
    ),
  );
  serviceLocator.registerFactory<SettingsBloc>(
    () => SettingsBloc(
      exportDataUseCase: serviceLocator<ExportDataUseCase>(),
      importDataUseCase: serviceLocator<ImportDataUseCase>(),
      syncNotificationsUseCase: serviceLocator<SyncNotificationsUseCase>(),
      loadStarnyxsUseCase: serviceLocator<LoadStarnyxsUseCase>(),
      loadActiveStarNyxUseCase: serviceLocator<LoadActiveStarNyxUseCase>(),
      loadStarNyxProgressStatsUseCase:
          serviceLocator<LoadStarNyxProgressStatsUseCase>(),
      setAllRemindersEnabledUseCase:
          serviceLocator<SetAllRemindersEnabledUseCase>(),
      deleteAllDataUseCase: serviceLocator<DeleteAllDataUseCase>(),
      loadStorageStats: serviceLocator<AppDatabase>().loadStorageStats,
      loadCompletionDatesForYearUseCase:
          serviceLocator<LoadStarNyxCompletionDatesForYearUseCase>(),
      hasNotificationPermission:
          serviceLocator<NotificationService>().hasPermission,
      logger: serviceLocator<AppLogService>(),
    ),
  );

  /// Registers StarnyxFormBloc as a factory with optional parameter support.
  ///
  /// GetIt's registerFactoryParam allows the BLoC to be created in two modes:
  /// - **Create mode**: Called with no parameters or param1=null → new form
  /// - **Edit mode**: Called with param1=StarNyx → form prefilled with entity data
  ///
  /// Usage:
  /// ```dart
  /// // Create mode
  /// final bloc = serviceLocator<StarnyxFormBloc>();
  ///
  /// // Edit mode
  /// final bloc = serviceLocator<StarnyxFormBloc>(param1: existingStarnyx);
  /// ```
  ///
  /// The factory automatically injects use cases from the service locator.
  serviceLocator
      .registerFactoryParam<StarnyxFormBloc, domain.StarNyx?, String?>((
        initialStarnyx,
        initialColor,
      ) {
        return StarnyxFormBloc(
          createStarNyxUseCase: serviceLocator<CreateStarNyxUseCase>(),
          updateStarNyxUseCase: serviceLocator<UpdateStarNyxUseCase>(),
          deleteStarNyxUseCase: serviceLocator<DeleteStarNyxUseCase>(),
          syncNotificationsUseCase: serviceLocator<SyncNotificationsUseCase>(),
          logger: serviceLocator<AppLogService>(),
          initialStarnyx: initialStarnyx,
          initialColor: initialColor,
        );
      });
}
