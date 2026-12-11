import 'package:drift/drift.dart';
import 'package:zodia/data/db/tables/habits_table.dart';

// Single-row table for global app state that is not tied to one feature screen.
class AppSettings extends Table {
  @override
  String get tableName => 'app_settings';

  IntColumn get id => integer().withDefault(const Constant(1))();

  TextColumn get lastSelectedHabitId =>
      text().nullable().references(Habits, #id, onDelete: KeyAction.setNull)();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  // MVP keeps a single app settings row keyed as `1`.
  Set<Column<Object>>? get primaryKey => <Column<Object>>{id};
}
