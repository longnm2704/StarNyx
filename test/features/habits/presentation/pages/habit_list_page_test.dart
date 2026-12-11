import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_bloc.dart';
import 'package:zodia/features/habits/presentation/bloc/habit_list_event.dart';
import 'package:zodia/features/habits/presentation/pages/habit_list_page.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_bloc.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  tearDown(() async {
    await resetDependencies();
  });

  testWidgets(
    'habit list supports render, reorder, edit, empty, and select flows',
    (WidgetTester tester) async {
      final deps = _TestDeps(
        habits: <Habit>[_hydrate(), _read()],
        activeId: '2',
        completedTodayHabitIds: <String>['1'],
      );
      final emptyDeps = _TestDeps();
      addTearDown(deps.bloc.close);
      addTearDown(emptyDeps.bloc.close);
      _registerFormDependencies(deps);

      await _pumpLocalized(
        tester,
        _HabitListHost(populated: deps.bloc, empty: emptyDeps.bloc),
      );

      // ── Populated list ──────────────────────────────────────────────────
      await tester.tap(find.byKey(const Key('open-populated')));
      await tester.pumpAndSettle();

      expect(find.text('Your constellations'), findsOneWidget);
      expect(find.text('Hydrate'), findsOneWidget);
      expect(find.text('Read'), findsWidgets);
      expect(find.text('Tap to switch · 1 / 2 lit today'), findsOneWidget);
      expect(find.text('no streak yet'), findsWidgets);
      expect(find.byKey(const Key('habit-list-add')), findsOneWidget);
      expect(find.byKey(const Key('habit-list-edit-1')), findsOneWidget);
      expect(find.byKey(const Key('habit-list-edit-2')), findsOneWidget);

      // ── Reorder mode persists the new order ─────────────────────────────
      await tester.tap(find.byKey(const Key('habit-list-edit-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('habit-list-drag-1')), findsOneWidget);
      expect(find.byKey(const Key('habit-list-edit-1')), findsNothing);

      final drag = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('habit-list-drag-1'))),
      );
      await tester.pump();
      await drag.moveBy(const Offset(0, 100));
      await tester.pump(const Duration(milliseconds: 120));
      await drag.moveBy(const Offset(0, 120));
      await tester.pump(const Duration(milliseconds: 120));
      await drag.up();
      await tester.pumpAndSettle();

      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey<String>('habit-list-row-2')))
            .dy,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey<String>('habit-list-row-1')),
              )
              .dy,
        ),
      );

      await tester.tap(find.byKey(const Key('habit-list-edit-toggle')));
      await tester.pumpAndSettle();
      expect(deps.habitRepository.lastReorderedIds, <String>['2', '1']);

      // ── Edit pencil opens the edit form ─────────────────────────────────
      await tester.tap(find.byKey(const Key('habit-list-edit-1')));
      await tester.pumpAndSettle();
      expect(find.text('Edit habit'), findsOneWidget);

      await tester.tap(find.byKey(const Key('habit-form-close')));
      await tester.pumpAndSettle();
      expect(find.text('Your constellations'), findsOneWidget);

      // ── Empty state ─────────────────────────────────────────────────────
      await tester.tap(find.byKey(const Key('habit-list-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-empty')));
      await tester.pumpAndSettle();

      expect(find.text('No habits yet'), findsOneWidget);
      expect(find.text('Create habit'), findsOneWidget);

      // ── Selecting a row stores the active habit and pops ────────────────
      await tester.tap(find.byKey(const Key('habit-list-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-populated')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hydrate'));
      await tester.pumpAndSettle();

      expect(deps.settingsRepository.value?.lastSelectedHabitId, '1');
      expect(find.byKey(const Key('open-habit-list')), findsOneWidget);
    },
  );

  testWidgets('double tap pops once and back saves a pending reorder', (
    WidgetTester tester,
  ) async {
    final deps = _TestDeps(habits: <Habit>[_hydrate(), _read()], activeId: '2');
    final emptyDeps = _TestDeps();
    addTearDown(deps.bloc.close);
    addTearDown(emptyDeps.bloc.close);

    await _pumpLocalized(
      tester,
      _HabitListHost(populated: deps.bloc, empty: emptyDeps.bloc),
    );

    // Reorder, then leave with back instead of Done: the order is kept.
    await tester.tap(find.byKey(const Key('open-populated')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('habit-list-edit-toggle')));
    await tester.pumpAndSettle();
    final drag = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('habit-list-drag-1'))),
    );
    await tester.pump();
    await drag.moveBy(const Offset(0, 100));
    await tester.pump(const Duration(milliseconds: 120));
    await drag.moveBy(const Offset(0, 120));
    await tester.pump(const Duration(milliseconds: 120));
    await drag.up();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('habit-list-back')));
    await tester.pumpAndSettle();
    expect(deps.habitRepository.lastReorderedIds, <String>['2', '1']);

    // Two quick taps on back (or a row) must not pop the host screen too.
    await tester.tap(find.byKey(const Key('open-populated')));
    await tester.pumpAndSettle();
    final back = tester.getCenter(find.byKey(const Key('habit-list-back')));
    await tester.tapAt(back);
    await tester.tapAt(back);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open-habit-list')), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-populated')));
    await tester.pumpAndSettle();
    final row = tester.getCenter(find.text('Hydrate'));
    await tester.tapAt(row);
    await tester.tapAt(row);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('open-habit-list')), findsOneWidget);
  });

  testWidgets('deleting the last habit returns to the screen below', (
    WidgetTester tester,
  ) async {
    final deps = _TestDeps(habits: <Habit>[_hydrate()], activeId: '1');
    final emptyDeps = _TestDeps();
    addTearDown(deps.bloc.close);
    addTearDown(emptyDeps.bloc.close);

    await _pumpLocalized(
      tester,
      _HabitListHost(populated: deps.bloc, empty: emptyDeps.bloc),
    );
    await tester.tap(find.byKey(const Key('open-populated')));
    await tester.pumpAndSettle();
    expect(find.text('Hydrate'), findsWidgets);

    // Same as the edit form deleting it and the page reloading.
    await deps.habitRepository.deleteHabitById('1');
    deps.bloc.add(const HabitListReloadRequested());
    await tester.pumpAndSettle();

    expect(find.byType(HabitListPage), findsNothing);
    expect(find.byKey(const Key('open-habit-list')), findsOneWidget);
  });

  testWidgets('empty list keeps the header at the top', (
    WidgetTester tester,
  ) async {
    final deps = _TestDeps();
    addTearDown(deps.bloc.close);

    await _pumpLocalized(
      tester,
      _HabitListHost(populated: deps.bloc, empty: deps.bloc),
    );
    await tester.tap(find.byKey(const Key('open-empty')));
    await tester.pumpAndSettle();

    expect(find.byType(HabitListPage), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('habit-list-back'))).dy,
      lessThan(100),
    );
  });

  testWidgets('habit list shows the error state and retries', (
    WidgetTester tester,
  ) async {
    final deps = _TestDeps(habits: <Habit>[_hydrate()], activeId: '1');
    final emptyDeps = _TestDeps();
    addTearDown(deps.bloc.close);
    addTearDown(emptyDeps.bloc.close);
    deps.habitRepository.throwOnLoad = true;

    await _pumpLocalized(
      tester,
      _HabitListHost(populated: deps.bloc, empty: emptyDeps.bloc),
    );
    await tester.tap(find.byKey(const Key('open-populated')));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load habits"), findsOneWidget);
    expect(find.text('Hydrate'), findsNothing);

    deps.habitRepository.throwOnLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load habits"), findsNothing);
    expect(find.text('Hydrate'), findsWidgets);
  });
}

class _HabitListHost extends StatelessWidget {
  const _HabitListHost({required this.populated, required this.empty});

  final HabitListBloc populated;
  final HabitListBloc empty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextButton(
              key: const Key('open-habit-list'),
              onPressed: () => _open(context, populated),
              child: const Text('open'),
            ),
            TextButton(
              key: const Key('open-populated'),
              onPressed: () => _open(context, populated),
              child: const Text('open populated'),
            ),
            TextButton(
              key: const Key('open-empty'),
              onPressed: () => _open(context, empty),
              child: const Text('open empty'),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, HabitListBloc bloc) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => HabitListPage(bloc: bloc)));
  }
}

class _TestDeps {
  _TestDeps({
    List<Habit> habits = const <Habit>[],
    String? activeId,
    List<String> completedTodayHabitIds = const <String>[],
  }) : habitRepository = _InMemoryHabitRepository(habits),
       settingsRepository = _InMemoryAppSettingsRepository(
         activeId == null
             ? null
             : AppSettings(
                 lastSelectedHabitId: activeId,
                 updatedAt: DateTime(2026, 4, 1),
               ),
       ) {
    completionRepository = _InMemoryCompletionRepository(
      completedHabitIds: completedTodayHabitIds,
      completedDate: DateTime(2026, 4, 19),
    );
    bloc = HabitListBloc(
      loadHabitsUseCase: LoadHabitsUseCase(habitRepository),
      loadActiveHabitUseCase: LoadActiveHabitUseCase(
        habitRepository,
        settingsRepository,
      ),
      selectActiveHabitUseCase: SelectActiveHabitUseCase(
        habitRepository,
        settingsRepository,
      ),
      saveHabitOrderUseCase: SaveHabitOrderUseCase(habitRepository),
      countHabitsCompletedOnDateUseCase: CountHabitsCompletedOnDateUseCase(
        completionRepository,
      ),
      nowBuilder: () => DateTime(2026, 4, 19, 10, 30),
    );
  }

  final _InMemoryHabitRepository habitRepository;
  final _InMemoryAppSettingsRepository settingsRepository;
  late final _InMemoryCompletionRepository completionRepository;
  late final HabitListBloc bloc;
}

void _registerFormDependencies(_TestDeps deps) {
  serviceLocator.registerFactoryParam<HabitFormBloc, Habit?, void>((
    Habit? initialHabit,
    void _,
  ) {
    return HabitFormBloc(
      createHabitUseCase: CreateHabitUseCase(
        deps.habitRepository,
        const Uuid(),
      ),
      updateHabitUseCase: UpdateHabitUseCase(deps.habitRepository),
      deleteHabitUseCase: DeleteHabitUseCase(
        deps.habitRepository,
        deps.settingsRepository,
      ),
      syncNotificationsUseCase: SyncNotificationsUseCase(
        _FakeNotificationService(),
        deps.habitRepository,
      ),
      initialHabit: initialHabit,
      nowBuilder: () => DateTime(2026, 4, 19, 11),
    );
  });
}

Habit _hydrate() {
  return Habit(
    id: '1',
    title: 'Hydrate',
    description: 'Drink water',
    color: '#DE7B30',
    startDate: DateTime(2026, 4, 1),
    reminderEnabled: true,
    reminderTime: '09:00',
    createdAt: DateTime(2026, 4, 1, 8),
    updatedAt: DateTime(2026, 4, 1, 8),
  );
}

Habit _read() {
  return Habit(
    id: '2',
    title: 'Read',
    description: 'Ten quiet pages',
    color: '#2360E9',
    startDate: DateTime(2026, 4, 2),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: DateTime(2026, 4, 2, 8),
    updatedAt: DateTime(2026, 4, 2, 8),
    icon: 'book',
  );
}

Future<void> _pumpLocalized(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(_buildLocalizedApp(child));
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pumpAndSettle();
}

Widget _buildLocalizedApp(Widget child) {
  return EasyLocalization(
    supportedLocales: const <Locale>[Locale('en')],
    fallbackLocale: const Locale('en'),
    path: 'assets/translations',
    useOnlyLangCode: true,
    child: Builder(
      builder: (BuildContext context) {
        return MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: child,
        );
      },
    ),
  );
}

class _InMemoryHabitRepository implements HabitRepository {
  _InMemoryHabitRepository(List<Habit> habits)
    : _items = <String, Habit>{for (final habit in habits) habit.id: habit},
      _order = habits.map((habit) => habit.id).toList();

  final Map<String, Habit> _items;
  final List<String> _order;
  List<String>? lastReorderedIds;
  bool throwOnLoad = false;

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
    _order.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    if (throwOnLoad) {
      throw StateError('db');
    }
    return <Habit>[
      for (final id in _order)
        if (_items[id] != null) _items[id]!,
    ];
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {
    lastReorderedIds = List<String>.of(orderedIds);
    _order
      ..clear()
      ..addAll(orderedIds);
  }

  @override
  Future<void> saveHabit(Habit habit) async {
    if (!_items.containsKey(habit.id)) {
      _order.add(habit.id);
    }
    _items[habit.id] = habit;
  }

  @override
  Stream<List<Habit>> watchAllHabits() async* {
    yield await getAllHabits();
  }
}

class _InMemoryAppSettingsRepository implements AppSettingsRepository {
  _InMemoryAppSettingsRepository(this.value);

  AppSettings? value;

  @override
  Future<AppSettings?> getAppSettings() async => value;

  @override
  Future<void> saveAppSettings(AppSettings settings) async {
    value = settings;
  }

  @override
  Stream<AppSettings?> watchAppSettings() async* {
    yield value;
  }
}

class _InMemoryCompletionRepository implements CompletionRepository {
  _InMemoryCompletionRepository({
    required List<String> completedHabitIds,
    required DateTime completedDate,
  }) {
    for (final id in completedHabitIds) {
      _completions[_key(id, completedDate)] = Completion(
        habitId: id,
        date: DateTime(
          completedDate.year,
          completedDate.month,
          completedDate.day,
        ),
        completed: true,
      );
    }
  }

  final Map<String, Completion> _completions = <String, Completion>{};

  String _key(String habitId, DateTime date) {
    return '$habitId-${date.year}-${date.month}-${date.day}';
  }

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    _completions.remove(_key(habitId, date));
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {
    _completions.removeWhere((key, _) => key.startsWith('$habitId-'));
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _completions[_key(habitId, date)];
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) async {
    return _completions.values
        .where((completion) => completion.habitId == habitId)
        .toList(growable: false);
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _completions[_key(completion.habitId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) {
    return Stream<List<Completion>>.fromIterable(<List<Completion>>[
      _completions.values
          .where((completion) => completion.habitId == habitId)
          .toList(growable: false),
    ]);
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
