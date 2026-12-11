import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_primary_button.dart';

/// Shows the shared bottom sheet: theme sheet surface, drag handle, radius
/// and hairline (see `bottomSheetTheme`), a headline [title] and [child].
///
/// With [doneLabel], a solid Done pill pops the sheet with [onDone]'s value.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  required Widget child,
  String? doneLabel,
  T Function()? onDone,
  Key? key,
  Key? doneKey,
  bool useRootNavigator = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: appSheetAnimation(context),
    useRootNavigator: useRootNavigator,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (sheetContext) => Padding(
      key: key,
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            0,
            AppSpacing.pageHorizontal,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                title,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              child,
              if (doneLabel != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                AppPrimaryButton(
                  key: doneKey,
                  label: doneLabel,
                  onPressed: () =>
                      Navigator.of(sheetContext).pop(onDone?.call()),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nocturne modal bottom sheet shell (backup, language): [fill] surface with a
/// 1px top border, a 36x4 handle, a [scrim] barrier and `10 20 34` padding
/// that lifts above the keyboard and scrolls when it does not fit.
///
/// [builder] supplies the content below the handle. [glow] paints a soft
/// radial highlight clipped at the top of the sheet.
Future<T?> showAppCustomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Color fill = const Color(0xFF11162C),
  double radius = 28,
  double scrim = 0.6,
  Color? glow,
  Key? key,
  bool useRootNavigator = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: appSheetAnimation(context),
    useSafeArea: true,
    // The shell draws its own 36x4 handle; the theme's would be a second one.
    showDragHandle: false,
    useRootNavigator: useRootNavigator,
    backgroundColor: fill,
    barrierColor: Colors.black.withValues(alpha: scrim),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      side: const BorderSide(color: AppColors.border),
    ),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      return Padding(
        key: key,
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Stack(
          children: <Widget>[
            if (glow != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 300,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 0.9,
                        colors: <Color>[
                          glow.withValues(alpha: 0.12),
                          glow.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                AppSpacing.cozy,
                AppSpacing.pageHorizontal,
                media.viewInsets.bottom > 0
                    ? AppSpacing.md
                    : AppSpacing.sheetBottom > media.padding.bottom
                    ? AppSpacing.sheetBottom
                    : media.padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  builder(sheetContext),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Shared sheet motion: 300 ms easeOutCubic in, 200 ms easeInCubic out
/// (instant when the platform asks for reduced motion).
AnimationStyle appSheetAnimation(BuildContext context) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
    return AnimationStyle.noAnimation;
  }
  return const AnimationStyle(
    duration: AppDurations.sheetIn,
    reverseDuration: AppDurations.sheetOut,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
}
