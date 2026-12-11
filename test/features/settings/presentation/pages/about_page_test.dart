import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starnyx/features/settings/presentation/pages/about_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'StarNyx',
      packageName: 'app.starnyx',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('shows the version, three cards and the footer', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale('vi')],
        fallbackLocale: const Locale('vi'),
        startLocale: const Locale('vi'),
        path: 'assets/translations',
        useOnlyLangCode: true,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: Scaffold(body: AboutPage(onBack: () {})),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Về StarNyx'), findsOneWidget);
    expect(find.text('Phiên bản 1.2.3 (45)'), findsOneWidget);
    expect(find.text('Sứ mệnh'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Bầu trời của riêng bạn'), 100);
    expect(find.text('Quyền riêng tư là trên hết'), findsOneWidget);
    expect(find.text('Bầu trời của riêng bạn'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Tạo ra cho sự tiến bộ yên tĩnh và bền bỉ.'),
      200,
    );
    expect(tester.takeException(), isNull);
  });
}
