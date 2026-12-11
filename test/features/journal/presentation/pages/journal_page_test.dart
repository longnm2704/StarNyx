import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/domain/entities/domain_entities.dart';
import 'package:starnyx/domain/repositories/domain_repositories.dart';
import 'package:starnyx/domain/usecases/domain_usecases.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_detail_page.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_editor_page.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  final habit = StarNyx(
    id: 'habit-1',
    title: 'Đọc sách',
    description: null,
    color: '#10B981',
    startDate: DateTime(2026, 11, 1),
    reminderEnabled: false,
    reminderTime: null,
    createdAt: DateTime(2026, 11, 1, 8),
    updatedAt: DateTime(2026, 11, 1, 8),
  );

  JournalEntry entry(int id, String content, DateTime at) => JournalEntry(
    id: id,
    starnyxId: 'habit-1',
    date: DateTime(at.year, at.month, at.day),
    content: content,
    createdAt: at,
  );

  testWidgets('renders entries with title, timestamp and habit subtitle', (
    tester,
  ) async {
    final repository = _InMemoryJournalEntryRepository([
      entry(1, 'Buổi sáng yên tĩnh', DateTime(2026, 11, 19, 13, 44)),
      entry(2, 'Tập gym\nGiải tỏa căng thẳng', DateTime(2026, 11, 19, 13, 45)),
    ]);
    await _render(tester, repository, habit);

    expect(find.text('Nhật ký'), findsOneWidget);
    // Habit name in each card header.
    expect(find.text('Đọc sách'), findsNWidgets(2));
    expect(find.text('Buổi sáng yên tĩnh'), findsOneWidget);
    expect(find.text('Tập gym\nGiải tỏa căng thẳng'), findsOneWidget);
    // Date column: day and month overline.
    expect(find.text('19'), findsNWidgets(2));
    expect(find.byKey(const Key('journal-compose')), findsOneWidget);
    expect(find.byType(JournalEntryCard), findsNWidgets(2));
  });

  testWidgets('search filters entries by content', (tester) async {
    final repository = _InMemoryJournalEntryRepository([
      entry(1, 'Uống trà xanh', DateTime(2026, 11, 18, 9)),
      entry(2, 'Chạy bộ buổi tối', DateTime(2026, 11, 19, 20)),
    ]);
    await _render(tester, repository, habit);

    await tester.tap(find.byKey(const Key('journal-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-search-field')),
      'chạy',
    );
    await tester.pump();

    expect(find.text('Chạy bộ buổi tối'), findsOneWidget);
    expect(find.text('Uống trà xanh'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('journal-search-field')),
      'không có',
    );
    await tester.pump();
    expect(find.text('Không có ghi chú nào khớp.'), findsOneWidget);
  });

  testWidgets('the compose card opens the editor and saves for today', (
    tester,
  ) async {
    final repository = _InMemoryJournalEntryRepository([]);
    await _render(tester, repository, habit);

    await tester.tap(find.byKey(const Key('journal-compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-editor-input')),
      'Một ngày nhẹ nhàng',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('journal-editor-save')));
    await tester.pumpAndSettle();

    final saved = await repository.getJournalEntriesForStarnyx('habit-1');
    expect(saved.single.content, 'Một ngày nhẹ nhàng');
    expect(find.text('Một ngày nhẹ nhàng'), findsOneWidget);
  });

  testWidgets('editor edits an entry in place keeping id and createdAt', (
    tester,
  ) async {
    final original = entry(1, 'Buổi sáng yên tĩnh', DateTime(2026, 11, 19, 7));
    final repository = _InMemoryJournalEntryRepository([original]);
    await _render(tester, repository, habit);

    final context = tester.element(find.byType(JournalEntryCard));
    unawaited(
      JournalEditorPage.open(
        context,
        bloc: context.read<JournalBloc>(),
        entry: original,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chỉnh sửa ghi chép'), findsOneWidget);
    expect(find.textContaining('19/11'), findsOneWidget);
    final save = find.byKey(const Key('journal-editor-save'));
    await tester.enterText(find.byKey(const Key('journal-editor-input')), ' ');
    await tester.pump();
    expect(tester.widget<TextButton>(save).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('journal-editor-input')),
      'Buổi sáng yên tĩnh và trong lành',
    );
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.byType(JournalEditorPage), findsNothing);
    expect(find.text('Buổi sáng yên tĩnh và trong lành'), findsOneWidget);
    final saved = await repository.getJournalEntriesForStarnyx('habit-1');
    expect(saved, [
      original.copyWith(content: 'Buổi sáng yên tĩnh và trong lành'),
    ]);
  });

  testWidgets('picking a mood offers a sentence start; sleep has its own row', (
    tester,
  ) async {
    final repository = _InMemoryJournalEntryRepository([]);
    await _render(tester, repository, habit);

    await tester.tap(find.byKey(const Key('journal-compose')));
    await tester.pumpAndSettle();
    final use = find.byKey(const Key('journal-mood-suggestion-use'));
    expect(use, findsNothing);

    await tester.tap(find.byKey(const Key('journal-mood-calm')));
    await tester.pump();
    await tester.ensureVisible(use);
    await tester.tap(use);
    await tester.pump();
    final input = tester.widget<TextField>(
      find.byKey(const Key('journal-editor-input')),
    );
    expect(input.controller!.text, 'journal.mood_suggestion_calm'.tr());
    expect(use, findsNothing);

    // Sleep and the keyword field each take the full width.
    final sleep = tester.getSize(find.byKey(const Key('journal-sleep-button')));
    final tags = tester.getRect(find.byKey(const Key('journal-tag-input')));
    expect(sleep.width, greaterThan(tags.width));
    expect(
      tester.getRect(find.byKey(const Key('journal-sleep-button'))).bottom,
      lessThan(tags.top),
    );
  });

  testWidgets('editor saves mood, energy, sleep and tags; card shows chips', (
    tester,
  ) async {
    final repository = _InMemoryJournalEntryRepository([]);
    await _render(tester, repository, habit);

    await tester.tap(find.byKey(const Key('journal-compose')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-editor-input')),
      'Ngủ sớm',
    );
    await tester.tap(find.byKey(const Key('journal-mood-energized')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('journal-mood-calm')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('journal-energy-4')));
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('journal-sleep-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('journal-sleep-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('journal-sleep-done')));
    await tester.pumpAndSettle();
    expect(find.text('7h 00m'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('journal-tag-input')));
    await tester.enterText(
      find.byKey(const Key('journal-tag-input')),
      '#NguSom',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('#NguSom'), findsOneWidget);
    // A tag left in the field is saved too.
    await tester.enterText(find.byKey(const Key('journal-tag-input')), 'Detox');

    await tester.tap(find.byKey(const Key('journal-editor-save')));
    await tester.pumpAndSettle();

    final saved = (await repository.getJournalEntriesForStarnyx(
      'habit-1',
    )).single;
    expect(saved.mood, JournalMood.calm);
    expect(saved.energy, 4);
    expect(saved.sleepMinutes, 420);
    expect(saved.tags, <String>['NguSom', 'Detox']);

    final card = find.byType(JournalEntryCard);
    expect(
      find.descendant(of: card, matching: find.text('Bình an')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('#NguSom')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('#Detox')),
      findsOneWidget,
    );
  });

  testWidgets('editor edit mode can clear metadata', (tester) async {
    final original = JournalEntry(
      id: 1,
      starnyxId: 'habit-1',
      date: DateTime(2026, 11, 19),
      content: 'Mệt',
      createdAt: DateTime(2026, 11, 19, 22),
      mood: JournalMood.tired,
      energy: 2,
      tags: const <String>['HoiPhuc'],
    );
    final repository = _InMemoryJournalEntryRepository([original]);
    await _render(tester, repository, habit);
    expect(find.text('Mỏi mệt'), findsOneWidget);

    final context = tester.element(find.byType(JournalEntryCard));
    unawaited(
      JournalEditorPage.open(
        context,
        bloc: context.read<JournalBloc>(),
        entry: original,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('journal-mood-tired')));
    await tester.tap(find.byKey(const Key('journal-energy-2')));
    await tester.pump();
    await tester.ensureVisible(find.text('#HoiPhuc'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, '#HoiPhuc'),
        matching: find.byTooltip('Xóa từ khóa HoiPhuc'),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('journal-editor-save')));
    await tester.pumpAndSettle();

    final saved = (await repository.getJournalEntriesForStarnyx(
      'habit-1',
    )).single;
    expect(saved, entry(1, 'Mệt', DateTime(2026, 11, 19, 22)));
  });

  testWidgets('no habits offers a create button; load errors are errors', (
    tester,
  ) async {
    await _render(tester, _InMemoryJournalEntryRepository([]), null);
    expect(find.text('Chưa có thói quen'), findsOneWidget);
    expect(find.text('Tạo thói quen'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await _render(
      tester,
      _InMemoryJournalEntryRepository([]),
      null,
      loadActive: _ThrowingLoadActiveStarNyxUseCase(),
    );
    expect(find.text('Không tải được nhật ký'), findsOneWidget);
    expect(find.text('Chưa có thói quen'), findsNothing);
  });

  testWidgets('editor asks before dropping unsaved edits', (tester) async {
    final original = entry(1, 'Buổi sáng', DateTime(2026, 11, 19, 7));
    final repository = _InMemoryJournalEntryRepository([original]);
    await _render(tester, repository, habit);

    final context = tester.element(find.byType(JournalEntryCard));
    unawaited(
      JournalEditorPage.open(
        context,
        bloc: context.read<JournalBloc>(),
        entry: original,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('journal-editor-input')),
      'Buổi sáng yên',
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('journal-editor-close')));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ các thay đổi?'), findsOneWidget);
    await tester.tap(find.text('Bỏ thay đổi'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('journal-editor-input')), findsNothing);
    expect(
      (await repository.getJournalEntriesForStarnyx('habit-1')).single.content,
      'Buổi sáng',
    );
  });

  testWidgets('shows empty state when there are no entries', (tester) async {
    await _render(tester, _InMemoryJournalEntryRepository([]), habit);

    expect(find.text('Chưa có gì được ghi lại'), findsOneWidget);
    expect(find.byType(JournalEntryCard), findsNothing);
    expect(find.byKey(const Key('journal-search-button')), findsNothing);

    await tester.tap(find.byKey(const Key('journal-prompt-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('journal-editor-input')), findsOneWidget);
    expect(find.text('Một việc nhỏ bạn đã làm tốt hôm nay'), findsOneWidget);
  });

  testWidgets('empty journal fits 320x568 at 2x text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await _render(tester, _InMemoryJournalEntryRepository([]), habit);

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows error state when entries fail to load', (tester) async {
    await _render(tester, _ThrowingJournalEntryRepository(), habit);

    expect(find.text('Không tải được nhật ký'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  group('detail', () {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final rich = JournalEntry(
      id: 1,
      starnyxId: 'habit-1',
      date: yesterday,
      content: 'Về giường sớm\nĐọc sách dưới đèn vàng.\n> Kỷ luật là tự do',
      createdAt: DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        22,
        45,
      ),
      mood: JournalMood.calm,
      energy: 4,
      sleepMinutes: 465,
      tags: const <String>['NguSom', 'DigitalDetox'],
    );
    final completions = _FakeCompletionRepository(<DateTime>[
      yesterday.subtract(const Duration(days: 1)),
      yesterday,
      today,
    ]);

    Future<void> openDetail(WidgetTester tester, JournalEntry e) async {
      final context = tester.element(find.byType(JournalEntryCard));
      unawaited(
        JournalDetailPage.open(
          context,
          bloc: context.read<JournalBloc>(),
          entry: e,
          habit: habit,
          completionRepository: completions,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('card tap opens the detail screen', (tester) async {
      await _render(tester, _InMemoryJournalEntryRepository([rich]), habit);
      await tester.tap(find.byType(JournalEntryCard));
      await tester.pumpAndSettle();
      expect(find.text('Chi tiết nhật ký'), findsOneWidget);
    });

    testWidgets('renders entry, metadata, quote, lumen and streak', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _render(tester, _InMemoryJournalEntryRepository([rich]), habit);
      await openDetail(tester, rich);

      expect(find.text('Chi tiết nhật ký'), findsOneWidget);
      expect(find.text('Đọc sách'), findsWidgets);
      expect(find.text('Chấm sáng #2'), findsOneWidget);
      expect(find.text('TRẠNG THÁI PHẢN CHIẾU'), findsOneWidget);
      expect(find.text('Bình an'), findsOneWidget);
      expect(find.text('7h 45m'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Năng lượng 4 trên 5',
        ),
        findsOneWidget,
      );
      expect(find.text('Về giường sớm'), findsOneWidget);
      expect(find.text('“Kỷ luật là tự do”'), findsOneWidget);
      // The quote line is lifted out of the body, not shown twice.
      expect(find.text('Đọc sách dưới đèn vàng.'), findsOneWidget);
      expect(find.textContaining('> Kỷ luật'), findsNothing);
      expect(find.text('#NguSom'), findsOneWidget);
      expect(find.text('#DigitalDetox'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-detail-streak')),
          matching: find.textContaining('3'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('omits reflection card and quote when absent', (tester) async {
      final plain = entry(1, 'Chỉ một dòng', DateTime(2026, 11, 19, 7));
      await _render(tester, _InMemoryJournalEntryRepository([plain]), habit);
      await openDetail(tester, plain);

      expect(find.byKey(const Key('journal-detail-reflection')), findsNothing);
      expect(find.byKey(const Key('journal-detail-quote')), findsNothing);
      expect(find.text('Nhật ký ngày 19'), findsOneWidget);
    });

    testWidgets('delete confirms, pops and removes the entry', (tester) async {
      final repository = _InMemoryJournalEntryRepository([rich]);
      await _render(tester, repository, habit);
      await openDetail(tester, rich);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-detail-delete')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(JournalDetailPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-detail-delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xóa'));
      await tester.pumpAndSettle();

      expect(find.byType(JournalDetailPage), findsNothing);
      expect(find.byType(JournalEntryCard), findsNothing);
      expect(await repository.getJournalEntriesForStarnyx('habit-1'), isEmpty);
      expect(find.text('Đã xóa ghi chú. Bạn có thể hoàn tác.'), findsOneWidget);
    });

    testWidgets('edit opens the editor and the detail reflects the save', (
      tester,
    ) async {
      final repository = _InMemoryJournalEntryRepository([rich]);
      await _render(tester, repository, habit);
      await openDetail(tester, rich);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-detail-edit')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(JournalDetailPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-detail-edit')));
      await tester.pumpAndSettle();
      expect(find.byType(JournalEditorPage), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('journal-editor-input')),
        'Tiêu đề mới\nNội dung mới',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('journal-editor-save')));
      await tester.pumpAndSettle();

      expect(find.byType(JournalEditorPage), findsNothing);
      expect(find.text('Tiêu đề mới'), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-detail-back')));
      await tester.pumpAndSettle();
      // The list card shows the whole note.
      expect(find.text('Tiêu đề mới\nNội dung mới'), findsOneWidget);
    });
  });
}

Future<void> _render(
  WidgetTester tester,
  _InMemoryJournalEntryRepository repository,
  StarNyx? habit, {
  LoadActiveStarNyxUseCase? loadActive,
}) async {
  final bloc = JournalBloc(
    saveJournalEntryUseCase: SaveJournalEntryUseCase(repository),
    watchJournalEntriesForStarnyxUseCase: WatchJournalEntriesForStarnyxUseCase(
      repository,
    ),
    deleteJournalEntryUseCase: DeleteJournalEntryUseCase(repository),
    nowBuilder: () => DateTime(2026, 11, 19, 21),
  );
  addTearDown(bloc.close);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('vi')],
      fallbackLocale: const Locale('vi'),
      path: 'assets/translations',
      useOnlyLangCode: true,
      child: Builder(
        builder: (context) => MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: const <Locale>[Locale('vi')],
          localizationsDelegates: context.localizationDelegates,
          home: JournalPage(
            bloc: bloc,
            loadActiveStarNyxUseCase:
                loadActive ?? _FakeLoadActiveStarNyxUseCase(habit),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ThrowingLoadActiveStarNyxUseCase implements LoadActiveStarNyxUseCase {
  @override
  Future<StarNyx?> call({DateTime? now}) async => throw StateError('db');
}

class _FakeLoadActiveStarNyxUseCase implements LoadActiveStarNyxUseCase {
  _FakeLoadActiveStarNyxUseCase(this.habit);

  final StarNyx? habit;

  @override
  Future<StarNyx?> call({DateTime? now}) async => habit;
}

class _InMemoryJournalEntryRepository implements JournalEntryRepository {
  _InMemoryJournalEntryRepository(List<JournalEntry> initial)
    : _items = List<JournalEntry>.of(initial);

  final List<JournalEntry> _items;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  List<JournalEntry> _sorted(String starnyxId) =>
      _items.where((e) => e.starnyxId == starnyxId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<JournalEntry>> getJournalEntriesForStarnyx(
    String starnyxId,
  ) async => _sorted(starnyxId);

  @override
  Stream<List<JournalEntry>> watchJournalEntriesForStarnyx(String starnyxId) {
    return Stream<List<JournalEntry>>.multi((controller) {
      controller.add(_sorted(starnyxId));
      final sub = _changes.stream.listen(
        (_) => controller.add(_sorted(starnyxId)),
      );
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<List<JournalEntry>> getJournalEntriesForDate({
    required String starnyxId,
    required DateTime date,
  }) async => _sorted(starnyxId).where((e) => e.date == date).toList();

  @override
  Future<void> saveJournalEntry(JournalEntry entry) async {
    _items.add(entry.id == 0 ? entry.copyWith(id: _items.length + 1) : entry);
    _changes.add(null);
  }

  @override
  Future<void> updateJournalEntry(JournalEntry entry) async {
    final index = _items.indexWhere((e) => e.id == entry.id);
    if (index >= 0) _items[index] = entry;
    _changes.add(null);
  }

  @override
  Future<void> deleteJournalEntryById(int id) async {
    _items.removeWhere((e) => e.id == id);
    _changes.add(null);
  }

  @override
  Future<void> deleteJournalEntriesForStarnyx(String starnyxId) async {
    _items.removeWhere((e) => e.starnyxId == starnyxId);
    _changes.add(null);
  }
}

class _FakeCompletionRepository implements CompletionRepository {
  _FakeCompletionRepository(this.days);

  final List<DateTime> days;

  @override
  Future<List<Completion>> getCompletionsForStarnyx(String starnyxId) async =>
      <Completion>[
        for (final d in days)
          Completion(starnyxId: starnyxId, date: d, completed: true),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ThrowingJournalEntryRepository extends _InMemoryJournalEntryRepository {
  _ThrowingJournalEntryRepository() : super(<JournalEntry>[]);

  @override
  Stream<List<JournalEntry>> watchJournalEntriesForStarnyx(String starnyxId) =>
      Stream<List<JournalEntry>>.error(StateError('db'));
}
