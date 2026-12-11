import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starnyx/app/app.dart';

void main() {
  testWidgets('system font size and bold text are ignored', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    late MediaQueryData data;
    await tester.pumpWidget(
      MaterialApp(
        builder: fixedTextBuilder,
        home: Builder(
          builder: (context) {
            data = MediaQuery.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(data.textScaler, TextScaler.noScaling);
    expect(data.boldText, isFalse);
  });
}
