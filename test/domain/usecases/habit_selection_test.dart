import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';

void main() {
  late _InMemoryHabitRepository habitRepository;
  late _InMemoryAppSettingsRepository appSettingsRepository;
  late SelectActiveHabitUseCase selectUseCase;
  late LoadActiveHabitUseCase loadUseCase;

  setUp(() {
    habitRepository = _InMemoryHabitRepository();
    appSettingsRepository = _InMemoryAppSettingsRepository();
    selectUseCase = SelectActiveHabitUseCase(
      habitRepository,
      appSettingsRepository,
    );
    loadUseCase = LoadActiveHabitUseCase(
      habitRepository,
      appSettingsRepository,
    );
  });

  final habit1 = Habit(
    id: 'habit-1',
    title: 'Hydrate',
    description: null,
    color: '#102030',
    startDate: DateTime(2026, 4, 1),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: DateTime(2026, 4, 1, 8),
    updatedAt: DateTime(2026, 4, 1, 8),
  );

  final habit2 = habit1.copyWith(id: 'habit-2', title: 'Read');

  test('select active use case persists selection and updatedAt', () async {
    await habitRepository.saveHabit(habit1);
    final now = DateTime(2026, 4, 14, 10);

    await selectUseCase('habit-1', now: now);

    final settings = await appSettingsRepository.getAppSettings();
    expect(settings?.lastSelectedHabitId, 'habit-1');
    expect(settings?.updatedAt, now);
  });

  test('select active use case throws when habit does not exist', () async {
    expect(() => selectUseCase('missing-id'), throwsA(isA<StateError>()));
  });

  test('load active use case restores previously selected habit', () async {
    await habitRepository.saveHabit(habit1);
    await habitRepository.saveHabit(habit2);
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: 'habit-2',
        updatedAt: DateTime(2026, 4, 10),
      ),
    );

    final active = await loadUseCase();

    expect(active?.id, 'habit-2');
  });

  test('load active fallback follows reordered display order', () async {
    await habitRepository.saveHabit(habit1.copyWith(displayOrder: 0));
    await habitRepository.saveHabit(habit2.copyWith(displayOrder: 1));

    await habitRepository.reorderHabits(<String>['habit-2', 'habit-1']);

    final active = await loadUseCase(now: DateTime(2026, 4, 14));
    final settings = await appSettingsRepository.getAppSettings();

    expect(active?.id, 'habit-2');
    expect(settings?.lastSelectedHabitId, 'habit-2');
  });

  test('load active restore keeps selected entity after reorder', () async {
    await habitRepository.saveHabit(habit1.copyWith(displayOrder: 0));
    await habitRepository.saveHabit(habit2.copyWith(displayOrder: 1));
    await appSettingsRepository.saveAppSettings(
      AppSettings(
        lastSelectedHabitId: 'habit-1',
        updatedAt: DateTime(2026, 4, 10),
      ),
    );

    await habitRepository.reorderHabits(<String>['habit-2', 'habit-1']);

    final active = await loadUseCase();
    final settings = await appSettingsRepository.getAppSettings();

    expect(active?.id, 'habit-1');
    expect(settings?.lastSelectedHabitId, 'habit-1');
  });

  test('load active use case returns null when no habits exist', () async {
    final active = await loadUseCase();
    expect(active, isNull);
  });
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};

  @override
  Future<void> deleteHabitById(String id) async => _items.remove(id);

  @override
  Future<List<Habit>> getAllHabits() async {
    final items = _items.values.toList(growable: false);
    items.sort((left, right) {
      final orderComparison = left.displayOrder.compareTo(right.displayOrder);
      if (orderComparison != 0) {
        return orderComparison;
      }
      return left.id.compareTo(right.id);
    });
    return items;
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> saveHabit(Habit habit) async => _items[habit.id] = habit;

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    for (var index = 0; index < orderedIds.length; index += 1) {
      final item = _items[orderedIds[index]];
      if (item != null) {
        _items[item.id] = item.copyWith(displayOrder: index);
      }
    }
  }

  @override
  Stream<List<Habit>> watchAllHabits() => throw UnimplementedError();
}

class _InMemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings? _settings;

  @override
  Future<AppSettings?> getAppSettings() async => _settings;

  @override
  Future<void> saveAppSettings(AppSettings settings) async =>
      _settings = settings;

  @override
  Stream<AppSettings?> watchAppSettings() => throw UnimplementedError();
}
