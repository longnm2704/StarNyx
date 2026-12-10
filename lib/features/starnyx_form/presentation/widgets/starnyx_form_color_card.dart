import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_picker_sheet.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

// Localized name per preset, in [AppColors.starnyxPresetColorHexes] order.
const List<String> _kPresetNameKeys = <String>[
  'starnyx_form.color_gold',
  'starnyx_form.color_lavender',
  'starnyx_form.color_ice',
  'starnyx_form.color_rose',
];

/// Color row (STX-N014): four 44px preset swatches and a dashed "+" circle
/// that opens the custom color picker. The selected swatch gets a 3px gap in
/// the page color, then a 2px ring in its own color.
class StarnyxFormColorCard extends StatelessWidget {
  const StarnyxFormColorCard({
    required this.selectedColorHex,
    required this.onColorSelected,
    super.key,
  });

  final String selectedColorHex;
  final ValueChanged<String> onColorSelected;

  Future<void> _pickCustomColor(BuildContext context) async {
    final pickedColorHex = await showStarnyxFormColorPickerSheet(
      context,
      selectedColorHex,
    );
    if (pickedColorHex != null) {
      onColorSelected(pickedColorHex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedHex = normalizeStarnyxHex(selectedColorHex);
    final presets = AppColors.starnyxPresetColorHexes
        .map(normalizeStarnyxHex)
        .toList(growable: false);
    final isCustom = !presets.contains(selectedHex);

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: <Widget>[
        for (var i = 0; i < presets.length; i++)
          _Swatch(
            key: Key('starnyx-form-color-${presets[i]}'),
            color: starnyxColorFromHex(presets[i]),
            isSelected: presets[i] == selectedHex,
            semanticsLabel: _kPresetNameKeys[i].tr(),
            onTap: () => onColorSelected(presets[i]),
          ),
        _Swatch(
          key: const Key('starnyx-form-color-custom'),
          // A custom color fills the "+" circle so the selection stays
          // visible.
          color: isCustom ? starnyxColorFromHex(selectedHex) : null,
          isSelected: isCustom,
          semanticsLabel: 'starnyx_form.color_custom'.tr(),
          onTap: () => _pickCustomColor(context),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.isSelected,
    required this.semanticsLabel,
    required this.onTap,
    super.key,
  });

  /// Null draws the dashed "+" circle.
  final Color? color;
  final bool isSelected;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fill = color;
    return Semantics(
      label: semanticsLabel,
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox.square(
          dimension: AppSize.swatch,
          child: fill == null
              ? const CustomPaint(
                  painter: _DashedCirclePainter(),
                  child: Center(
                    child: Text(
                      '+',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 20,
                        height: 1,
                      ),
                    ),
                  ),
                )
              : AnimatedContainer(
                  duration: AppDurations.fast,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill,
                    // Ring: 2px in the swatch color outside a 3px gap in
                    // the page color (shadows paint in list order).
                    boxShadow: isSelected
                        ? <BoxShadow>[
                            BoxShadow(color: fill, spreadRadius: 5),
                            const BoxShadow(
                              color: AppColors.background,
                              spreadRadius: 3,
                            ),
                          ]
                        : null,
                  ),
                ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color =
          const Color(0x4DB4BEFF) // rgba(180,190,255,0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final radius = size.shortestSide / 2 - 0.5;
    final center = size.center(Offset.zero);
    const dashes = 24;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        sweep * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => false;
}
