import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

/// Settings group (STX-N014): `surfaceLevel1`, radius 20, two 52px rows split
/// by a divider: "Ngày bắt đầu" with its value (opens the date picker) and
/// "Nhắc lúc {time}" with a switch in the habit [color] (the time opens the
/// time picker). Validation messages show under their row.
class StarnyxFormSettingsGroup extends StatelessWidget {
  const StarnyxFormSettingsGroup({
    required this.startDateLabel,
    required this.onStartDateTap,
    required this.reminderEnabled,
    required this.reminderTime,
    required this.onReminderToggle,
    required this.onReminderTimeTap,
    required this.color,
    this.startDateError,
    this.reminderError,
    super.key,
  });

  final String startDateLabel;
  final VoidCallback onStartDateTap;
  final bool reminderEnabled;
  final String reminderTime;
  final ValueChanged<bool> onReminderToggle;
  final VoidCallback onReminderTimeTap;
  final Color color;
  final String? startDateError;
  final String? reminderError;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rowStyle = textTheme.bodyLarge?.copyWith(
      color: AppColors.textPrimary,
    );
    final valueStyle = textTheme.bodyLarge?.copyWith(
      color: AppColors.textSecondary,
      fontFeatures: AppFonts.tabularFigures,
    );

    return Material(
      color: AppColors.surfaceLevel1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.group),
      ),
      child: Column(
        children: <Widget>[
          InkWell(
            key: const Key('starnyx-form-start-on'),
            onTap: onStartDateTap,
            child: _Row(
              error: startDateError,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'starnyx_form.start_on_label'.tr(),
                      style: rowStyle,
                    ),
                  ),
                  Text(startDateLabel, style: valueStyle),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          _Row(
            error: reminderError,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    key: const Key('starnyx-form-reminder-time'),
                    onTap: reminderEnabled ? onReminderTimeTap : null,
                    child: Text.rich(
                      TextSpan(
                        style: rowStyle,
                        children: <TextSpan>[
                          TextSpan(text: '${'starnyx_form.reminder_at'.tr()} '),
                          TextSpan(text: reminderTime, style: valueStyle),
                        ],
                      ),
                    ),
                  ),
                ),
                Semantics(
                  label: 'starnyx_form.reminder_label'.tr(),
                  child: Switch(
                    key: const Key('starnyx-form-reminder-switch'),
                    value: reminderEnabled,
                    activeTrackColor: color,
                    onChanged: onReminderToggle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.child, this.error});

  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            child,
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  error!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.destructive,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
