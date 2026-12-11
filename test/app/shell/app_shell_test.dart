import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/app/theme/app_theme.dart';
import 'package:starnyx/app/router/app_router.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/services/active_starnyx_color_cache.dart';
import 'package:starnyx/app/shell/app_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(rootBundle.clear);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('the tapped tab becomes active; the others expose labels', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom-nav-journal')));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.byKey(const Key('bottom-nav-journal'))),
      isSemantics(isSelected: true, label: 'Journal'),
    );
    for (final (key, label) in const <(String, String)>[
      ('bottom-nav-sky', 'Sky'),
      ('bottom-nav-overview', 'Overview'),
      ('bottom-nav-settings', 'Settings'),
    ]) {
      expect(
        tester.getSemantics(find.byKey(Key(key))),
        isSemantics(isSelected: false, label: label, isButton: true),
      );
    }
  });

  testWidgets(
    'tabs switch screens, keep state, back returns to Sky, and inactive tabs are tappable',
    (tester) async {
      await tester.pumpWidget(_buildApp());
      await tester.pumpAndSettle();

      // Initial state: Sky tab active
      expect(find.text('sky-screen'), findsOneWidget);
      expect(find.text('overview-screen'), findsNothing);
      expect(find.text('journal-screen'), findsNothing);
      expect(find.text('settings-screen'), findsNothing);

      // Inactive tabs exist and are tappable (keys present)
      expect(find.byKey(const Key('bottom-nav-overview')), findsOneWidget);
      expect(find.byKey(const Key('bottom-nav-journal')), findsOneWidget);
      expect(find.byKey(const Key('bottom-nav-settings')), findsOneWidget);

      // Tap Overview
      await tester.tap(find.byKey(const Key('bottom-nav-overview')));
      await tester.pumpAndSettle();
      expect(find.text('overview-screen'), findsOneWidget);
      expect(find.text('sky-screen'), findsNothing);

      // Sky tab is now inactive and tappable
      expect(find.byKey(const Key('bottom-nav-sky')), findsOneWidget);

      // Tap Journal
      await tester.tap(find.byKey(const Key('bottom-nav-journal')));
      await tester.pumpAndSettle();
      expect(find.text('journal-screen'), findsOneWidget);
      expect(find.text('overview-screen'), findsNothing);

      // Tap Overview again (state should be kept)
      await tester.tap(find.byKey(const Key('bottom-nav-overview')));
      await tester.pumpAndSettle();
      expect(find.text('overview-screen'), findsOneWidget);

      // Tap Settings
      await tester.tap(find.byKey(const Key('bottom-nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text('settings-screen'), findsOneWidget);

      // System back returns to Sky
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('sky-screen'), findsOneWidget);
      expect(find.text('settings-screen'), findsNothing);

      // Tap Journal
      await tester.tap(find.byKey(const Key('bottom-nav-journal')));
      await tester.pumpAndSettle();
      expect(find.text('journal-screen'), findsOneWidget);

      // Tap Sky
      await tester.tap(find.byKey(const Key('bottom-nav-sky')));
      await tester.pumpAndSettle();
      expect(find.text('sky-screen'), findsOneWidget);
    },
  );

  testWidgets('the pill slides to the tapped slot and retargets on fast taps', (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    final pill = find.byKey(const Key('bottom-nav-pill'));
    expect(
      tester.getRect(pill),
      tester.getRect(find.byKey(const Key('bottom-nav-sky'))),
    );

    await tester.tap(find.byKey(const Key('bottom-nav-overview')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final mid = tester.getRect(pill);
    expect(
      mid.left,
      greaterThan(tester.getRect(find.byKey(const Key('bottom-nav-sky'))).left),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.getRect(pill),
      tester.getRect(find.byKey(const Key('bottom-nav-overview'))),
    );

    // Fast taps across tabs: ends on the last, with one tab visible.
    await tester.tap(find.byKey(const Key('bottom-nav-journal')));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.byKey(const Key('bottom-nav-settings')));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(pill),
      tester.getRect(find.byKey(const Key('bottom-nav-settings'))),
    );
    expect(find.text('settings-screen'), findsOneWidget);
    expect(find.text('journal-screen'), findsNothing);
  });

  testWidgets('the nav takes the theme accent (the active habit color)', (
    tester,
  ) async {
    Color? labelColor() =>
        tester.widget<Text>(find.text('Sky').last).style?.color;

    await tester.pumpWidget(_buildApp(theme: AppTheme.dark()));
    await tester.pumpAndSettle();
    expect(labelColor(), AppColors.primary);

    const lavender = Color(0xFFB49CFF);
    await tester.pumpWidget(_buildApp(theme: AppTheme.dark(accent: lavender)));
    await tester.pumpAndSettle();
    expect(labelColor(), lavender);
  });

  test('the color cache notifies on save and clear', () async {
    final cache = ActiveStarnyxColorCache(
      await SharedPreferences.getInstance(),
    );
    await cache.saveColor(const Color(0xFF6FD3E8));
    expect(cache.color.value, const Color(0xFF6FD3E8));
    await cache.clear();
    expect(cache.color.value, isNull);
  });

  testWidgets('disableAnimations switches in one frame', (tester) async {
    await tester.pumpWidget(_buildApp(disableAnimations: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottom-nav-journal')));
    await tester.pump();
    await tester.pump();
    expect(
      tester.getRect(find.byKey(const Key('bottom-nav-pill'))),
      tester.getRect(find.byKey(const Key('bottom-nav-journal'))),
    );
    expect(find.text('journal-screen'), findsOneWidget);
    expect(find.text('sky-screen'), findsNothing);
  });

  testWidgets('tab state survives switching away and back', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottom-nav-overview')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('overview-increment')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('bottom-nav-journal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottom-nav-overview')));
    await tester.pumpAndSettle();
    expect(find.text('overview-count-1'), findsOneWidget);
  });

  test('deep-link routes resolve to the matching initial tab', () {
    expect(appShellTabForRoute('/habits'), AppShellTab.sky);
    expect(appShellTabForRoute('/overview'), AppShellTab.overview);
    expect(appShellTabForRoute('/journal'), AppShellTab.journal);
    expect(appShellTabForRoute('/settings'), AppShellTab.settings);
    expect(appShellTabForRoute('/unknown'), AppShellTab.sky);
    expect(appShellTabForRoute(null), AppShellTab.sky);
  });
}

Widget _buildApp({bool disableAnimations = false, ThemeData? theme}) {
  return EasyLocalization(
    supportedLocales: const <Locale>[Locale('en')],
    fallbackLocale: const Locale('en'),
    path: 'assets/translations',
    useOnlyLangCode: true,
    child: Builder(
      builder: (context) {
        return MaterialApp(
          theme: theme,
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: child!,
          ),
          home: AppShell(
            tabs: <Widget>[
              const _LabelTab(label: 'sky-screen'),
              const _CounterTab(),
              const _LabelTab(label: 'journal-screen'),
              const _LabelTab(label: 'settings-screen'),
            ],
          ),
        );
      },
    ),
  );
}

class _LabelTab extends StatelessWidget {
  const _LabelTab({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(label));
  }
}

class _CounterTab extends StatefulWidget {
  const _CounterTab();

  @override
  State<_CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<_CounterTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text('overview-count-$_count'),
          TextButton(
            key: const Key('overview-increment'),
            onPressed: () => setState(() => _count++),
            child: const Text('overview-screen'),
          ),
        ],
      ),
    );
  }
}
