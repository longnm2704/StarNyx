import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zodia/data/db/habit_schema.dart';
import 'package:zodia/domain/entities/storage_stats.dart';

part 'habits_dao.dart';
part 'app_database.g.dart';
part 'completions_dao.dart';
part 'app_settings_dao.dart';
part 'journal_entries_dao.dart';

// Central Drift database entrypoint for the offline MVP.
@DriftDatabase(
  tables: <Type>[Habits, Completions, JournalEntries, AppSettings],
  daos: <Type>[HabitsDao, CompletionsDao, JournalEntriesDao, AppSettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  // Zodia starts from a fresh database (zodia.sqlite); bump this and add an
  // onUpgrade step for the first schema change after release.
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    beforeOpen: (OpeningDetails details) async {
      // Foreign keys stay enabled so cascade and set-null rules are enforced.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Wipes every user table in one transaction and leaves a single empty
  /// app_settings row behind (used by DeleteAllDataUseCase).
  Future<void> clearAll({DateTime? now}) {
    return transaction(() async {
      await delete(completions).go();
      await delete(journalEntries).go();
      await delete(habits).go();
      await delete(appSettings).go();
      await into(
        appSettings,
      ).insert(AppSettingsCompanion.insert(updatedAt: now ?? DateTime.now()));
    });
  }

  /// Size of the SQLite file plus row counts for the backup screen.
  Future<StorageStats> loadStorageStats() async {
    final row = await customSelect(
      'SELECT (SELECT COUNT(*) FROM habits) AS habits, '
      '(SELECT COUNT(*) FROM completions) AS completions, '
      '(SELECT COUNT(*) FROM journal_entries) AS journals',
    ).getSingle();
    final file = await appDatabaseFile();
    return StorageStats(
      bytes: await file.exists() ? await file.length() : 0,
      habitCount: row.read<int>('habits'),
      completionCount: row.read<int>('completions'),
      journalCount: row.read<int>('journals'),
    );
  }
}

/// Location of the app's SQLite file.
Future<File> appDatabaseFile() async {
  final appDirectory = await getApplicationDocumentsDirectory();
  return File('${appDirectory.path}/zodia.sqlite');
}

// Drift opens the SQLite file lazily so startup work stays lightweight.
LazyDatabase _openConnection() {
  return LazyDatabase(
    () async => NativeDatabase.createInBackground(await appDatabaseFile()),
  );
}
