import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/core/widgets/core_widgets.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_bloc.dart';
import 'package:zodia/features/habit_form/presentation/bloc/habit_form_event.dart';
import 'package:zodia/features/habit_form/presentation/pages/habit_form_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _InMemoryHabitRepository repository;

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    repository = _InMemoryHabitRepository();
    _registerFormTestDependencies(repository);
  });

  tearDown(() async {
    await resetDependencies();
  });

  final submit = find.byKey(const Key('habit-form-submit'));

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // A tall view keeps the whole lazy ListView built.
  Future<void> openForm(
    WidgetTester tester,
    Widget host, {
    bool tall = true,
  }) async {
    if (tall) {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }
    await tester.pumpWidget(_buildLocalizedApp(host));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  bool submitEnabled(WidgetTester tester) =>
      tester.widget<AppPrimaryButton>(submit).onPressed != null;

  testWidgets('create flow saves the habit and pops a result', (tester) async {
    final host = _FormHost();
    await openForm(tester, host);

    expect(find.text('New habit'), findsOneWidget);
    expect(find.text('Save habit'), findsOneWidget);
    expect(find.text('Delete habit'), findsNothing);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('habit-form-title')),
        matching: find.byType(EditableText),
      ),
      'Read',
    );
    await tester.pump();
    expect(find.text('4/60'), findsOneWidget);

    await tapVisible(tester, submit);

    expect(find.text('New habit'), findsNothing);
    expect(host.result?.hasChanges, isTrue);
    expect(host.result?.savedHabit?.title, 'Read');
    expect((await repository.getAllHabits()).single.title, 'Read');
  });

  testWidgets('edit flow prefills and updates the habit', (tester) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    expect(find.text('Edit habit'), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
    expect(find.text('Delete habit'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('habit-form-title')),
        matching: find.byType(EditableText),
      ),
      'Gym daily',
    );
    await tester.pump();
    await tapVisible(tester, submit);

    expect(host.result?.savedHabit?.id, habit.id);
    expect((await repository.getHabitById(habit.id))?.title, 'Gym daily');
  });

  testWidgets('leaving with unsaved edits asks first', (tester) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    await openForm(tester, _FormHost(habit: habit));

    // No edits: back just closes.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Edit habit'), findsNothing);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('habit-form-title')),
        matching: find.byType(EditableText),
      ),
      'Gym daily',
    );
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit habit'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Edit habit'), findsNothing);
    expect((await repository.getHabitById(habit.id))?.title, 'Gym');
  });

  testWidgets('edit keeps an old start date valid in the picker', (
    tester,
  ) async {
    final today = DateTime.now();
    final habit = _habit().copyWith(
      startDate: DateTime(today.year, today.month, today.day - 30),
    );
    await repository.saveHabit(habit);
    await openForm(tester, _FormHost(habit: habit));

    await tapVisible(tester, find.byKey(const Key('habit-form-start-on')));
    expect(tester.takeException(), isNull);
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Another day older than 7 days is rejected, and the form says why.
    tester
        .element(find.byType(HabitFormPage))
        .read<HabitFormBloc>()
        .add(
          HabitFormStartDateChanged(
            DateTime(today.year, today.month, today.day - 20),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('Start date can be at most 7 days ago'), findsOneWidget);
  });

  testWidgets('a legacy symbol is kept unless a sign is picked', (
    tester,
  ) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    // Legacy key shows as the leading "current" tile; no category chips.
    expect(find.byKey(Key('habit-form-symbol-${habit.icon}')), findsOneWidget);
    expect(find.text('Energy'), findsNothing);

    await tapVisible(tester, submit);
    expect(host.result?.savedHabit?.icon, habit.icon);
  });

  testWidgets('picking a zodiac sign saves its key', (tester) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    await tapVisible(tester, find.byKey(const Key('habit-form-symbol-leo')));
    await tapVisible(tester, submit);

    expect(host.result?.savedHabit?.icon, 'leo');
  });

  testWidgets('picking a color selects its swatch and saves it', (
    tester,
  ) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    final gold = find.byKey(const Key('habit-form-color-#F4C46A'));
    expect(tester.getSemantics(gold), isSemantics(isSelected: true));
    await tapVisible(tester, find.byKey(const Key('habit-form-color-#6FD3E8')));
    expect(
      tester.getSemantics(find.byKey(const Key('habit-form-color-#6FD3E8'))),
      isSemantics(isSelected: true),
    );
    await tapVisible(tester, submit);
    expect(host.result?.savedHabit?.color, '#6FD3E8');
  });

  testWidgets('the symbol label names the picked sign', (tester) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    await tapVisible(tester, find.byKey(const Key('habit-form-symbol-leo')));
    expect(find.text('SYMBOL · Leo', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('habit-form-preview')), findsOneWidget);
  });

  testWidgets('CTA is disabled while the title is empty', (tester) async {
    await openForm(tester, _FormHost());

    expect(submitEnabled(tester), isFalse);

    final titleField = find.descendant(
      of: find.byKey(const Key('habit-form-title')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(titleField, 'Walk');
    await tester.pump();
    expect(submitEnabled(tester), isTrue);

    await tester.enterText(titleField, '   ');
    await tester.pump();
    expect(submitEnabled(tester), isFalse);
    expect(find.text('Title is required'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation; cancel keeps the habit', (
    tester,
  ) async {
    final habit = _habit();
    await repository.saveHabit(habit);
    final host = _FormHost(habit: habit);
    await openForm(tester, host);

    await tapVisible(tester, find.byKey(const Key('habit-form-delete')));
    expect(find.text('Delete this habit?'), findsOneWidget);
    expect(
      find.textContaining('Gym', findRichText: true),
      findsAtLeastNWidgets(1),
    );

    await tester.tap(find.byKey(const Key('app-confirm-cancel')));
    await tester.pumpAndSettle();

    expect(find.text('Delete this habit?'), findsNothing);
    expect(find.text('Edit habit'), findsOneWidget);
    expect(await repository.getHabitById(habit.id), isNotNull);

    await tapVisible(tester, find.byKey(const Key('habit-form-delete')));
    await tester.tap(find.byKey(const Key('app-confirm-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Edit habit'), findsNothing);
    expect(host.result?.deletedHabitId, habit.id);
    expect(await repository.getHabitById(habit.id), isNull);
  });

  testWidgets('layout holds at 320px and 2.0 text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final habit = _habit();
    await repository.saveHabit(habit);
    await openForm(tester, _FormHost(habit: habit), tall: false);
    await tester.scrollUntilVisible(
      submit,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

Habit _habit() {
  final today = DateTime.now();
  return Habit(
    id: 'habit-1',
    title: 'Gym',
    description: null,
    color: '#F4C46A',
    startDate: DateTime(today.year, today.month, today.day),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: today,
    updatedAt: today,
  );
}

// ignore: must_be_immutable
class _FormHost extends StatelessWidget {
  _FormHost({this.habit});

  final Habit? habit;
  HabitFormResult? result;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () async {
        result = await HabitFormPage.open(context, habit: habit);
      },
      child: const Text('open'),
    );
  }
}

void _registerFormTestDependencies(_InMemoryHabitRepository repository) {
  final appSettingsRepository = _InMemoryAppSettingsRepository();
  final createUseCase = CreateHabitUseCase(repository, const Uuid());
  final updateUseCase = UpdateHabitUseCase(repository);
  final deleteUseCase = DeleteHabitUseCase(repository, appSettingsRepository);
  final syncUseCase = SyncNotificationsUseCase(
    _FakeNotificationService(),
    repository,
  );

  serviceLocator.registerFactoryParam<HabitFormBloc, Habit?, String?>((
    initialHabit,
    initialColor,
  ) {
    return HabitFormBloc(
      createHabitUseCase: createUseCase,
      updateHabitUseCase: updateUseCase,
      deleteHabitUseCase: deleteUseCase,
      syncNotificationsUseCase: syncUseCase,
      initialHabit: initialHabit,
      initialColor: initialColor,
    );
  });
}

Widget _buildLocalizedApp(Widget child) {
  return EasyLocalization(
    supportedLocales: const <Locale>[Locale('en')],
    fallbackLocale: const Locale('en'),
    path: 'assets/translations',
    useOnlyLangCode: true,
    child: Builder(
      builder: (context) {
        return MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: Scaffold(body: Center(child: child)),
        );
      },
    ),
  );
}

class _InMemoryHabitRepository implements HabitRepository {
  final Map<String, Habit> _items = <String, Habit>{};

  @override
  Future<void> deleteHabitById(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Habit>> getAllHabits() async {
    final items = _items.values.toList(growable: false);
    items.sort((left, right) => left.createdAt.compareTo(right.createdAt));
    return items;
  }

  @override
  Future<Habit?> getHabitById(String id) async => _items[id];

  @override
  Future<void> saveHabit(Habit habit) async {
    _items[habit.id] = habit;
  }

  @override
  Future<void> reorderHabits(List<String> orderedIds) async {}

  @override
  Stream<List<Habit>> watchAllHabits() async* {
    yield await getAllHabits();
  }
}

class _InMemoryAppSettingsRepository implements AppSettingsRepository {
  AppSettings? _settings;

  @override
  Future<AppSettings?> getAppSettings() async => _settings;

  @override
  Future<void> saveAppSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  Stream<AppSettings?> watchAppSettings() async* {
    yield _settings;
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
