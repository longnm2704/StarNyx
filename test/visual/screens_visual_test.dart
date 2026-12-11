@Tags(<String>['visual'])
library;

// Visual QA harness (STX-N020). Renders every screen with the real app theme,
// real fonts, real blocs and an in-memory database, and writes PNGs to
// `build/visual/<config>/<name>.png` (override with VISUAL_OUT).
//
//   VISUAL=1 fvm flutter test test/visual
//
// Skipped unless VISUAL is set, so the normal suite stays fast.
//
// Configs: base 390x844 and small 320x568 (the app ignores system text scale).
// A Flutter exception raised while a screen renders (e.g. RenderFlex
// overflow) is appended to `<out>/exceptions.txt` instead of failing.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/app/app_root.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/app/router/app_router.dart';
import 'package:starnyx/app/shell/app_shell.dart';
import 'package:starnyx/app/theme/app_theme.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/services/core_services.dart';
import 'package:starnyx/core/utils/date_utils.dart' as core_date;
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/data/db/app_database.dart' show AppDatabase;
import 'package:starnyx/domain/entities/domain_entities.dart';
import 'package:starnyx/domain/repositories/domain_repositories.dart';
import 'package:starnyx/features/onboarding/presentation/onboarding_flow.dart';
import 'package:starnyx/features/settings/presentation/widgets/backup_sheets.dart';
import 'package:starnyx/features/starnyx_form/presentation/pages/starnyx_form_page.dart';

typedef _Cfg = ({String name, Size size, double scale});

const List<_Cfg> _configs = <_Cfg>[
  (name: 'base', size: Size(390, 844), scale: 1),
  (name: 'small', size: Size(320, 568), scale: 1),
];

final String _outRoot =
    Platform.environment['VISUAL_OUT'] ??
    '${Directory.current.path}/build/visual';
final GlobalKey _shotKey = GlobalKey();
final GlobalKey<NavigatorState> _nav = GlobalKey<NavigatorState>();

class _NoopNotifications implements NotificationService {
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<bool> hasPermission() async => true;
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'StarNyx',
      packageName: 'app.starnyx',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    await _loadFonts();
    Directory(_outRoot).createSync(recursive: true);
    File('$_outRoot/exceptions.txt').writeAsStringSync('');
  });

  for (final cfg in _configs) {
    group(
      cfg.name,
      skip: !Platform.environment.containsKey('VISUAL') ? 'set VISUAL=1' : null,
      () {
        testWidgets('seeded app', (tester) async {
          final h = await _Harness.start(tester, cfg, seed: true);
          await h.seededTour();
        }, timeout: const Timeout(Duration(minutes: 5)));

        testWidgets('empty app', (tester) async {
          final h = await _Harness.start(tester, cfg, seed: false);
          await h.emptyTour();
        }, timeout: const Timeout(Duration(minutes: 5)));

        testWidgets('onboarding', (tester) async {
          final h = await _Harness.start(
            tester,
            cfg,
            seed: false,
            onboarding: true,
          );
          await h.onboardingTour();
        }, timeout: const Timeout(Duration(minutes: 5)));
      },
    );
  }
}

class _Harness {
  _Harness(this.t, this.cfg);

  final WidgetTester t;
  final _Cfg cfg;

  static Future<_Harness> start(
    WidgetTester tester,
    _Cfg cfg, {
    required bool seed,
    bool onboarding = false,
  }) async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{
      if (!onboarding) 'onboarding_completed': true,
    });
    tester.view.physicalSize = cfg.size * 2;
    tester.view.devicePixelRatio = 2;
    // Status bar / home indicator insets in physical px: iPhone 14-like for
    // 390x844, iPhone SE-like (no home indicator) for the small config.
    final inset = cfg.size.height > 700
        ? const FakeViewPadding(top: 94, bottom: 68)
        : const FakeViewPadding(top: 40);
    tester.view.padding = inset;
    tester.view.viewPadding = inset;
    tester.platformDispatcher.textScaleFactorTestValue = cfg.scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await serviceLocator.reset();
    await configureDependencies();
    // Lazy singletons resolve on first use, so swapping these two is enough.
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    serviceLocator
      ..unregister<AppDatabase>()
      ..registerSingleton<AppDatabase>(db)
      ..unregister<NotificationService>()
      ..registerSingleton<NotificationService>(_NoopNotifications());
    addTearDown(() async {
      await tester.runAsync(db.close);
      await serviceLocator.reset();
    });
    final h = _Harness(tester, cfg);
    if (seed) await tester.runAsync(h._seed);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[
          Locale('en'),
          Locale('vi'),
          Locale('ja'),
        ],
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('vi'),
        path: 'assets/translations',
        useOnlyLangCode: true,
        child: Builder(
          builder: (context) => RepaintBoundary(
            key: _shotKey,
            // Same as StarNyxApp: the theme follows the active habit color.
            child: ValueListenableBuilder<Color?>(
              valueListenable: serviceLocator<ActiveStarnyxColorCache>().color,
              builder: (context, accent, _) => MaterialApp(
                navigatorKey: _nav,
                onGenerateRoute: serviceLocator<AppRouter>().onGenerateRoute,
                theme: AppTheme.dark(accent: accent ?? AppColors.primary),
                debugShowCheckedModeBanner: false,
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                home: onboarding
                    ? OnboardingFlow(onFinished: () {})
                    : const AppRoot(),
              ),
            ),
          ),
        ),
      ),
    );
    await h.settle(ms: 1500);
    return h;
  }

  DateTime get _today => core_date.DateUtils.nowDate();

  Future<void> _seed() async {
    final starnyxs = serviceLocator<StarNyxRepository>();
    final completions = serviceLocator<CompletionRepository>();
    final journal = serviceLocator<JournalEntryRepository>();
    final now = DateTime.now();
    final start = DateTime(now.year, 1, 1);
    const habits = <(String, String, String, String)>[
      ('h1', 'Thiền buổi sáng', 'aries', '#9B8CFF'),
      ('h2', 'Đọc sách 20 phút', 'taurus', '#5FD4C4'),
      ('h3', 'Tập thể dục', 'leo', '#FF9D6C'),
      ('h4', 'Viết nhật ký', 'heart', '#F2B84B'),
    ];
    for (var i = 0; i < habits.length; i++) {
      final (id, title, icon, color) = habits[i];
      await starnyxs.saveStarnyx(
        StarNyx(
          id: id,
          title: title,
          description: i == 0 ? 'Mười phút yên tĩnh mỗi sáng' : null,
          color: color,
          startDate: start,
          reminderEnabled: i == 0,
          reminderTime: i == 0 ? '07:30' : null,
          createdAt: now.subtract(Duration(days: 300 - i)),
          updatedAt: now.subtract(Duration(days: 300 - i)),
          displayOrder: i,
          icon: icon,
        ),
      );
      // Past days: a deterministic pattern per habit. Today stays unlit.
      for (var d = 1; d < 330; d++) {
        final date = _today.subtract(Duration(days: d));
        if (date.isBefore(start)) break;
        final lit = (d * (i + 3) + i) % (i + 2 + 2) != 0;
        if (!lit) continue;
        await completions.saveCompletion(
          Completion(starnyxId: id, date: date, completed: true),
        );
      }
    }
    const texts = <String>[
      'Hôm nay mình dậy sớm và ngồi thiền mười phút. Đầu óc nhẹ hơn hẳn, '
          'cảm giác như có thêm một khoảng trời trong ngày.',
      'Đọc được ba chương. Nhân vật chính cuối cùng cũng quyết định rời đi.',
      'Ngày mệt nhưng vẫn giữ được thói quen. Chỉ cần thắp một ngôi sao nhỏ.',
    ];
    for (var i = 0; i < texts.length; i++) {
      await journal.saveJournalEntry(
        JournalEntry(
          id: 0,
          starnyxId: 'h1',
          date: _today.subtract(Duration(days: i * 2)),
          content: texts[i],
          createdAt: now.subtract(Duration(days: i * 2)),
          mood: i == 0 ? JournalMood.calm : JournalMood.focused,
          energy: i == 0 ? 4 : 3,
          sleepMinutes: i == 0 ? 450 : null,
          tags: i == 0
              ? const <String>['thiền', 'buổi sáng']
              : const <String>[],
        ),
      );
    }
  }

  // Real async (drift) and frames interleaved; fixed pumps because the splash
  // and Home glow animate forever.
  Future<void> settle({int ms = 600}) async {
    for (var elapsed = 0; elapsed < ms; elapsed += 100) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(String name) async {
    await settle(ms: 400);
    final error = t.takeException();
    if (error != null) {
      File('$_outRoot/exceptions.txt').writeAsStringSync(
        '[${cfg.name}] $name: ${error.toString().split('\n').take(6).join('\n')}\n\n',
        mode: FileMode.append,
      );
    }
    final dir = Directory('$_outRoot/${cfg.name}')..createSync(recursive: true);
    await t.runAsync(() async {
      final boundary =
          _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(
        '${dir.path}/$name.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Future<void> tap(Finder f, {int ms = 500}) async {
    expect(f, findsWidgets, reason: 'missing $f');
    await t.ensureVisible(f.first);
    // ensureVisible can park the target under the floating nav: nudge it up.
    final y = t.getCenter(f.first).dy;
    if (!f.first.toString().contains('bottom-nav') &&
        y > cfg.size.height - 120) {
      await t.drag(
        find.byType(Scrollable).hitTestable().first,
        const Offset(0, -220),
      );
      await settle(ms: 300);
    }
    await t.tap(f.first, warnIfMissed: false);
    await settle(ms: ms);
  }

  Future<void> tapKey(String key, {int ms = 500}) =>
      tap(find.byKey(Key(key)), ms: ms);

  Future<void> back() async {
    if (_nav.currentState!.canPop()) _nav.currentState!.pop();
    await settle(ms: 500);
  }

  Future<void> tab(AppShellTab tabId) =>
      tapKey('bottom-nav-${tabId.name}', ms: 700);

  Future<void> seededTour() async {
    await shot('01_home_not_lit');
    await tap(find.byKey(const Key('home-selected-date-button')), ms: 900);
    await shot('02_home_lit');
    final missed = find.byWidgetPredicate(
      (w) => w.key is Key && '${w.key}'.contains('home-missed-star-cell-'),
    );
    if (missed.evaluate().isNotEmpty) {
      await tap(missed.first, ms: 700);
      await shot('03_home_past_day');
    }
    await tapKey('home-search-button', ms: 800);
    await shot('04_habit_list');
    await tapKey('habit-list-edit-toggle');
    await shot('05_habit_list_reorder');
    await tapKey('habit-list-edit-toggle');
    await back();

    await tab(AppShellTab.overview);
    await shot('06_overview_week');
    final range = find.byKey(const Key('overview-range'));
    Future<void> pick(String key) =>
        tap(find.descendant(of: range, matching: find.text(key.tr())), ms: 800);
    await pick('overview.range_month');
    await shot('07_overview_month');
    await pick('overview.range_year');
    await shot('08_overview_year');

    await tab(AppShellTab.journal);
    await shot('09_journal_list');
    await tapKey('journal-compose', ms: 800);
    await shot('10_journal_editor');
    await tapKey('journal-mood-tired');
    await shot('10b_journal_editor_mood_suggestion');
    await back();
    final entry = find.textContaining('Đọc được ba chương');
    if (entry.evaluate().isNotEmpty) {
      await tap(entry, ms: 900);
      await shot('11_journal_detail');
      await back();
    }

    unawaited(StarnyxFormPage.open(_nav.currentContext!));
    await settle(ms: 900);
    await shot('12_habit_form_create');
    await back();
    final habit = await t.runAsync(
      () => serviceLocator<StarNyxRepository>().getStarnyxById('h4'),
    );
    unawaited(StarnyxFormPage.open(_nav.currentContext!, starnyx: habit));
    await settle(ms: 900);
    await shot('13_habit_form_edit_legacy');
    await back();

    await tab(AppShellTab.settings);
    await shot('14_settings');
    await tapKey('settings-language-row', ms: 800);
    await shot('15_language_sheet');
    await back();
    await tapKey('settings-about-row', ms: 800);
    await shot('16_about');
    await back();
    for (var i = 0; i < 3; i++) {
      await settle(ms: 500);
      await tapKey('settings-backup-row', ms: 900);
      if (find.byKey(const Key('backup-export-button')).evaluate().isNotEmpty) {
        break;
      }
    }
    await shot('17_backup');
    await tapKey('backup-export-button', ms: 800);
    await shot('18_backup_export_sheet');
    await back();
    unawaited(
      showBackupImportSheet(
        _nav.currentContext!,
        fileName: 'starnyx-backup-2026-12-11.json',
        encrypted: true,
        decode: (_) async => <String, dynamic>{},
      ),
    );
    await settle(ms: 800);
    await shot('19_backup_import_sheet');
    await back();
  }

  Future<void> emptyTour() async {
    await shot('20_home_empty');
    await tab(AppShellTab.overview);
    await shot('21_overview_empty');
    await tab(AppShellTab.journal);
    await shot('22_journal_empty');
  }

  Future<void> onboardingTour() async {
    await shot('23_onboarding_1_welcome');
    await tap(find.byType(AppPrimaryButton), ms: 800);
    await shot('24_onboarding_2_picker');
    // Two templates: tap by title (the card centre can sit under the bar).
    await tap(find.text('Uống 500ml nước ấm'));
    await tap(find.text('Ngủ sâu trước 23:00'));
    await tapKey('onboarding-continue', ms: 800);
    await shot('25_onboarding_3_reminder');
    await tapKey('onboarding-reminder-start', ms: 1200);
    await shot('26_onboarding_4_complete');
  }
}

// flutter_test renders every family as Ahem boxes unless the bytes are
// registered by hand.
Future<void> _loadFonts() async {
  Future<void> load(String family, List<File> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }

  Iterable<File> fonts(String prefix) => Directory('assets/fonts')
      .listSync()
      .whereType<File>()
      .where((f) => f.uri.pathSegments.last.startsWith(prefix));
  await load('Space Grotesk', fonts('SpaceGrotesk').toList());
  await load('Inter', fonts('Inter').toList());
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) await load('MaterialIcons', <File>[icons]);
}
