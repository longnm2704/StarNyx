import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/domain/entities/starnyx_progress_stats.dart';
import 'package:starnyx/domain/entities/storage_stats.dart';
import 'package:starnyx/domain/usecases/domain_usecases.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/settings/presentation/pages/backup_page.dart';
import 'package:starnyx/features/settings/presentation/pages/settings_page.dart';

class _MockExport extends Mock implements ExportDataUseCase {}

class _MockImport extends Mock implements ImportDataUseCase {}

class _MockSync extends Mock implements SyncNotificationsUseCase {}

class _MockLoadAll extends Mock implements LoadStarnyxsUseCase {}

class _MockLoadActive extends Mock implements LoadActiveStarNyxUseCase {}

class _MockStats extends Mock implements LoadStarNyxProgressStatsUseCase {}

class _MockSetReminders extends Mock implements SetAllRemindersEnabledUseCase {}

class _MockDeleteAll extends Mock implements DeleteAllDataUseCase {}

final _habit = StarNyx(
  id: 'habit-1',
  title: 'Uống nước',
  description: null,
  color: '#10B981',
  startDate: DateTime(2026, 6, 1),
  reminderEnabled: true,
  reminderTime: '21:00',
  createdAt: DateTime(2026, 6, 1),
  updatedAt: DateTime(2026, 6, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockSetReminders setReminders;
  late _MockDeleteAll deleteAll;
  // Built inside each test body so bloc streams run in the fake-async zone.
  late SettingsBloc Function() makeBloc;

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'StarNyx',
      packageName: 'app.starnyx',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await EasyLocalization.ensureInitialized();

    final loadAll = _MockLoadAll();
    final loadActive = _MockLoadActive();
    final stats = _MockStats();
    setReminders = _MockSetReminders();
    when(loadAll.call).thenAnswer((_) async => <StarNyx>[_habit]);
    when(
      () => loadActive.call(now: any(named: 'now')),
    ).thenAnswer((_) async => _habit);
    when(
      () => stats.call(
        starnyxId: any(named: 'starnyxId'),
        year: any(named: 'year'),
        today: any(named: 'today'),
      ),
    ).thenAnswer(
      (_) async => const StarNyxProgressStats(
        currentStreak: 7,
        longestStreak: 7,
        totalCompletedCount: 7,
        completedCountForYear: 7,
        validDayCountForYear: 10,
        completionRateForYear: 0.7,
      ),
    );
    when(() => setReminders.call(any())).thenAnswer((_) async {});
    deleteAll = _MockDeleteAll();
    when(deleteAll.call).thenAnswer((_) async {});

    makeBloc = () => SettingsBloc(
      exportDataUseCase: _MockExport(),
      importDataUseCase: _MockImport(),
      syncNotificationsUseCase: _MockSync(),
      loadStarnyxsUseCase: loadAll,
      loadActiveStarNyxUseCase: loadActive,
      loadStarNyxProgressStatsUseCase: stats,
      setAllRemindersEnabledUseCase: setReminders,
      deleteAllDataUseCase: deleteAll,
      loadStorageStats: () async => const StorageStats(
        bytes: 0,
        habitCount: 1,
        completionCount: 9999,
        journalCount: 999,
      ),
    );
  });

  testWidgets('renders title, privacy card, and version', (tester) async {
    await _render(tester, makeBloc());

    expect(find.text('Cài đặt'), findsOneWidget);
    expect(find.text('Mọi dữ liệu nằm trên máy.'), findsOneWidget);
    expect(
      find.text('Không tài khoản, không theo dõi, không gửi đi đâu.'),
      findsOneWidget,
    );
    expect(find.text('Nhắc nhở tiếp theo lúc 21:00'), findsOneWidget);
    expect(find.text('Tiếng Việt'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('v1.2.3'), 200);
    expect(find.text('v1.2.3'), findsOneWidget);
  });

  testWidgets('fits a 320pt screen at 2x text without overflow', (
    tester,
  ) async {
    // Regression for STX-U026: trailing values used to squeeze row titles.
    tester.view.physicalSize = const Size(320, 3600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _render(tester, makeBloc());

    expect(find.text('Ngôn ngữ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('language row opens the language picker', (tester) async {
    await _render(tester, makeBloc());

    await tester.tap(find.byKey(const Key('settings-language-row')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('settings-language-picker')), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('日本語'), findsOneWidget);
  });

  testWidgets('reminder switch turns all reminders off', (tester) async {
    await _render(tester, makeBloc());

    await tester.tap(find.byKey(const Key('settings-reminders-switch')));
    await tester.pumpAndSettle();

    verify(() => setReminders.call(false)).called(1);
  });

  for (final (code, expected) in <(String, String)>[
    ('vi', '1 thói quen · 9999 sao · 999 ghi chép'),
    ('en', '1 habit · 9999 stars · 999 notes'),
    ('ja', '1習慣 · 9999星 · 999メモ'),
  ]) {
    testWidgets('storage row shows the full summary at 320pt 2x ($code)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _render(tester, makeBloc(), locale: code);
      final summary = find.byWidgetPredicate(
        (w) => w is Text && w.data?.replaceAll('\u00A0', ' ') == expected,
        description: expected,
      );
      await tester.scrollUntilVisible(summary, 200);

      expect(summary, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('language sheet', () {
    late _MockSync sync;

    setUp(() {
      sync = _MockSync();
      when(sync.rebuildAllFromLocalData).thenAnswer((_) async {});
      serviceLocator.registerSingleton<SyncNotificationsUseCase>(sync);
      addTearDown(serviceLocator.unregister<SyncNotificationsUseCase>);
    });

    Future<void> openSheet(WidgetTester tester) async {
      await _render(tester, makeBloc());
      await tester.tap(find.byKey(const Key('settings-language-row')));
      await tester.pumpAndSettle();
    }

    Locale appLocale(WidgetTester tester) =>
        EasyLocalization.of(tester.element(find.byType(SettingsPage)))!.locale;

    testWidgets('opens on the current language with the outline CTA', (
      tester,
    ) async {
      await openSheet(tester);

      expect(find.byKey(const Key('settings-language-picker')), findsOneWidget);
      for (final code in <String>['vi', 'en', 'ja']) {
        expect(find.byKey(Key('language-tile-$code')), findsOneWidget);
      }
      expect(find.text('Đang dùng Tiếng Việt'), findsOneWidget);
      expect(
        find.text('Áp dụng ngay cho ứng dụng và lời nhắc.'),
        findsOneWidget,
      );
      // The active habit drives the preview.
      expect(find.text('Uống nước'), findsWidgets);
      expect(find.text('● VI'), findsOneWidget);
    });

    testWidgets('tapping a tile previews it without changing the locale', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('language-tile-en')));
      await tester.pumpAndSettle();

      expect(find.text('Use English'), findsOneWidget);
      expect(
        find.text('Applies to the app and reminders right away.'),
        findsOneWidget,
      );
      expect(find.text('PREVIEW'), findsOneWidget);
      expect(find.text('Light today'), findsOneWidget);
      expect(appLocale(tester), const Locale('vi'));
      verifyNever(sync.rebuildAllFromLocalData);
    });

    testWidgets('the CTA applies the language, rebuilds and closes', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('language-tile-en')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language-apply')));
      await tester.pumpAndSettle();

      expect(appLocale(tester), const Locale('en'));
      verify(sync.rebuildAllFromLocalData).called(1);
      expect(find.byKey(const Key('settings-language-picker')), findsNothing);
    });

    testWidgets('dismissing applies nothing', (tester) async {
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('language-tile-ja')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings-language-picker')), findsNothing);
      expect(appLocale(tester), const Locale('vi'));
      verifyNever(sync.rebuildAllFromLocalData);
    });

    testWidgets('fits 320x568 at 2x text by scrolling', (tester) async {
      await openSheet(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('language-apply')));
      expect(tester.takeException(), isNull);
    });
  });

  group('delete all', () {
    Future<void> openDelete(WidgetTester tester) async {
      final row = find.byKey(const Key('settings-delete-all-row'));
      await tester.scrollUntilVisible(row, 200);
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    testWidgets('runs in place behind two confirmations', (tester) async {
      var replaced = 0;
      await _render(tester, makeBloc(), onDataReplaced: () => replaced++);

      await openDelete(tester);
      expect(find.text('Xóa toàn bộ dữ liệu?'), findsOneWidget);
      expect(find.byType(BackupPage), findsNothing);
      await tester.tap(find.byKey(const Key('app-confirm-confirm')));
      await tester.pumpAndSettle();
      verifyNever(deleteAll.call);
      await tester.tap(find.byKey(const Key('app-confirm-confirm')));
      await tester.pumpAndSettle();

      verify(deleteAll.call).called(1);
      expect(replaced, 1);
      expect(find.byType(BackupPage), findsNothing);
      expect(find.text('Đã xóa toàn bộ dữ liệu.'), findsOneWidget);
    });

    testWidgets('cancel at either step deletes nothing', (tester) async {
      await _render(tester, makeBloc());

      await openDelete(tester);
      await tester.tap(find.byKey(const Key('app-confirm-cancel')));
      await tester.pumpAndSettle();
      await openDelete(tester);
      await tester.tap(find.byKey(const Key('app-confirm-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('app-confirm-cancel')));
      await tester.pumpAndSettle();

      verifyNever(deleteAll.call);
    });
  });
}

Future<void> _render(
  WidgetTester tester,
  SettingsBloc bloc, {
  VoidCallback? onDataReplaced,
  String locale = 'vi',
}) async {
  addTearDown(bloc.close);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[
        Locale('vi'),
        Locale('en'),
        Locale('ja'),
      ],
      fallbackLocale: const Locale('vi'),
      startLocale: Locale(locale),
      path: 'assets/translations',
      useOnlyLangCode: true,
      child: Builder(
        builder: (context) => MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: SettingsPage(bloc: bloc, onDataReplaced: onDataReplaced),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
