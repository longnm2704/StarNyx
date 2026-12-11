import 'package:flutter_test/flutter_test.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';

void main() {
  late _FakeNotificationService notificationService;
  late _InMemoryHabitRepository habitRepository;
  late SyncNotificationsUseCase useCase;

  setUp(() {
    notificationService = _FakeNotificationService();
    habitRepository = _InMemoryHabitRepository();
    useCase = SyncNotificationsUseCase(notificationService, habitRepository);
  });

  test('onHabitSaved updates reminder when reminder is enabled', () async {
    final habit = _sampleHabit(reminderEnabled: true, reminderTime: '09:30');

    await useCase.onHabitSaved(habit);

    expect(notificationService.updatedReminders, <String>[habit.id]);
    expect(notificationService.cancelledReminderIds, isEmpty);
  });

  test('onHabitSaved cancels reminder when reminder is disabled', () async {
    final habit = _sampleHabit(reminderEnabled: false, reminderTime: null);

    await useCase.onHabitSaved(habit);

    expect(notificationService.updatedReminders, isEmpty);
    expect(notificationService.cancelledReminderIds, <String>[habit.id]);
  });

  test('onHabitDeleted cancels reminder for that id', () async {
    await useCase.onHabitDeleted('habit-1');

    expect(notificationService.cancelledReminderIds, <String>['habit-1']);
  });

  test(
    'rebuildAllFromLocalData cancels all then schedules enabled reminders',
    () async {
      await habitRepository.saveHabit(
        _sampleHabit(id: 'a', reminderEnabled: true, reminderTime: '08:00'),
      );
      await habitRepository.saveHabit(
        _sampleHabit(id: 'b', reminderEnabled: false, reminderTime: null),
      );
      await habitRepository.saveHabit(
        _sampleHabit(id: 'c', reminderEnabled: true, reminderTime: '21:00'),
      );

      await useCase.rebuildAllFromLocalData();

      expect(notificationService.cancelAllCount, 1);
      expect(notificationService.createdReminders, <String>['a', 'c']);
    },
  );
}

Habit _sampleHabit({
  String id = 'habit-1',
  required bool reminderEnabled,
  required String? reminderTime,
}) {
  return Habit(
    id: id,
    title: 'Hydrate',
    description: null,
    color: '#102030',
    startDate: DateTime(2026, 4, 10),
    reminderEnabled: reminderEnabled,
    reminderTime: reminderTime,
    createdAt: DateTime(2026, 4, 10, 8),
    updatedAt: DateTime(2026, 4, 10, 8),
  );
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> hasPermission() async => true;

  final List<String> createdReminders = <String>[];
  final List<String> updatedReminders = <String>[];
  final List<String> cancelledReminderIds = <String>[];
  int cancelAllCount = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> createReminder(Habit habit) async {
    createdReminders.add(habit.id);
  }

  @override
  Future<void> updateReminder(Habit habit) async {
    updatedReminders.add(habit.id);
  }

  @override
  Future<void> cancelReminder(String habitId) async {
    cancelledReminderIds.add(habitId);
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCount += 1;
  }

  @override
  void setTranslator(
    String Function(String key, {Map<String, dynamic>? namedArgs}) tr,
  ) {}
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};

  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    final items = _items.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  @override
  Future<Habit?> getHabitById(String id) async {
    return _items[id];
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Stream<List<Habit>> watchAllHabits() async* {
    yield _items.values.toList();
  }
}
