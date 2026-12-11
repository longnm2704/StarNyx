import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:zodia/core/widgets/app_sheet.dart';
import 'package:zodia/features/habit_form/presentation/widgets/habit_form_color_utils.dart';

Future<String?> showHabitFormColorPickerSheet(
  BuildContext context,
  String initialColorHex,
) {
  var editingColor = habitColorFromHex(initialColorHex);

  return showAppSheet<String>(
    context: context,
    title: 'habit_form.selected_color_label'.tr(),
    doneLabel: 'habit_form.picker_done'.tr(),
    onDone: () => habitHexFromColor(editingColor),
    // ponytail: ColorPicker keeps its own state; the closure only records it.
    child: ColorPicker(
      pickerColor: editingColor,
      onColorChanged: (Color value) => editingColor = value,
      enableAlpha: false,
      paletteType: PaletteType.hsvWithHue,
      displayThumbColor: true,
      labelTypes: const <ColorLabelType>[],
      pickerAreaHeightPercent: 0.6,
    ),
  );
}
