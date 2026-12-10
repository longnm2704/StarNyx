import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

/// Zodiac picker (STX-N014): a 6-column grid of the 12 signs
/// ([HabitSymbols.zodiac]) as a radio group. Selected tile: [color] @ 15 %
/// fill, 1px [color] border and glyph; others: `surfaceLevel1` with a
/// `textSecondary` glyph.
///
/// A habit saved with a legacy key gets an extra leading "current" tile with
/// that icon, so saving without picking a sign keeps the key unchanged.
class StarnyxFormSymbolPicker extends StatefulWidget {
  const StarnyxFormSymbolPicker({
    required this.selectedSymbol,
    required this.color,
    required this.onSymbolSelected,
    super.key,
  });

  /// Currently selected habit symbol key (e.g. 'aries', or a legacy key).
  final String selectedSymbol;

  /// Accent of the selected tile.
  final Color color;

  final ValueChanged<String> onSymbolSelected;

  /// Name shown next to the section label for [key].
  static String nameFor(String key) => HabitSymbols.isZodiac(key)
      ? 'starnyx_form.zodiac.$key'.tr()
      : 'starnyx_form.symbol_current'.tr();

  @override
  State<StarnyxFormSymbolPicker> createState() =>
      _StarnyxFormSymbolPickerState();
}

class _StarnyxFormSymbolPickerState extends State<StarnyxFormSymbolPicker> {
  // The habit's legacy (non-zodiac) key, kept as a tile so the user can go
  // back to it after trying a sign.
  late final String? _legacySymbol =
      HabitSymbols.isZodiac(widget.selectedSymbol)
      ? null
      : widget.selectedSymbol;

  @override
  Widget build(BuildContext context) {
    final keys = <String>[?_legacySymbol, ...HabitSymbols.zodiac];
    return GridView.count(
      crossAxisCount: 6,
      mainAxisSpacing: AppSpacing.xs,
      crossAxisSpacing: AppSpacing.xs,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      children: <Widget>[
        for (final key in keys)
          _SymbolTile(
            symbolKey: key,
            label: StarnyxFormSymbolPicker.nameFor(key),
            color: widget.color,
            isSelected: key == widget.selectedSymbol,
            onTap: () => widget.onSymbolSelected(key),
          ),
      ],
    );
  }
}

class _SymbolTile extends StatelessWidget {
  const _SymbolTile({
    required this.symbolKey,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String symbolKey;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      inMutuallyExclusiveGroup: true,
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('starnyx-form-symbol-$symbolKey'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppDurations.fast,
          constraints: const BoxConstraints(minHeight: AppSize.symbolTile),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.15)
                : AppColors.surfaceLevel1,
            borderRadius: BorderRadius.circular(AppRadius.tile),
            border: Border.all(color: isSelected ? color : Colors.transparent),
          ),
          child: Center(
            child: AppIcon(
              icon: HabitSymbols.iconFor(symbolKey),
              color: isSelected ? color : AppColors.textSecondary,
              size: 20,
              strokeWidth: 1.8,
            ),
          ),
        ),
      ),
    );
  }
}
