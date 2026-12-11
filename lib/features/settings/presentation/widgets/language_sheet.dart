import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

// Language names stay in their own language so users can always find theirs.
const languageOptions = <String, ({String name, String flag})>{
  'vi': (name: 'Tiếng Việt', flag: 'assets/icons/vn.png'),
  'en': (name: 'English', flag: 'assets/icons/us.png'),
  'ja': (name: '日本語', flag: 'assets/icons/jp.png'),
};

/// Language picker sheet (STX-N028). Tapping a tile only selects it: the
/// preview card, header and CTA show the *selected* language (read straight
/// from its translation file) and the CTA applies it through [onApply].
/// Dismissing the sheet applies nothing.
Future<void> showLanguageSheet(
  BuildContext context, {
  required StarNyx? habit,
  required int streak,
  required List<bool> recentLit,
  required Future<void> Function(Locale locale) onApply,
}) {
  return showAppCustomSheet<void>(
    context: context,
    key: const Key('settings-language-picker'),
    useRootNavigator: true,
    fill: const Color(0xFF0D1229),
    radius: 32,
    scrim: 0.62,
    glow: AppColors.primary,
    builder: (_) => LanguageSheet(
      current: context.locale,
      locales: <Locale>[
        for (final code in languageOptions.keys)
          for (final locale in context.supportedLocales)
            if (locale.languageCode == code) locale,
      ],
      habit: habit,
      streak: streak,
      recentLit: recentLit,
      onApply: onApply,
    ),
  );
}

/// One translation file, read without touching the app locale.
class _Strings {
  _Strings(this._map);

  final Map<String, dynamic> _map;

  String get(String key, {Map<String, String> args = const {}, int? count}) {
    Object? node = _map;
    for (final part in key.split('.')) {
      node = node is Map ? node[part] : null;
    }
    if (node is Map) node = node[count == 1 ? 'one' : 'other'];
    var text = node is String ? node : key;
    if (count != null) text = text.replaceAll('{}', '$count');
    args.forEach((name, value) => text = text.replaceAll('{$name}', value));
    return text;
  }
}

class LanguageSheet extends StatefulWidget {
  const LanguageSheet({
    required this.current,
    required this.locales,
    required this.habit,
    required this.streak,
    required this.recentLit,
    required this.onApply,
    super.key,
  });

  final Locale current;
  final List<Locale> locales;
  final StarNyx? habit;
  final int streak;
  final List<bool> recentLit;
  final Future<void> Function(Locale locale) onApply;

  @override
  State<LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<LanguageSheet> {
  final Map<String, _Strings> _strings = <String, _Strings>{};
  late String _selected = widget.current.languageCode;

  @override
  void initState() {
    super.initState();
    for (final locale in widget.locales) {
      final code = locale.languageCode;
      rootBundle.loadString('assets/translations/$code.json').then((raw) {
        if (mounted) {
          setState(
            () => _strings[code] = _Strings(
              jsonDecode(raw) as Map<String, dynamic>,
            ),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = _strings[_selected];
    final locale = Locale(_selected);
    final isCurrent = _selected == widget.current.languageCode;
    final name = languageOptions[_selected]?.name ?? _selected;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget cta = const SizedBox(height: AppSize.cta);
    Widget header = const SizedBox(height: 56);
    Widget preview = const SizedBox(height: 180);
    if (strings != null) {
      header = _Header(strings: strings, locale: locale);
      preview = _PreviewCard(
        strings: strings,
        locale: locale,
        habit: widget.habit,
        streak: widget.streak,
        recentLit: widget.recentLit,
      );
      cta = AppPrimaryButton(
        key: const Key('language-apply'),
        variant: isCurrent
            ? AppPrimaryButtonVariant.dark
            : AppPrimaryButtonVariant.primary,
        foregroundColor: isCurrent ? AppColors.textSecondary : null,
        label: strings.get(
          isCurrent ? 'settings.language_in_use' : 'settings.language_use',
          args: <String, String>{'name': name},
        ),
        onPressed: () {
          Navigator.of(context, rootNavigator: true).pop();
          if (!isCurrent) widget.onApply(locale);
        },
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : AppDurations.fast,
          child: KeyedSubtree(
            key: ValueKey('header-$_selected'),
            child: header,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          container: true,
          label: 'settings.language_preview'.tr(),
          child: ExcludeSemantics(
            child: AnimatedSwitcher(
              duration: reduceMotion ? Duration.zero : AppDurations.fast,
              child: KeyedSubtree(
                key: ValueKey('preview-$_selected'),
                child: preview,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          container: true,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final l in widget.locales) ...<Widget>[
                  if (l != widget.locales.first)
                    const SizedBox(width: AppSpacing.cozy),
                  Expanded(
                    child: _LanguageTile(
                      code: l.languageCode,
                      selected: l.languageCode == _selected,
                      current: l.languageCode == widget.current.languageCode,
                      onTap: () => setState(() => _selected = l.languageCode),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        cta,
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.strings, required this.locale});

  final _Strings strings;
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        Text(
          strings.get('settings.language_label'),
          locale: locale,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(
            fontFamily: AppFonts.headline,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          strings.get('settings.language_sheet_subtitle'),
          locale: locale,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.strings,
    required this.locale,
    required this.habit,
    required this.streak,
    required this.recentLit,
  });

  final _Strings strings;
  final Locale locale;
  final StarNyx? habit;
  final int streak;
  final List<bool> recentLit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final habit = this.habit;
    // No habits yet: a sample one, in each language.
    final title = habit?.title ?? strings.get('settings.language_sample_habit');
    final signKey = habit?.icon ?? 'pisces';
    final color = habit == null
        ? AppColors.primary
        : starnyxColorFromHex(habit.color);
    final days = habit == null
        ? const <bool>[true, true, false, true, true, true, true]
        : recentLit;
    final signName = HabitSymbols.isZodiac(signKey)
        ? strings.get('starnyx_form.zodiac.$signKey')
        : title;
    final streakText = strings.get(
      'habits.streak',
      count: habit == null ? 12 : streak,
    );
    final icon = HabitSymbols.iconFor(signKey);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.comfy),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.hero),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.get('settings.language_preview').toUpperCase(),
            locale: locale,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.cozy),
            decoration: BoxDecoration(
              color: const Color(0x12B4BEFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLevel2,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Center(
                    child: AppIcon(
                      icon: HugeIconsStrokeRounded.strokeRoundedSparkles,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.cozy),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'StarNyx',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            habit?.reminderTime ?? '07:00',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        strings.get(
                          'home.reminder_body',
                          args: <String, String>{'title': title},
                        ),
                        locale: locale,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Center(
                  child: AppGlyph(icon: icon, color: color, size: 20),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      locale: locale,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontFamily: AppFonts.headline,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$signName · $streakText',
                      locale: locale,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              for (var i = 0; i < days.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AppSpacing.snug),
                AppGlyph(
                  icon: icon,
                  color: days[i] ? color : AppColors.dotMissed,
                  size: 10,
                  glow: days[i] ? 4 : 0,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Not interactive: it only shows what the button will say.
          IgnorePointer(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AppGlyph(icon: icon, color: AppColors.onPrimary, size: 18),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      strings.get('home.checkin_light_today'),
                      locale: locale,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 14,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.code,
    required this.selected,
    required this.current,
    required this.onTap,
  });

  final String code;
  final bool selected;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final option = languageOptions[code];
    final name = option?.name ?? code;
    final flag = ClipOval(
      child: option == null
          ? const SizedBox.square(dimension: 40)
          // The PNGs keep the disc in the middle 60% of a transparent canvas;
          // scale it up so the flag fills the 40px circle (and its ring).
          : SizedBox.square(
              dimension: 40,
              child: Transform.scale(
                scale: 512 / 308,
                child: Image.asset(option.flag, fit: BoxFit.cover),
              ),
            ),
    );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      label: '$name ${code.toUpperCase()}',
      child: ExcludeSemantics(
        child: GestureDetector(
          key: Key('language-tile-$code'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.comfy,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              // Opaque: a translucent fill would show the box shadow through.
              color: selected
                  ? Color.alphaBlend(
                      AppColors.primary.withValues(alpha: 0.10),
                      const Color(0xFF11173A),
                    )
                  : const Color(0xFF11173A),
              borderRadius: BorderRadius.circular(AppRadius.group),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: 1.5,
              ),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        offset: const Offset(0, 10),
                        blurRadius: 30,
                        spreadRadius: -14,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                selected
                    ? Container(
                        padding: const EdgeInsets.all(AppSpacing.micro),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                        ),
                        child: flag,
                      )
                    : Padding(
                        padding: const EdgeInsets.all(AppSpacing.xxs),
                        child: flag,
                      ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  locale: Locale(code),
                  style: textTheme.titleSmall?.copyWith(
                    fontFamily: AppFonts.headline,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${current ? '● ' : ''}${code.toUpperCase()}',
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
