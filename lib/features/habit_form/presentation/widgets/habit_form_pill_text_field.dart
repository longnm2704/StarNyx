import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zodia/core/constants/core_constants.dart';

/// 52px `surfaceLevel1` input, radius 16, 1px border; grows with text scale
/// instead of a fixed height. Border turns rose on error.
class HabitFormPillTextField extends StatefulWidget {
  const HabitFormPillTextField({
    required this.initialValue,
    required this.hintText,
    required this.onChanged,
    super.key,
    this.minLines = 1,
    this.maxLines = 1,
    this.hasError = false,
    this.inputFormatters,
  });

  final String initialValue;
  final String hintText;
  final int minLines;
  final int maxLines;
  final bool hasError;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String> onChanged;

  @override
  State<HabitFormPillTextField> createState() => _HabitFormPillTextFieldState();
}

class _HabitFormPillTextFieldState extends State<HabitFormPillTextField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant HabitFormPillTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.text = widget.initialValue;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.input),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      fontFamily: AppFonts.body,
      color: AppColors.textPrimary,
      height: 1.4,
    );
    final idle = widget.hasError ? AppColors.destructive : AppColors.border;

    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      inputFormatters: widget.inputFormatters,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      style: textStyle,
      cursorColor: context.accent,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: textStyle?.copyWith(color: AppColors.textTertiary),
        filled: true,
        fillColor: AppColors.surfaceLevel1,
        constraints: const BoxConstraints(minHeight: AppSize.inputMinHeight),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.comfy,
        ),
        border: _border(idle),
        enabledBorder: _border(idle),
        focusedBorder: _border(
          widget.hasError ? AppColors.destructive : AppColors.borderStrong,
        ),
      ),
    );
  }
}
