import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/widgets/app_icon.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/domain/entities/starnyx_progress_stats.dart';
import 'package:starnyx/features/home/presentation/widgets/home_shell_view.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(rootBundle.clear);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'home shell view renders the active habit shell with bound header and stats',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildLocalizedApp(
          HomeShellView(
            activeStarnyx: _starnyx(),
            selectedDate: DateTime(2026, 4, 19),
            todayDate: DateTime(2026, 4, 19),
            viewedYear: 2026,
            completedDatesForViewedYear: <DateTime>[
              DateTime(2026, 4, 10),
              DateTime(2026, 4, 12),
              DateTime(2026, 4, 18),
            ],
            progressStats: const StarNyxProgressStats(
              currentStreak: 0,
              longestStreak: 2,
              totalCompletedCount: 2,
              completedCountForYear: 3,
              validDayCountForYear: 19,
              completionRateForYear: 3 / 19,
            ),
            onJournalPressed: () {},
            onJumpToTodayPressed: () {},
            onDateSelected: (_) {},
            onPreviousYearPressed: () {},
            onNextYearPressed: () {},
            onProfilePressed: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Hydrate'), findsOneWidget);
      expect(find.text('Drink water'), findsNothing);
      expect(find.text('2026'), findsOneWidget);
      expect(
        find.text('Hydrate · 2 stars lit · 257 days left', findRichText: true),
        findsOneWidget,
      );
      // Today is selected: no "Today" chip.
      expect(find.byKey(const Key('home-jump-today-button')), findsNothing);
      expect(find.text('Light today'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('day streak'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('best'), findsOneWidget);
      expect(find.text('16%'), findsOneWidget);
      expect(find.text('rate'), findsOneWidget);
      expect(find.byKey(const Key('home-journal-button')), findsOneWidget);
      expect(find.byKey(const Key('home-profile-button')), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (Widget widget) =>
              widget is AppIcon && widget.icon == HabitSymbols.iconFor('star'),
        ),
        findsWidgets,
      );
      expect(
        find.byKey(const Key('home-star-grid-placeholder')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('home-star-grid-day-count-365')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home-selected-star-cell')), findsOneWidget);
      expect(
        find.byKey(const Key('home-before-start-star-cell-98')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home-completed-star-cell-99')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home-missed-star-cell-100')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('home-today-star-cell-108')), findsOneWidget);
      expect(
        find.byKey(const Key('home-future-star-cell-109')),
        findsOneWidget,
      );
      expect(_findIcon(HugeIconsStrokeRounded.strokeRoundedStar), findsWidgets);
    },
  );

  test('home grid day count returns 366 for leap years', () {
    expect(homeGridDayCountForYear(2024), 366);
    expect(homeGridDayCountForYear(2026), 365);
  });

  test('home shell accent color follows the active starnyx color', () {
    expect(homeShellAccentColor('#2360E9'), const Color(0xFF2360E9));
    expect(homeShellAccentColor('#DE7B30'), const Color(0xFFDE7B30));
  });

  test('home grid uses 21 columns, enough rows for leap years', () {
    expect(homeGridColumnCount, 21);
    expect(21 * 18, greaterThanOrEqualTo(homeGridDayCountForYear(2024)));
  });

  test('home grid date mapping follows the viewed year day indexes', () {
    expect(homeGridDateForIndex(2026, 0), DateTime.utc(2026, 1, 1));
    expect(homeGridDateForIndex(2026, 99), DateTime.utc(2026, 4, 10));
    expect(homeGridDateForIndex(2026, 364), DateTime.utc(2026, 12, 31));
    expect(homeGridDateForIndex(2024, 365), DateTime.utc(2024, 12, 31));
  });

  test(
    'days left uses today date and stays fixed within the same viewed year',
    () {
      expect(
        homeShellDaysLeftInViewedYear(
          viewedYear: 2026,
          todayDate: DateTime(2026, 4, 19),
        ),
        257,
      );
      expect(
        homeShellDaysLeftInViewedYear(
          viewedYear: 2026,
          todayDate: DateTime(2026, 4, 19),
        ),
        homeShellDaysLeftInViewedYear(
          viewedYear: 2026,
          todayDate: DateTime(2026, 4, 19, 23, 59),
        ),
      );
      expect(
        homeShellDaysLeftInViewedYear(
          viewedYear: 2025,
          todayDate: DateTime(2026, 4, 19),
        ),
        0,
      );
    },
  );

  test('onPrimary text passes 4.5:1 on every Nocturne preset', () {
    for (final hex in AppColors.starnyxPresetColorHexes) {
      expect(
        starnyxContrastRatio(AppColors.onPrimary, homeShellAccentColor(hex)),
        greaterThanOrEqualTo(4.5),
        reason: hex,
      );
    }
  });

  testWidgets('CTA shows the date for a past day and the blocked reason', (
    tester,
  ) async {
    Widget shell({required DateTime selected, VoidCallback? onToggle}) =>
        _buildLocalizedApp(
          HomeShellView(
            activeStarnyx: _starnyx(),
            selectedDate: selected,
            todayDate: DateTime(2026, 4, 19),
            viewedYear: 2026,
            completedDatesForViewedYear: <DateTime>[DateTime(2026, 4, 18)],
            progressStats: null,
            onJournalPressed: () {},
            onJumpToTodayPressed: () {},
            onDateSelected: (_) {},
            onPreviousYearPressed: () {},
            onNextYearPressed: null,
            onProfilePressed: () {},
            onToggleCompletionPressed: onToggle,
            checkInBlockedReasonKey: onToggle == null
                ? 'home.checkin_blocked_too_old'
                : null,
          ),
        );

    await tester.pumpWidget(
      shell(selected: DateTime(2026, 4, 18), onToggle: () {}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lit on 18/04'), findsOneWidget);
    expect(find.byKey(const Key('home-jump-today-button')), findsOneWidget);

    await tester.pumpWidget(
      shell(selected: DateTime(2026, 4, 17), onToggle: () {}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Light 17/04'), findsOneWidget);

    await tester.pumpWidget(shell(selected: DateTime(2026, 4, 1)));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('home-checkin-blocked-reason')),
      findsOneWidget,
    );
  });
}

Finder _findIcon(List<List<dynamic>> icon) {
  return find.byWidgetPredicate(
    (Widget widget) => widget is AppIcon && widget.icon == icon,
  );
}

StarNyx _starnyx() {
  return StarNyx(
    id: '1',
    title: 'Hydrate',
    description: 'Drink water',
    color: '#DE7B30',
    startDate: DateTime(2026, 4, 10),
    reminderEnabled: true,
    reminderTime: '09:15',
    createdAt: DateTime(2026, 4, 10, 8),
    updatedAt: DateTime(2026, 4, 10, 8),
  );
}

Widget _buildLocalizedApp(Widget child) {
  return EasyLocalization(
    supportedLocales: const <Locale>[Locale('en')],
    path: 'assets/translations',
    fallbackLocale: const Locale('en'),
    child: Builder(
      builder: (BuildContext context) {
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
