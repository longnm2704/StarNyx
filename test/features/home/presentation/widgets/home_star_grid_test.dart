import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/glyph_path.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/features/home/presentation/widgets/home_star_grid.dart';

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
          home: Scaffold(body: SizedBox(width: 390, child: child)),
        );
      },
    ),
  );
}

Widget _grid({
  required String symbolKey,
  int viewedYear = 2026,
  DateTime? selectedDate,
  DateTime? todayDate,
  DateTime? startDate,
  List<DateTime> completedDatesForViewedYear = const <DateTime>[],
  int? completionSuccessAnimationToken,
}) {
  final now = DateTime(2026, 4, 10);
  return HomeStarGrid(
    viewedYear: viewedYear,
    selectedDate: selectedDate ?? now,
    todayDate: todayDate ?? now,
    startDate: startDate ?? now,
    completedDatesForViewedYear: completedDatesForViewedYear,
    accentColor: const Color(0xFFDE7B30),
    onDateSelected: (_) {},
    completionSuccessAnimationToken: completionSuccessAnimationToken,
    symbolKey: symbolKey,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  setUp(rootBundle.clear);

  test('glyph paths are built and cached for every catalog symbol', () {
    for (final icon in HabitSymbols.icons.values) {
      final path = glyphPath(icon);
      expect(path.getBounds().isEmpty, isFalse);
      expect(identical(glyphPath(icon), path), isTrue);
    }
  });

  testWidgets('cells keep their day-state keys and announce the year', (
    tester,
  ) async {
    DateTime? tapped;
    await tester.pumpWidget(
      _buildLocalizedApp(
        HomeStarGrid(
          viewedYear: 2026,
          selectedDate: DateTime(2026, 4, 19),
          todayDate: DateTime(2026, 4, 19),
          startDate: DateTime(2026, 4, 9),
          completedDatesForViewedYear: <DateTime>[
            DateTime(2026, 4, 12),
            DateTime(2026, 4, 18),
          ],
          accentColor: const Color(0xFFF4C46A),
          onDateSelected: (date) => tapped = date,
          symbolKey: 'scorpio',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('home-star-grid-day-count-365')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('home-selected-star-cell')), findsOneWidget);
    expect(
      find.byKey(const Key('home-before-start-star-cell-97')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('home-completed-star-cell-101')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('home-missed-star-cell-100')), findsOneWidget);
    expect(find.byKey(const Key('home-today-star-cell-108')), findsOneWidget);
    expect(find.byKey(const Key('home-future-star-cell-109')), findsOneWidget);
    expect(find.bySemanticsLabel('2 of 365 days lit in 2026'), findsOneWidget);

    // 21 columns: day 20 ends the first row, day 21 starts the second.
    final first = tester.getTopLeft(find.byKey(const Key('home-star-cell-0')));
    final last = tester.getTopLeft(find.byKey(const Key('home-star-cell-20')));
    final wrap = tester.getTopLeft(find.byKey(const Key('home-star-cell-21')));
    expect(last.dy, first.dy);
    expect(last.dx, greaterThan(first.dx));
    expect(wrap.dx, first.dx);
    expect(wrap.dy, greaterThan(first.dy));

    await tester.tap(find.byKey(const Key('home-missed-star-cell-100')));
    expect(tapped, DateTime.utc(2026, 4, 11));
  });

  testWidgets('leap years render 366 cells', (tester) async {
    await tester.pumpWidget(
      _buildLocalizedApp(
        _grid(
          symbolKey: 'aries',
          viewedYear: 2024,
          selectedDate: DateTime(2024, 12, 31),
          todayDate: DateTime(2025, 1, 5),
          startDate: DateTime(2024, 1, 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('home-star-grid-day-count-366')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('home-missed-star-cell-365')), findsOneWidget);
    expect(find.byKey(const Key('home-selected-star-cell')), findsOneWidget);
  });
}
