import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/domain/entities/storage_stats.dart';
import 'package:starnyx/features/settings/presentation/storage_summary.dart';

void _collect(Object? node, String path, List<String> bad) {
  if (node is Map) {
    node.forEach((k, v) => _collect(v, '$path.$k', bad));
  } else if (node is String) {
    // easy_localization only fills `{}` from `args` and `{name}` from
    // `namedArgs`; a string mixing both can never be filled correctly.
    if (node.contains('{}') && RegExp(r'\{[A-Za-z_]+\}').hasMatch(node)) {
      bad.add(path);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no translation mixes {} and {name} placeholders', () {
    final bad = <String>[];
    for (final lang in <String>['vi', 'en', 'ja']) {
      final json = jsonDecode(
        File('assets/translations/$lang.json').readAsStringSync(),
      );
      _collect(json, lang, bad);
    }
    expect(bad, isEmpty);
  });

  testWidgets('summary matches the stats, never shows braces, pluralises en', (
    tester,
  ) async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await EasyLocalization.ensureInitialized();
    for (final entry in <(String, int, int, int, String)>[
      ('vi', 4, 812, 46, '4 thói quen · 812 sao · 46 ghi chép'),
      ('en', 1, 1, 1, '1 habit · 1 star · 1 note'),
      ('en', 3, 9999, 999, '3 habits · 9999 stars · 999 notes'),
    ]) {
      await tester.pumpWidget(
        EasyLocalization(
          key: UniqueKey(),
          supportedLocales: const <Locale>[Locale('vi'), Locale('en')],
          fallbackLocale: const Locale('vi'),
          startLocale: Locale(entry.$1),
          path: 'assets/translations',
          useOnlyLangCode: true,
          child: Builder(
            builder: (context) => MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Builder(
                builder: (context) => Text(
                  storageSummaryText(
                    StorageStats(
                      bytes: 0,
                      habitCount: entry.$2,
                      completionCount: entry.$3,
                      journalCount: entry.$4,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.byType(Text)).data!;
      expect(text.replaceAll('\u00A0', ' '), entry.$5);
      expect(text, isNot(contains('{')));
    }
  });
}
