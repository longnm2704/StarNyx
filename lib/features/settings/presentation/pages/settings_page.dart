import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/app/reminder_permission.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/storage_stats.dart';
import 'package:starnyx/domain/usecases/sync_notifications_use_case.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_event.dart';
import 'package:starnyx/features/settings/presentation/bloc/settings_state.dart';
import 'package:starnyx/features/settings/presentation/delete_all_flow.dart';
import 'package:starnyx/features/settings/presentation/pages/about_page.dart';
import 'package:starnyx/features/settings/presentation/pages/backup_page.dart';

/// Full-screen Settings tab (Nocturne `cai_dat`).
///
/// Owns its [SettingsBloc] unless one is injected. [reloadToken] bumps when the
/// shell re-selects the tab so the streak and reminder summary stay fresh.
/// [onDataReplaced] fires after an import or delete-all on the backup screen.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    this.bloc,
    this.reloadToken = 0,
    this.onDataReplaced,
    super.key,
  });

  final SettingsBloc? bloc;
  final int reloadToken;
  final VoidCallback? onDataReplaced;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final SettingsBloc _bloc;
  late final bool _ownsBloc;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc = widget.bloc ?? serviceLocator<SettingsBloc>();
    _bloc.add(const SettingsSummaryRequested());
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() => _version = 'v${info.version}');
    }
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      _bloc.add(const SettingsSummaryRequested());
    }
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  // Backup and about are full-screen routes sharing this page's bloc.
  // The backup screen pops a [BackupOutcome] when local data was replaced.
  Future<void> _push(Widget Function(VoidCallback onBack) builder) async {
    final outcome = await Navigator.of(context).push<BackupOutcome>(
      MaterialPageRoute<BackupOutcome>(
        builder: (routeContext) => BlocProvider<SettingsBloc>.value(
          value: _bloc,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: builder(() => Navigator.of(routeContext).pop()),
          ),
        ),
      ),
    );
    if (!mounted) return;
    _bloc.add(const SettingsSummaryRequested());
    if (outcome != null) widget.onDataReplaced?.call();
  }

  Future<void> _onRemindersChanged(bool enabled) async {
    // Permission is asked when reminders are turned on, never at launch.
    if (enabled) await requestReminderPermission(context);
    _bloc.add(SettingsRemindersToggled(enabled));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SettingsBloc>.value(
      value: _bloc,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: BlocListener<SettingsBloc, SettingsState>(
            listenWhen: (previous, current) =>
                previous.deleteAllStatus != current.deleteAllStatus,
            listener: (context, state) {
              final ok = state.deleteAllStatus == AsyncStatus.success;
              if (!ok && state.deleteAllStatus != AsyncStatus.failure) return;
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                SnackBar(
                  content: Text(
                    (ok
                            ? 'settings.delete_all_success'
                            : 'settings.delete_all_error')
                        .tr(),
                  ),
                ),
              );
              if (ok) widget.onDataReplaced?.call();
            },
            child: BlocConsumer<SettingsBloc, SettingsState>(
              listenWhen: (previous, current) =>
                  previous.remindersToggleFailureCount !=
                  current.remindersToggleFailureCount,
              listener: (context, state) =>
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    SnackBar(
                      content: Text('settings.reminders_toggle_error'.tr()),
                    ),
                  ),
              builder: (context, state) => _SettingsContent(
                state: state,
                version: _version,
                onLanguageTap: () => _showLanguagePicker(context),
                onRemindersChanged: _onRemindersChanged,
                onBackupTap: () =>
                    _push((onBack) => BackupPage(onBack: onBack)),
                onImportTap: () =>
                    _push((onBack) => BackupPage(onBack: onBack)),
                onAboutTap: () => _push((onBack) => AboutPage(onBack: onBack)),
                onDeleteAllTap: () => confirmAndDeleteAllData(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Language names stay in their own language so users can always find theirs.
const _languages = <String, ({String name, String flag})>{
  'en': (name: 'English', flag: 'assets/icons/us.png'),
  'vi': (name: 'Tiếng Việt', flag: 'assets/icons/vn.png'),
  'ja': (name: '日本語', flag: 'assets/icons/jp.png'),
};

Future<void> _showLanguagePicker(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    key: const Key('settings-language-picker'),
    useRootNavigator: true,
    title: 'settings.language_label'.tr(),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final locale in context.supportedLocales) ...<Widget>[
          _LanguageOption(
            label: _languages[locale.languageCode]?.name ?? locale.languageCode,
            flagAsset: _languages[locale.languageCode]?.flag,
            selected: locale == context.locale,
            onTap: () async {
              Navigator.of(context, rootNavigator: true).pop();
              await context.setLocale(locale);
              // Scheduled reminder copy must follow the new language
              // (the translator set at app start reads the new locale).
              await serviceLocator<SyncNotificationsUseCase>()
                  .rebuildAllFromLocalData();
            },
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ],
    ),
  );
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.state,
    required this.version,
    required this.onLanguageTap,
    required this.onRemindersChanged,
    required this.onBackupTap,
    required this.onImportTap,
    required this.onAboutTap,
    required this.onDeleteAllTap,
  });

  final SettingsState state;
  final String version;
  final VoidCallback onLanguageTap;
  final ValueChanged<bool> onRemindersChanged;
  final VoidCallback onBackupTap;
  final VoidCallback onImportTap;
  final VoidCallback onAboutTap;
  final VoidCallback onDeleteAllTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nextReminder = state.nextReminderTime(DateTime.now());
    final reminderSubtitle = nextReminder != null && !state.notificationsAllowed
        ? 'settings.reminders_permission_off'.tr()
        : nextReminder != null
        ? 'settings.reminders_next'.tr(args: <String>[nextReminder])
        : state.canToggleReminders
        ? 'settings.reminders_off'.tr()
        : 'settings.reminders_none'.tr();

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.pageTop,
        AppSpacing.pageHorizontal,
        MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      children: <Widget>[
        // Title
        Text(
          'settings.title'.tr(),
          style: textTheme.displaySmall?.copyWith(
            fontFamily: AppFonts.headline,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Privacy card
        _PrivacyCard(),
        const SizedBox(height: AppSpacing.lg),

        // TÙY CHỌN CHUNG group
        _SettingsGroup(
          title: 'settings.general_section'.tr(),
          children: <Widget>[
            _SettingsRowWithSwitch(
              key: const Key('settings-reminders-row'),
              title: 'settings.reminders_label'.tr(),
              subtitle: reminderSubtitle,
              value: state.remindersOn,
              onChanged: state.canToggleReminders ? onRemindersChanged : null,
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
            _SettingsRowNavigate(
              key: const Key('settings-language-row'),
              title: 'settings.language_label'.tr(),
              value:
                  _languages[context.locale.languageCode]?.name ??
                  context.locale.languageCode,
              onTap: onLanguageTap,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // DỮ LIỆU & LƯU TRỮ group
        _SettingsGroup(
          title: 'settings.data_section'.tr(),
          children: <Widget>[
            _SettingsRowNavigate(
              key: const Key('settings-backup-row'),
              title: 'settings.backup_label'.tr(),
              subtitle: 'settings.backup_subtitle'.tr(),
              onTap: onBackupTap,
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
            _SettingsRowNavigate(
              key: const Key('settings-import-row'),
              title: 'settings.import_label'.tr(),
              subtitle: 'settings.import_hint'.tr(),
              onTap: onImportTap,
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
            _StorageRow(stats: state.storage),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Last group: About & Delete all
        _SettingsGroup(
          title: 'settings.about_section'.tr(),
          children: <Widget>[
            _SettingsRowNavigate(
              key: const Key('settings-about-row'),
              title: 'settings.about_label'.tr(),
              subtitle: 'settings.about_subtitle'.tr(),
              trailing: version.isEmpty ? null : Text(version),
              onTap: onAboutTap,
            ),
            const Divider(height: 1, color: AppColors.borderSubtle),
            _SettingsRowDestructive(
              key: const Key('settings-delete-all-row'),
              title: 'settings.delete_all_title'.tr(),
              onTap: onDeleteAllTap,
            ),
          ],
        ),
      ],
    );
  }
}

/// Privacy card with ice badge and shield-check icon.
class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      radius: AppRadius.hero,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: AppSize.iconButton,
            height: AppSize.iconButton,
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            child: Center(
              child: AppIcon(
                icon: HugeIconsStrokeRounded.strokeRoundedShieldCheck,
                size: 20,
                color: AppColors.info,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'settings.privacy_title'.tr(),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'settings.privacy_body'.tr(),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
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

/// Settings group with section label and card container.
class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSectionLabel(title, padding: AppSectionLabel.aboveCard),
        AppCard(
          radius: AppRadius.group,
          padding: null,
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// Settings row with a switch on the right.
class _SettingsRowWithSwitch extends StatelessWidget {
  const _SettingsRowWithSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.labelMedium),
                ],
              ),
            ),
            Switch(
              key: const Key('settings-reminders-switch'),
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Settings row that navigates on tap (with chevron).
class _SettingsRowNavigate extends StatelessWidget {
  const _SettingsRowNavigate({
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    required this.onTap,
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: subtitle != null
            ? const BoxConstraints(minHeight: 64)
            : const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: textTheme.labelMedium),
                    ],
                  ],
                ),
              ),
              if (value != null) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  flex: 2,
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: DefaultTextStyle.merge(
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      child: trailing!,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xxs),
              const AppIcon(
                icon: HugeIconsStrokeRounded.strokeRoundedChevronRight,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Settings row for destructive action (delete all).
class _SettingsRowDestructive extends StatelessWidget {
  const _SettingsRowDestructive({
    required this.title,
    required this.onTap,
    super.key,
  });

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.destructive,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Storage summary row with stats and ice progress bar.
class _StorageRow extends StatelessWidget {
  const _StorageRow({required this.stats});

  final StorageStats? stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final habits = stats?.habitCount ?? 0;
    final checkins = stats?.completionCount ?? 0;
    final journal = stats?.journalCount ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Flexible(
                child: Text(
                  'settings.storage_summary_title'.tr(),
                  style: textTheme.bodyLarge,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'settings.storage_summary'.tr(
                    namedArgs: <String, String>{
                      'habits': '$habits',
                      'checkins': '$checkins',
                      'journal': '$journal',
                    },
                  ),
                  textAlign: TextAlign.end,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontFeatures: AppFonts.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              height: 6,
              width: double.infinity,
              color: AppColors.track,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                // ponytail: share of a nominal 50 MB budget; the app has no
                // real quota, the bar only gives the size a sense of scale.
                widthFactor: ((stats?.bytes ?? 0) / (50 * 1024 * 1024)).clamp(
                  0.02,
                  1.0,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.info,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.flagAsset,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String? flagAsset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surfaceLevel2 : AppColors.surfaceLevel1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.borderSubtle,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: <Widget>[
              SizedBox.square(
                dimension: 32,
                child: flagAsset == null
                    ? const AppIcon(
                        icon: HugeIconsStrokeRounded.strokeRoundedLanguages,
                        color: AppColors.textSecondary,
                      )
                    : Image.asset(flagAsset!, fit: BoxFit.cover),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (selected)
                const AppIcon(
                  icon: HugeIconsStrokeRounded.strokeRoundedCircleCheck,
                  color: AppColors.primary,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
