import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zodia/domain/entities/domain_entities.dart';
import 'package:zodia/domain/repositories/domain_repositories.dart';
import 'package:zodia/domain/usecases/domain_usecases.dart';
import 'package:zodia/features/home/presentation/pages/home_page.dart';
import 'package:zodia/features/home/presentation/widgets/home_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'home page shows an empty state with a create CTA when there is no Habit',
    (tester) async {
      final habitRepository = _InMemoryHabitRepository();
      final completionRepository = _InMemoryCompletionRepository();
      final appSettingsRepository = _InMemoryAppSettingsRepository();

      await tester.pumpWidget(
        _buildLocalizedApp(
          HomePage(
            loadHabitsUseCase: LoadHabitsUseCase(habitRepository),
            loadActiveHabitUseCase: LoadActiveHabitUseCase(
              habitRepository,
              appSettingsRepository,
            ),
            selectActiveHabitUseCase: SelectActiveHabitUseCase(
              habitRepository,
              appSettingsRepository,
            ),
            loadHabitProgressStatsUseCase: LoadHabitProgressStatsUseCase(
              habitRepository,
              completionRepository,
            ),
            loadHabitCompletionDatesForYearUseCase:
                LoadHabitCompletionDatesForYearUseCase(completionRepository),
            toggleCompletionUseCase: ToggleCompletionUseCase(
              habitRepository,
              completionRepository,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(HomeEmptyView), findsOneWidget);
      expect(find.text('The sky is still empty'), findsOneWidget);
      expect(find.text('Create your first habit'), findsOneWidget);
    },
  );
  _emptyViewTests();
}

void _emptyViewTests() {
  testWidgets('empty view CTA fires and fits 320x568 at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    rootBundle.clear();
    var created = 0;

    await tester.pumpWidget(
      _buildLocalizedApp(
        HomeEmptyView(
          year: 2024,
          onCreatePressed: () => created++,
          onProfilePressed: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('366 stars waiting to be lit'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('home-empty-create')));
    await tester.tap(find.byKey(const Key('home-empty-create')));
    expect(created, 1);
    expect(tester.takeException(), isNull);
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
          home: Scaffold(body: child),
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

class _InMemoryCompletionRepository implements CompletionRepository {
  final Map<String, Completion> _items = <String, Completion>{};

  @override
  Future<void> deleteCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    _items.remove(_key(habitId, date));
  }

  @override
  Future<void> deleteCompletionsForHabit(String habitId) async {
    _items.removeWhere((_, value) => value.habitId == habitId);
  }

  @override
  Future<Completion?> getCompletionByDate({
    required String habitId,
    required DateTime date,
  }) async {
    return _items[_key(habitId, date)];
  }

  @override
  Future<List<Completion>> getCompletionsForHabit(String habitId) async {
    final items = _items.values
        .where((item) => item.habitId == habitId)
        .toList(growable: false);
    items.sort((left, right) => left.date.compareTo(right.date));
    return items;
  }

  @override
  Future<void> saveCompletion(Completion completion) async {
    _items[_key(completion.habitId, completion.date)] = completion;
  }

  @override
  Stream<List<Completion>> watchCompletionsForHabit(String habitId) async* {
    yield await getCompletionsForHabit(habitId);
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

String _key(String habitId, DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return '$habitId:${normalized.toIso8601String()}';
}
