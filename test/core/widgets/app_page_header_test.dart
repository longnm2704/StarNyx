import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starnyx/core/widgets/app_page_header.dart';

void main() {
  for (final n in <int>[0, 1, 2]) {
    testWidgets('centerTitle is screen-centered with 1 leading / $n trailing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppPageHeader(
                title: 'Title',
                centerTitle: true,
                onBack: () {},
                trailing: n == 0
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          for (var i = 0; i < n; i++)
                            const SizedBox(width: 44, height: 44),
                        ],
                      ),
              ),
            ),
          ),
        ),
      );
      final width = tester.getSize(find.byType(MaterialApp)).width;
      expect(tester.getCenter(find.text('Title')).dx, closeTo(width / 2, 1));
    });
  }
}
