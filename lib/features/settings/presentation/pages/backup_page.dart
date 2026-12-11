import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:share_plus/share_plus.dart';
import 'package:starnyx/app/reminder_permission.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/backup_file_codec.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_event.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_state.dart';
import 'package:starnyx/features/settings/presentation/widgets/backup_sheets.dart';

const _buttonHeight = 52.0;

/// How the backup screen replaced local data; it pops with this.
enum BackupOutcome { imported }

/// Full-screen backup & export screen (Nocturne `sao_luu_xuat_du_lieu`).
///
/// Uses the [SettingsBloc] provided by the Settings tab. Pops with a
/// [BackupOutcome] after an import replaced local data so the
/// caller can reload (onboarding only finishes on an import).
class BackupPage extends StatefulWidget {
  const BackupPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsBloc>().add(const SettingsStorageRequested());
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: MultiBlocListener(
        listeners: <BlocListener<SettingsBloc, SettingsState>>[
          BlocListener<SettingsBloc, SettingsState>(
            listenWhen: (previous, current) =>
                previous.exportStatus != current.exportStatus,
            listener: _onExportStatus,
          ),
          BlocListener<SettingsBloc, SettingsState>(
            listenWhen: (previous, current) =>
                previous.importStatus != current.importStatus,
            listener: (context, state) async {
              if (state.importStatus == AsyncStatus.success) {
                _showSnackBar(context, 'settings.import_success'.tr());
                // Imported reminders can't fire until notifications are
                // allowed; ask now (denial shows the calm snackbar).
                if (state.needsReminderPermission) {
                  await requestReminderPermission(context);
                }
                if (!context.mounted) return;
                Navigator.of(context).pop(BackupOutcome.imported);
              } else if (state.hasImportFailure) {
                _showSnackBar(
                  context,
                  'settings.import_error_title'.tr(),
                  isError: true,
                );
              }
            },
          ),
        ],
        child: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) => ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.pageTop,
              AppSpacing.pageHorizontal,
              AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
            ),
            children: <Widget>[
              AppPageHeader(
                title: 'settings.backup_title'.tr(),
                subtitle: 'settings.backup_intro'.tr(),
                backKey: const Key('backup-back-button'),
                onBack: widget.onBack,
              ),
              const SizedBox(height: AppSpacing.lg),
              _BackupCard(
                icon: HugeIconsStrokeRounded.strokeRoundedUpload04,
                accent: AppColors.primary,
                title: 'settings.export_label'.tr(),
                hint: 'settings.backup_export_card_hint'.tr(),
                children: <Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      _MiniStat(
                        value: state.storage?.habitCount,
                        label: 'settings.backup_stat_habits'.tr(),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _MiniStat(
                        value: state.storage?.completionCount,
                        label: 'settings.backup_stat_checkins'.tr(),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _MiniStat(
                        value: state.storage?.journalCount,
                        label: 'settings.backup_stat_journal'.tr(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppPrimaryButton(
                    key: const Key('backup-export-button'),
                    height: _buttonHeight,
                    label: 'settings.export_label'.tr(),
                    isLoading: state.isExporting,
                    onPressed: () => _handleExportTap(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _BackupCard(
                icon: HugeIconsStrokeRounded.strokeRoundedDownload04,
                accent: AppColors.lavender,
                title: 'settings.import_label'.tr(),
                hint: 'settings.backup_import_card_hint'.tr(),
                children: <Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.comfy),
                    decoration: BoxDecoration(
                      color: AppColors.destructive.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.tile + 2),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Padding(
                          padding: EdgeInsets.only(top: AppSpacing.micro),
                          child: AppIcon(
                            icon: HugeIconsStrokeRounded.strokeRoundedAlert02,
                            size: 20,
                            color: AppColors.destructive,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'settings.backup_import_warning'.tr(),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: backupWarningText,
                                  height: 1.4,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppPrimaryButton(
                    key: const Key('backup-import-button'),
                    variant: AppPrimaryButtonVariant.dark,
                    height: _buttonHeight,
                    label: 'settings.backup_pick_file'.tr(),
                    isLoading: state.importStatus == AsyncStatus.inProgress,
                    onPressed: () => _handleImportTap(context),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'settings.backup_footer'.tr(),
                textAlign: TextAlign.center,
                // Regular 12px (labelSmall is the 600-weight tracked overline).
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onExportStatus(
    BuildContext context,
    SettingsState state,
  ) async {
    if (state.hasExportFailure) {
      _showSnackBar(context, 'settings.export_error_title'.tr(), isError: true);
      return;
    }
    if (state.exportStatus != AsyncStatus.success ||
        state.exportedFilePath == null) {
      return;
    }
    final path = state.exportedFilePath!;
    final result = await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(path)],
        subject: 'settings.export_success'.tr(),
      ),
    );
    // ponytail: a dismissed share deletes the temp file right away. After a
    // successful share the receiving app may still be reading it (Android
    // reads the content URI asynchronously), so it is deleted at the next
    // export instead (SettingsBloc), or by the OS temp cleanup.
    if (result.status == ShareResultStatus.dismissed) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
    if (result.status == ShareResultStatus.success && context.mounted) {
      _showSnackBar(context, 'settings.export_success'.tr());
    }
  }

  Future<void> _handleExportTap(BuildContext context) async {
    final passphrase = await showBackupExportSheet(context);
    if (!context.mounted || passphrase == null) {
      return;
    }
    context.read<SettingsBloc>().add(
      SettingsExportRequested(
        passphrase: passphrase.isEmpty ? null : passphrase,
      ),
    );
  }

  Future<void> _handleImportTap(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json', backupFileExtension],
    );
    if (result == null ||
        result.files.single.path == null ||
        !context.mounted) {
      return;
    }

    try {
      final file = File(result.files.single.path!);
      final payload = await _confirmImport(context, file);
      if (!context.mounted) return;
      if (payload is Map<String, dynamic>) {
        context.read<SettingsBloc>().add(SettingsImportRequested(payload));
      } else if (payload == false) {
        _showSnackBar(
          context,
          'settings.import_error_title'.tr(),
          isError: true,
        );
      }
    } catch (_) {
      if (context.mounted) {
        _showSnackBar(
          context,
          'settings.import_error_title'.tr(),
          isError: true,
        );
      }
    }
  }

  // One sheet shows the replace warning exactly once; an encrypted file also
  // asks for its passphrase there. Returns the payload, false when the file
  // is unreadable, or null when cancelled.
  Future<Object?> _confirmImport(BuildContext context, File file) async {
    final extension = file.path.split('.').last.toLowerCase();
    final text = await file.readAsString();
    if (!context.mounted) return null;
    final name = file.uri.pathSegments.last;

    if (extension == 'json') {
      return showBackupImportSheet(
        context,
        fileName: name,
        encrypted: false,
        decode: (_) async => _decodeJsonMap(text),
      );
    }
    if (extension != backupFileExtension) {
      throw const FormatException('Unsupported backup extension');
    }

    final codec = BackupFileCodec();
    var encrypted = false;
    try {
      await codec.decodeJsonMap(text);
    } on BackupFileCodecException catch (error) {
      if (error.code != BackupFileCodecErrorCode.passphraseRequired) rethrow;
      encrypted = true;
    }
    if (!context.mounted) return null;
    return showBackupImportSheet(
      context,
      fileName: name,
      encrypted: encrypted,
      decode: (passphrase) => codec.decodeJsonMap(text, passphrase: passphrase),
    );
  }

  Map<String, dynamic> _decodeJsonMap(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is Map) {
      return decoded.cast<String, dynamic>();
    }
    throw const FormatException('Root is not an object');
  }
}

// Neutral theme snackbar; errors only tint the icon and text.
void _showSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: <Widget>[
          if (isError) ...<Widget>[
            const AppIcon(
              icon: HugeIconsStrokeRounded.strokeRoundedAlert02,
              size: 18,
              color: AppColors.destructive,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Text(
              message,
              style: isError
                  ? Theme.of(context).snackBarTheme.contentTextStyle?.copyWith(
                      color: AppColors.destructive,
                    )
                  : null,
            ),
          ),
        ],
      ),
    ),
  );
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.hint,
    required this.children,
  });

  final List<List<dynamic>> icon;
  final Color accent;
  final String title;
  final String hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      radius: AppRadius.hero,
      padding: AppSpacing.cardHeroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: AppSize.iconButton,
                height: AppSize.iconButton,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Center(
                  child: AppIcon(icon: icon, size: 22, color: accent),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontFamily: AppFonts.headline,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.micro),
                    Text(
                      hint,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final int? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.cozy,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceLevel2,
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              value?.toString() ?? '–',
              style: textTheme.titleMedium?.copyWith(
                fontFamily: AppFonts.headline,
                fontWeight: FontWeight.w600,
                fontFeatures: AppFonts.tabularFigures,
              ),
            ),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
