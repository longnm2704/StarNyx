import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_event.dart';

/// Two separate confirmations (the first explains, the second commits), then
/// asks the [SettingsBloc] above [context] to delete everything. Returns true
/// when the delete was requested; the page listens to the bloc for the
/// success / error snackbar and the reload.
Future<bool> confirmAndDeleteAllData(BuildContext context) async {
  final proceed = await showAppConfirmDialog(
    context: context,
    title: 'settings.delete_all_confirm_title'.tr(),
    message: 'settings.delete_all_confirm_message'.tr(),
    cancelLabel: 'settings.backup_cancel'.tr(),
    confirmLabel: 'settings.backup_export_confirm'.tr(),
    icon: HugeIconsStrokeRounded.strokeRoundedAlert01,
    actionStyle: AppConfirmActionStyle.destructive,
  );
  if (proceed != true || !context.mounted) return false;
  final confirmed = await showAppConfirmDialog(
    context: context,
    title: 'settings.delete_all_final_title'.tr(),
    message: 'settings.delete_all_final_message'.tr(),
    cancelLabel: 'settings.backup_cancel'.tr(),
    confirmLabel: 'settings.delete_all_final_confirm'.tr(),
    icon: HugeIconsStrokeRounded.strokeRoundedDelete02,
    actionStyle: AppConfirmActionStyle.destructive,
  );
  if (confirmed != true || !context.mounted) return false;
  context.read<SettingsBloc>().add(const SettingsDeleteAllRequested());
  return true;
}
