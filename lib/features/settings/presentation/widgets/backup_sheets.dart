import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/backup_file_codec.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

// Rose tint for warnings on the sheets (`#FFC2CD`, design BackupImportSheet).
const backupWarningText = Color(0xFFFFC2CD);

/// Export sheet (STX-N027): asks whether to encrypt, then pops the passphrase
/// ('' = export unencrypted). Pops null when cancelled.
Future<String?> showBackupExportSheet(BuildContext context) {
  return showAppCustomSheet<String>(
    context: context,
    key: const Key('backup-export-sheet'),
    builder: (_) => const _ExportSheet(),
  );
}

/// Import sheet (STX-N027): shows the picked [fileName] and the replace
/// warning. [decode] turns the passphrase (null for an unencrypted file) into
/// the backup payload; a wrong passphrase keeps the sheet open with an error.
///
/// Pops the decoded `Map<String, dynamic>`, `false` when the file is
/// unreadable, or null when cancelled.
Future<Object?> showBackupImportSheet(
  BuildContext context, {
  required String fileName,
  required bool encrypted,
  required Future<Map<String, dynamic>> Function(String? passphrase) decode,
}) {
  return showAppCustomSheet<Object>(
    context: context,
    key: const Key('backup-import-sheet'),
    builder: (_) =>
        _ImportSheet(fileName: fileName, encrypted: encrypted, decode: decode),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet();

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  final _passphrase = TextEditingController();
  final _confirm = TextEditingController();
  bool _encrypt = true;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _mismatch =>
      _confirm.text.isNotEmpty && _confirm.text != _passphrase.text;
  bool get _match =>
      _confirm.text.isNotEmpty && _confirm.text == _passphrase.text;
  bool get _canExport =>
      !_encrypt || (_passphrase.text.trim().isNotEmpty && _match);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'settings.backup_sheet_title'.tr(),
          style: textTheme.headlineSmall?.copyWith(
            fontFamily: AppFonts.headline,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'settings.backup_sheet_message'.tr(),
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.tile + 2),
          ),
          child: Row(
            children: <Widget>[
              const AppIcon(
                icon: HugeIconsStrokeRounded.strokeRoundedSquareLock02,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'settings.backup_encrypt_toggle'.tr(),
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Switch(
                key: const Key('backup-encrypt-switch'),
                value: _encrypt,
                onChanged: (value) => setState(() => _encrypt = value),
              ),
            ],
          ),
        ),
        if (_encrypt) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          BackupPasswordField(
            fieldKey: const Key('backup-passphrase-field'),
            label: 'settings.backup_passphrase_label'.tr(),
            controller: _passphrase,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          BackupPasswordField(
            fieldKey: const Key('backup-passphrase-confirm-field'),
            label: 'settings.backup_passphrase_confirm_label'.tr(),
            controller: _confirm,
            onChanged: (_) => setState(() {}),
            errorText: _mismatch
                ? 'settings.backup_passphrase_mismatch'.tr()
                : null,
            matched: _match,
            toggleVisibility: false,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _SheetNote(
          icon: HugeIconsStrokeRounded.strokeRoundedInformationCircle,
          color: AppColors.primary,
          textColor: AppColors.primary,
          text: 'settings.backup_sheet_info'.tr(),
        ),
        const SizedBox(height: AppSpacing.md),
        _SheetButtons(
          cancelLabel: 'settings.backup_cancel'.tr(),
          confirmKey: const Key('backup-export-confirm'),
          confirmLabel: _encrypt
              ? 'settings.backup_export_encrypted'.tr()
              : 'settings.backup_export_plain'.tr(),
          onConfirm: _canExport
              ? () => Navigator.of(
                  context,
                ).pop(_encrypt ? _passphrase.text.trim() : '')
              : null,
        ),
      ],
    );
  }
}

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({
    required this.fileName,
    required this.encrypted,
    required this.decode,
  });

  final String fileName;
  final bool encrypted;
  final Future<Map<String, dynamic>> Function(String? passphrase) decode;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  final _passphrase = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _passphrase.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final payload = await widget.decode(
        widget.encrypted ? _passphrase.text.trim() : null,
      );
      if (mounted) Navigator.of(context).pop(payload);
    } on BackupFileCodecException catch (error) {
      if (!mounted) return;
      if (error.code == BackupFileCodecErrorCode.invalidPassphrase ||
          error.code == BackupFileCodecErrorCode.passphraseRequired) {
        setState(() {
          _busy = false;
          _error = 'settings.backup_import_passphrase_error'.tr();
        });
        _focus.requestFocus();
      } else {
        Navigator.of(context).pop(false);
      }
    } catch (_) {
      if (mounted) Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final encrypted = widget.encrypted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (encrypted)
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 52,
              height: 52,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.lavender.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.group - 2),
              ),
              child: const Center(
                child: AppIcon(
                  icon: HugeIconsStrokeRounded.strokeRoundedSquareLock02,
                  size: 24,
                  color: AppColors.lavender,
                ),
              ),
            ),
          ),
        Text(
          encrypted
              ? 'settings.backup_import_passphrase_title'.tr()
              : 'settings.import_confirm_title'.tr(),
          style: textTheme.headlineSmall?.copyWith(
            fontFamily: AppFonts.headline,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (encrypted) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'settings.backup_import_passphrase_message'.tr(),
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Container(
          key: const Key('backup-import-file-row'),
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.tile + 2),
          ),
          child: Row(
            children: <Widget>[
              const AppIcon(
                icon: HugeIconsStrokeRounded.strokeRoundedFile01,
                size: 20,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  widget.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (encrypted) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'settings.backup_encrypted_tag'.tr(),
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (encrypted) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          BackupPasswordField(
            fieldKey: const Key('backup-import-passphrase-field'),
            label: 'settings.backup_passphrase_label'.tr(),
            controller: _passphrase,
            focusNode: _focus,
            autofocus: true,
            errorText: _error,
            onChanged: (_) => setState(() => _error = null),
            onSubmitted: (_) => _submit(),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _SheetNote(
          icon: HugeIconsStrokeRounded.strokeRoundedAlert02,
          color: AppColors.destructive,
          textColor: backupWarningText,
          text: 'settings.import_confirm_message'.tr(),
        ),
        const SizedBox(height: AppSpacing.md),
        _SheetButtons(
          cancelLabel: 'settings.backup_cancel'.tr(),
          confirmKey: const Key('backup-import-confirm'),
          confirmLabel: encrypted
              ? 'settings.backup_import_unlock'.tr()
              : 'settings.import_confirm'.tr(),
          isLoading: _busy,
          onConfirm: !encrypted || _passphrase.text.trim().isNotEmpty
              ? _submit
              : null,
        ),
      ],
    );
  }
}

/// 8 % tinted info / warning box used on both sheets.
class _SheetNote extends StatelessWidget {
  const _SheetNote({
    required this.icon,
    required this.color,
    required this.textColor,
    required this.text,
  });

  final List<List<dynamic>> icon;
  final Color color;
  final Color textColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.comfy),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.tile + 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.micro),
            child: AppIcon(icon: icon, size: 20, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: textColor, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetButtons extends StatelessWidget {
  const _SheetButtons({
    required this.cancelLabel,
    required this.confirmKey,
    required this.confirmLabel,
    required this.onConfirm,
    this.isLoading = false,
  });

  final String cancelLabel;
  final Key confirmKey;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: AppPrimaryButton(
            key: const Key('backup-sheet-cancel'),
            variant: AppPrimaryButtonVariant.dark,
            height: 56,
            label: cancelLabel,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 2,
          child: AppPrimaryButton(
            key: confirmKey,
            height: 56,
            label: confirmLabel,
            isLoading: isLoading,
            onPressed: onConfirm,
          ),
        ),
      ],
    );
  }
}

/// Labelled password field: caps label, show/hide eye (44 px), gold border
/// when focused, rose when [errorText] is set, ice check when [matched].
class BackupPasswordField extends StatefulWidget {
  const BackupPasswordField({
    required this.label,
    required this.controller,
    super.key,
    this.fieldKey,
    this.focusNode,
    this.autofocus = false,
    this.errorText,
    this.matched = false,
    this.toggleVisibility = true,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final Key? fieldKey;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? errorText;
  final bool matched;
  final bool toggleVisibility;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<BackupPasswordField> createState() => _BackupPasswordFieldState();
}

class _BackupPasswordFieldState extends State<BackupPasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.group - 4),
          borderSide: BorderSide(color: color, width: width),
        );
    final hasError = widget.errorText != null;
    Widget? suffix;
    if (widget.toggleVisibility) {
      suffix = IconButton(
        tooltip: _visible
            ? 'settings.backup_hide_password'.tr()
            : 'settings.backup_show_password'.tr(),
        constraints: const BoxConstraints.tightFor(width: 44, height: 44),
        onPressed: () => setState(() => _visible = !_visible),
        icon: AppIcon(
          icon: _visible
              ? HugeIconsStrokeRounded.strokeRoundedViewOff
              : HugeIconsStrokeRounded.strokeRoundedView,
          size: 20,
          color: AppColors.textTertiary,
        ),
      );
    } else if (widget.matched) {
      suffix = const Padding(
        padding: EdgeInsets.only(right: AppSpacing.sm),
        child: AppIcon(
          icon: HugeIconsStrokeRounded.strokeRoundedTick02,
          size: 20,
          color: AppColors.info,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          widget.label.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: AppColors.textTertiary,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          key: widget.fieldKey,
          controller: widget.controller,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          obscureText: widget.toggleVisibility ? !_visible : true,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.background,
            suffixIcon: suffix,
            border: border(AppColors.border),
            enabledBorder: hasError
                ? border(AppColors.destructive, 1.5)
                : border(AppColors.border),
            focusedBorder: hasError
                ? border(AppColors.destructive, 1.5)
                : border(AppColors.primary.withValues(alpha: 0.6), 1.5),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.destructive,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
