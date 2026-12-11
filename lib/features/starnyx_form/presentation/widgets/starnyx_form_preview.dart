import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

/// Live 7-day preview (STX-N014): lit, lit, missed, lit, lit, lit, today,
/// drawn with the selected symbol and color on a 112px sunken card.
class StarnyxFormPreview extends StatelessWidget {
  const StarnyxFormPreview({
    required this.symbolKey,
    required this.color,
    super.key,
  });

  final String symbolKey;
  final Color color;

  // null = missed (dot), true = today (large), false = lit.
  static const List<bool?> _slots = <bool?>[
    false,
    false,
    null,
    false,
    false,
    false,
    true,
  ];

  @override
  Widget build(BuildContext context) {
    final icon = HabitSymbols.iconFor(symbolKey);
    return Semantics(
      label: 'starnyx_form.preview_label'.tr(),
      image: true,
      excludeSemantics: true,
      child: Container(
        key: const Key('starnyx-form-preview'),
        height: 112,
        decoration: BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: BorderRadius.circular(AppRadius.hero),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (final (i, slot) in _slots.indexed) ...<Widget>[
              if (i > 0) const SizedBox(width: AppSpacing.cozy),
              if (slot == null)
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.dotMissed,
                  ),
                )
              else
                AppGlyph(
                  icon: icon,
                  color: color,
                  size: slot ? 22 : 15,
                  strokeWidth: 2.2,
                  glow: slot ? 6 : 4,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
