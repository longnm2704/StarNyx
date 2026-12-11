import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/data/db/app_database.dart' show AppDatabase;
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/features/settings/presentation/debug_seed.dart';

class _NoopNotifications implements NotificationService {
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<bool> hasPermission() async => true;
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'seeds demo data on a real database and re-running replaces it',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await serviceLocator.reset();
      await configureDependencies();
      final db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );
      serviceLocator
        ..unregister<AppDatabase>()
        ..registerSingleton<AppDatabase>(db)
        ..unregister<NotificationService>()
        ..registerSingleton<NotificationService>(_NoopNotifications());
      addTearDown(() async {
        await db.close();
        await serviceLocator.reset();
      });

      Future<(int, int, int)> counts() async {
        final habits = await serviceLocator<HabitRepository>().getAllHabits();
        var lit = 0;
        var notes = 0;
        for (final h in habits) {
          lit +=
              (await serviceLocator<CompletionRepository>()
                      .getCompletionsForHabit(h.id))
                  .length;
          notes +=
              (await serviceLocator<JournalEntryRepository>()
                      .getJournalEntriesForHabit(h.id))
                  .length;
        }
        return (habits.length, lit, notes);
      }

      await seedDemoData();
      final first = await counts();
      expect(first.$1, 7);
      expect(first.$2, greaterThan(500));
      expect(first.$3, 24);

      await seedDemoData();
      expect(await counts(), first);
    },
  );
}
