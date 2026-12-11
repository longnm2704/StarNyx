import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/services/core_services.dart';
import 'package:starnyx/core/utils/backup_file_codec.dart';
import 'package:starnyx/domain/entities/domain_entities.dart';
import 'package:starnyx/domain/usecases/domain_usecases.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_event.dart';
import 'package:starnyx/features/settings/presentation/pages/backup_page.dart';
import 'package:starnyx/features/settings/presentation/widgets/backup_sheets.dart';

class _MockExport extends Mock implements ExportDataUseCase {}

class _MockImport extends Mock implements ImportDataUseCase {}

class _MockSync extends Mock implements SyncNotificationsUseCase {}

class _MockLoadAll extends Mock implements LoadStarnyxsUseCase {}

class _MockLoadActive extends Mock implements LoadActiveStarNyxUseCase {}

class _MockStats extends Mock implements LoadStarNyxProgressStatsUseCase {}

class _MockSetReminders extends Mock implements SetAllRemindersEnabledUseCase {}

class _MockDeleteAll extends Mock implements DeleteAllDataUseCase {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockExport export;
  late _MockDeleteAll deleteAll;
  late SettingsBloc Function() makeBloc;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();

    export = _MockExport();
    deleteAll = _MockDeleteAll();
    // Failing keeps the page in place (no share sheet, no pop).
    when(export.call).thenThrow(StateError('test'));
    when(deleteAll.call).thenThrow(StateError('test'));

    makeBloc = () => SettingsBloc(
      exportDataUseCase: export,
      importDataUseCase: _MockImport(),
      syncNotificationsUseCase: _MockSync(),
      loadStarnyxsUseCase: _MockLoadAll(),
      loadActiveStarNyxUseCase: _MockLoadActive(),
      loadStarNyxProgressStatsUseCase: _MockStats(),
      setAllRemindersEnabledUseCase: _MockSetReminders(),
      deleteAllDataUseCase: deleteAll,
      loadStorageStats: () async => const StorageStats(
        bytes: 1468006,
        habitCount: 3,
        completionCount: 128,
        journalCount: 42,
      ),
    );
  });

  testWidgets('shows title, intro and the three stats', (tester) async {
    await _render(tester, makeBloc());

    expect(find.text('Backup & Import'), findsOneWidget);
    expect(find.textContaining('back up automatically'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('128'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.textContaining('{'), findsNothing);
  });

  group('export sheet', () {
    Future<void> openSheet(WidgetTester tester) async {
      await _render(tester, makeBloc());
      await tester.tap(find.byKey(const Key('backup-export-button')));
      await tester.pumpAndSettle();
    }

    testWidgets('encrypts by default and needs a matching passphrase', (
      tester,
    ) async {
      await openSheet(tester);

      expect(find.text('Export encrypted'), findsOneWidget);
      expect(_confirmEnabled(tester, 'backup-export-confirm'), isFalse);

      await tester.enterText(
        find.byKey(const Key('backup-passphrase-field')),
        'secret1',
      );
      await tester.enterText(
        find.byKey(const Key('backup-passphrase-confirm-field')),
        'secret2',
      );
      await tester.pump();
      expect(find.text("Passphrases don't match."), findsOneWidget);
      expect(_confirmEnabled(tester, 'backup-export-confirm'), isFalse);

      await tester.enterText(
        find.byKey(const Key('backup-passphrase-confirm-field')),
        'secret1',
      );
      await tester.pump();
      expect(find.text("Passphrases don't match."), findsNothing);
      expect(_confirmEnabled(tester, 'backup-export-confirm'), isTrue);

      await tester.tap(find.byKey(const Key('backup-export-confirm')));
      await tester.pumpAndSettle();
      verify(export.call).called(1);
    });

    testWidgets('switching encryption off exports without a passphrase', (
      tester,
    ) async {
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('backup-encrypt-switch')));
      await tester.pumpAndSettle();
      expect(find.text('Export unencrypted'), findsOneWidget);
      expect(find.byKey(const Key('backup-passphrase-field')), findsNothing);

      await tester.tap(find.byKey(const Key('backup-export-confirm')));
      await tester.pumpAndSettle();
      verify(export.call).called(1);
    });

    testWidgets('fits 320x568 at 2x text with the keyboard up', (tester) async {
      await openSheet(tester);
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('backup-export-confirm')),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('cancel exports nothing', (tester) async {
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('backup-sheet-cancel')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup-export-sheet')), findsNothing);
      verifyNever(export.call);
    });
  });

  group('import sheet', () {
    Future<_Result> open(
      WidgetTester tester, {
      required bool encrypted,
      required Future<Map<String, dynamic>> Function(String?) decode,
    }) async {
      Object? result = 'pending';
      await _render(tester, makeBloc());
      final context = tester.element(find.byType(BackupPage));
      unawaited(
        showBackupImportSheet(
          context,
          fileName: 'starnyx_backup.starnyxbak',
          encrypted: encrypted,
          decode: decode,
        ).then((value) => result = value),
      );
      await tester.pumpAndSettle();
      return _Result(() => result);
    }

    testWidgets('a wrong passphrase shows the error and keeps the sheet', (
      tester,
    ) async {
      final probe = await open(
        tester,
        encrypted: true,
        decode: (passphrase) async {
          if (passphrase != 'right') {
            throw const BackupFileCodecException(
              BackupFileCodecErrorCode.invalidPassphrase,
              'bad',
            );
          }
          return <String, dynamic>{'ok': true};
        },
      );

      expect(find.text('starnyx_backup.starnyxbak'), findsOneWidget);
      expect(find.text('Encrypted'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('backup-import-passphrase-field')),
        'wrong',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('backup-import-confirm')));
      await tester.pumpAndSettle();

      expect(
        find.text('settings.backup_import_passphrase_error'.tr()),
        findsOneWidget,
      );
      expect(find.byKey(const Key('backup-import-sheet')), findsOneWidget);
      expect(probe.value, 'pending');

      await tester.enterText(
        find.byKey(const Key('backup-import-passphrase-field')),
        'right',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('backup-import-confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('backup-import-sheet')), findsNothing);
      expect(probe.value, <String, dynamic>{'ok': true});
    });

    testWidgets('an unencrypted file skips the passphrase field', (
      tester,
    ) async {
      final probe = await open(
        tester,
        encrypted: false,
        decode: (passphrase) async {
          expect(passphrase, isNull);
          return <String, dynamic>{'plain': true};
        },
      );

      expect(
        find.byKey(const Key('backup-import-passphrase-field')),
        findsNothing,
      );
      expect(find.text('Import'), findsOneWidget);
      await tester.tap(find.byKey(const Key('backup-import-confirm')));
      await tester.pumpAndSettle();

      expect(probe.value, <String, dynamic>{'plain': true});
    });
  });

  testWidgets(
    'import with reminders asks for permission and explains a denial',
    (tester) async {
      final notifications = _DenyingNotificationService();
      serviceLocator.registerSingleton<NotificationService>(notifications);
      addTearDown(serviceLocator.unregister<NotificationService>);

      final import = _MockImport();
      final sync = _MockSync();
      final loadAll = _MockLoadAll();
      when(() => import.call(any())).thenAnswer((_) async {});
      when(sync.rebuildAllFromLocalData).thenAnswer((_) async {});
      when(loadAll.call).thenAnswer(
        (_) async => <StarNyx>[
          StarNyx(
            id: 'h1',
            title: 'Hydrate',
            description: null,
            color: '#10B981',
            startDate: DateTime(2026),
            reminderEnabled: true,
            reminderTime: '09:30',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ],
      );
      final bloc = SettingsBloc(
        exportDataUseCase: export,
        importDataUseCase: import,
        syncNotificationsUseCase: sync,
        loadStarnyxsUseCase: loadAll,
        loadActiveStarNyxUseCase: _MockLoadActive(),
        loadStarNyxProgressStatsUseCase: _MockStats(),
        setAllRemindersEnabledUseCase: _MockSetReminders(),
        deleteAllDataUseCase: deleteAll,
        loadStorageStats: () async => const StorageStats(
          bytes: 0,
          habitCount: 0,
          completionCount: 0,
          journalCount: 0,
        ),
      );
      await _render(tester, bloc, pushed: true);
      expect(find.byType(BackupPage), findsOneWidget);

      bloc.add(const SettingsImportRequested(<String, dynamic>{}));
      await tester.pumpAndSettle();

      expect(notifications.requests, 1);
      expect(find.byType(BackupPage), findsNothing);
      expect(
        find.text('settings.reminders_permission_denied'.tr()),
        findsOneWidget,
      );
    },
  );
}

Future<void> _render(
  WidgetTester tester,
  SettingsBloc bloc, {
  bool pushed = false,
}) async {
  addTearDown(bloc.close);
  final page = Scaffold(
    body: BlocProvider<SettingsBloc>.value(
      value: bloc,
      child: BackupPage(onBack: () {}),
    ),
  );
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('en')],
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      path: 'assets/translations',
      useOnlyLangCode: true,
      child: Builder(
        builder: (context) => MaterialApp(
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: pushed
              ? Builder(
                  builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute<void>(builder: (_) => page)),
                      child: const Text('open'),
                    ),
                  ),
                )
              : page,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (pushed) {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
}

class _DenyingNotificationService implements NotificationService {
  int requests = 0;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return false;
  }

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> createReminder(StarNyx starnyx) async {}

  @override
  Future<void> updateReminder(StarNyx starnyx) async {}

  @override
  Future<void> cancelReminder(String starnyxId) async {}

  @override
  Future<void> cancelAllReminders() async {}

  @override
  void setTranslator(
    String Function(String key, {Map<String, dynamic>? namedArgs}) tr,
  ) {}
}

class _Result {
  _Result(this._read);
  final Object? Function() _read;
  Object? get value => _read();
}

bool _confirmEnabled(WidgetTester tester, String key) {
  final button = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(InkWell),
  );
  return tester.widget<InkWell>(button).onTap != null;
}
