import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/app/theme/app_theme.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

// STX-N003: every shared widget renders at 320px width and 2.0 text scale
// without overflow (an overflow fails the test as a FlutterError).
void main() {
  testWidgets('shared widgets fit 320px at 2.0 text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 4000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 4000),
            textScaler: TextScaler.linear(2.0),
          ),
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                for (final variant in AppPrimaryButtonVariant.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppPrimaryButton(
                      label: 'Thắp hôm nay ${variant.name}',
                      icon: HugeIconsStrokeRounded.strokeRoundedZodiacAries,
                      variant: variant,
                      onPressed: () {},
                    ),
                  ),
                const AppPrimaryButton(label: 'Disabled', onPressed: null),
                const AppCard(child: Text('Card')),
                const AppSectionLabel('Tùy chọn chung', trailing: 'Note'),
                AppPageHeader(
                  title: 'Chòm sao của bạn',
                  subtitle: 'Chạm để chuyển',
                  onBack: () {},
                  trailing: TextButton(
                    onPressed: () {},
                    child: const Text('Sửa thứ tự'),
                  ),
                ),
                AppPageHeader(
                  title: 'Ghi chép mới',
                  centerTitle: true,
                  onBack: () {},
                ),
                Row(
                  children: <Widget>[
                    AppFilterChip(
                      label: 'Tất cả',
                      selected: true,
                      onTap: () {},
                    ),
                    Flexible(
                      child: AppFilterChip(
                        label: 'Thiền',
                        selected: false,
                        onTap: () {},
                      ),
                    ),
                  ],
                ),
                AppSegmentedControl<int>(
                  segments: const <int, String>{
                    0: 'Tuần',
                    1: 'Tháng',
                    2: 'Năm',
                  },
                  selected: 1,
                  onChanged: (_) {},
                ),
                Row(
                  children: <Widget>[
                    AppProfileButton(onPressed: () {}),
                    AppCircleIconButton(
                      icon: HugeIconsStrokeRounded.strokeRoundedArrowLeft01,
                      tooltip: 'Back',
                      onPressed: () {},
                    ),
                    const AppCircleIconButton(
                      icon: HugeIconsStrokeRounded.strokeRoundedArrowRight01,
                      tooltip: 'Next',
                      onPressed: null,
                    ),
                  ],
                ),
                Switch(value: true, onChanged: (_) {}),
                Switch(value: false, onChanged: (_) {}),
                const TextField(
                  decoration: InputDecoration(hintText: 'Tiêu đề'),
                ),
                const AppEmptyState(
                  title: 'Chưa có gì',
                  message: 'Bắt đầu nào',
                ),
                const AppErrorState(
                  title: 'Lỗi',
                  message: 'Thử lại',
                  retryLabel: 'Thử lại',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Chòm sao của bạn'), findsOneWidget);
  });
}
