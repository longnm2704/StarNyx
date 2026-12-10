import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_icon.dart';

/// 44px `surfaceLevel1` circle with a 1px border; opens Settings from tab
/// headers. The mockup shows an initial, but the app stores no user name, so
/// it keeps the user glyph.
class AppProfileButton extends StatelessWidget {
  const AppProfileButton({required this.onPressed, super.key, this.inkKey});

  final VoidCallback? onPressed;

  /// Key on the InkWell, for tests that tap the avatar itself.
  final Key? inkKey;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'home.profile_semantics'.tr(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: AppSize.iconButton,
          child: Material(
            color: AppColors.surfaceLevel1,
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              key: inkKey,
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: const Center(
                child: AppIcon(
                  icon: HugeIconsStrokeRounded.strokeRoundedUser,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
