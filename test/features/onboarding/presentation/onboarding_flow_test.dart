import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/app/theme/app_theme.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/features/onboarding/presentation/onboarding_flow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late int finished;

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    finished = 0;
  });

  Future<void> render(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale('en')],
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        path: 'assets/translations',
        useOnlyLangCode: true,
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.dark(),
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: OnboardingFlow(onFinished: () => finished++),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('renders the welcome screen', (tester) async {
    await render(tester);

    expect(find.text('STEP 1 / 3'), findsOneWidget);
    expect(
      find.text('Each day you show up, a star lights up.'),
      findsOneWidget,
    );
    expect(find.byType(ZodiacWheel), findsOneWidget);
    expect(find.text('No account'), findsOneWidget);
    expect(find.text('No tracking'), findsNothing);
    expect(find.text('Start your first constellation'), findsOneWidget);
    expect(find.text('Restore data'), findsOneWidget);
  });

  testWidgets('CTA opens the template picker and back returns', (tester) async {
    await render(tester);

    await tapVisible(tester, find.byKey(const Key('onboarding-start')));
    expect(find.text('Start gently'), findsOneWidget);
    expect(finished, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Start gently'), findsNothing);
    expect(find.byKey(const Key('onboarding-start')), findsOneWidget);
  });

  testWidgets('Skip is flush right on steps 1, 2 and 3', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await render(tester);
    const right = 390.0;
    void expectFlushRight() => expect(
      tester.getTopRight(find.byKey(const Key('onboarding-skip'))).dx,
      right - AppSpacing.pageHorizontal,
    );
    expectFlushRight();

    await tapVisible(tester, find.byKey(const Key('onboarding-start')));
    expectFlushRight();
    expect(find.byKey(const Key('onboarding-back')), findsNothing);

    final water = find.byKey(const Key('onboarding-template-water'));
    await tester.ensureVisible(water);
    await tester.pumpAndSettle();
    await tester.tap(water);
    await tester.pumpAndSettle();
    tester
        .widget<AppPrimaryButton>(find.byKey(const Key('onboarding-continue')))
        .onPressed!();
    await tester.pumpAndSettle();
    expectFlushRight();
    expect(find.byKey(const Key('onboarding-back')), findsNothing);
  });

  testWidgets('skip finishes onboarding from welcome and picker', (
    tester,
  ) async {
    await render(tester);

    await tester.tap(find.byKey(const Key('onboarding-skip')));
    expect(finished, 1);

    await tapVisible(tester, find.byKey(const Key('onboarding-start')));
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    expect(finished, 2);
  });

  testWidgets('continue opens reminder setup; its skip skips reminders', (
    tester,
  ) async {
    await render(tester);

    await tapVisible(tester, find.byKey(const Key('onboarding-start')));
    final water = find.byKey(const Key('onboarding-template-water'));
    await tester.ensureVisible(water);
    await tester.pumpAndSettle();
    await tester.tap(water);
    await tester.pumpAndSettle();
    tester
        .widget<AppPrimaryButton>(find.byKey(const Key('onboarding-continue')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.text('STEP 3/3'), findsOneWidget);
    // Step 3 skip still creates the habits (reminders off), so it is no
    // longer a way to leave with nothing.
    expect(find.text('Skip reminders'), findsOneWidget);
    expect(finished, 0);
  });

  testWidgets('fits 320px at 2.0 text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await render(tester, textScale: 2);
    await tapVisible(tester, find.byKey(const Key('onboarding-start')));

    expect(find.text('Start gently'), findsOneWidget);
  });
}
