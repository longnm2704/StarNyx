import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/app_icon.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_symbol_picker.dart';

Finder _findIcon(List<List<dynamic>> icon) {
  return find.byWidgetPredicate(
    (Widget widget) => widget is AppIcon && widget.icon == icon,
  );
}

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
          home: Scaffold(body: SingleChildScrollView(child: child)),
        );
      },
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(rootBundle.clear);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('shows the 12 zodiac signs and picks one', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _buildLocalizedApp(
        StarnyxFormSymbolPicker(
          selectedSymbol: 'aries',
          color: Colors.amber,
          onSymbolSelected: (String key) => picked = key,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Symbol'), findsOneWidget);
    for (final key in HabitSymbols.zodiac) {
      expect(find.byKey(Key('starnyx-form-symbol-$key')), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Scorpio'), findsOneWidget);
    expect(find.bySemanticsLabel('Current'), findsNothing);

    await tester.tap(find.byKey(const Key('starnyx-form-symbol-scorpio')));
    expect(picked, 'scorpio');
  });

  testWidgets('a legacy symbol gets a leading selected "current" tile', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      _buildLocalizedApp(
        StatefulBuilder(
          builder: (context, setState) => StarnyxFormSymbolPicker(
            selectedSymbol: picked ?? 'flame',
            color: Colors.amber,
            onSymbolSelected: (String key) => setState(() => picked = key),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('starnyx-form-symbol-flame')), findsOneWidget);
    expect(_findIcon(HabitSymbols.iconFor('flame')), findsWidgets);
    final current = tester.getSemantics(find.bySemanticsLabel('Current'));
    expect(current, isSemantics(isSelected: true));

    // Picking a sign keeps the tile, so the user can go back to the legacy key.
    await tester.tap(find.byKey(const Key('starnyx-form-symbol-leo')));
    await tester.pumpAndSettle();
    expect(picked, 'leo');
    await tester.tap(find.byKey(const Key('starnyx-form-symbol-flame')));
    expect(picked, 'flame');
  });
}
