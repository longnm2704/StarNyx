import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// STX-F010: no raw spacing numbers in lib/ outside AppSpacing.
void main() {
  test('EdgeInsets / SizedBox spacing uses AppSpacing tokens', () {
    final insets = RegExp(
      r'EdgeInsets\.(?:all|symmetric|fromLTRB|only)\((?:[^()]|\([^()]*\))*\)',
      dotAll: true,
    );
    final box = RegExp(r'SizedBox\((?:height|width): *[1-9]');
    final number = RegExp(r'(?<![\w.])[1-9]\d*(?:\.\d+)?(?![\w.])');
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File ||
          !f.path.endsWith('.dart') ||
          f.path.endsWith('app_spacing.dart')) {
        continue;
      }
      final src = f.readAsStringSync();
      for (final m in insets.allMatches(src)) {
        if (number.hasMatch(m.group(0)!)) {
          offenders.add('${f.path}: ${m.group(0)}');
        }
      }
      // language_sheet skeleton placeholder heights are sizes, not spacing.
      if (!f.path.endsWith('language_sheet.dart')) {
        for (final m in box.allMatches(src)) {
          offenders.add('${f.path}: ${m.group(0)}');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
