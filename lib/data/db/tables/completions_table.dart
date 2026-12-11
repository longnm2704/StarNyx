import 'package:drift/drift.dart';
import 'package:zodia/data/db/tables/habits_table.dart';

// Date-only completion records for each Habit.
class Completions extends Table {
  @override
  String get tableName => 'completions';

  TextColumn get habitId =>
      text().references(Habits, #id, onDelete: KeyAction.cascade)();

  // Stored as YYYY-MM-DD to keep completion records date-only.
  TextColumn get date => text().withLength(min: 10, max: 10)();

  BoolColumn get completed => boolean().withDefault(const Constant(true))();

  @override
  // One completion record per Habit per date.
  Set<Column<Object>>? get primaryKey => <Column<Object>>{habitId, date};
}
