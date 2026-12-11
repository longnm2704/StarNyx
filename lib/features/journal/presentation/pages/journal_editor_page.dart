import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:starnyx/app/confirm_discard.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/journal_entry.dart';
import 'package:starnyx/domain/usecases/save_journal_entry_use_case.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_bloc.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_event.dart';
import 'package:starnyx/features/journal/presentation/bloc/journal_state.dart';
import 'package:starnyx/features/journal/presentation/widgets/journal_metadata.dart';

/// Full-screen journal editor.
///
/// Create mode ([entry] is null) edits the shared draft of [JournalBloc] and
/// saves it as a new entry for today. Edit mode updates [entry] in place,
/// keeping its `id` and `createdAt`. Pops with `true` once saved.
///
/// Below the text sit the optional metadata inputs: mood, energy (1–5), sleep
/// duration and tags. Tapping a selected mood or energy dot clears it.
class JournalEditorPage extends StatefulWidget {
  const JournalEditorPage({
    this.entry,
    this.date,
    this.habit,
    this.hint,
    super.key,
  });

  final JournalEntry? entry;

  /// Shown in the context line (sign glyph and title) when known.
  final StarNyx? habit;

  /// Day a new entry is saved for (create mode); null means today.
  final DateTime? date;

  /// Placeholder shown instead of the default hint (a writing prompt).
  final String? hint;

  /// Pushes the editor on top of the current route, sharing [bloc].
  static Future<bool?> open(
    BuildContext context, {
    required JournalBloc bloc,
    JournalEntry? entry,
    DateTime? date,
    StarNyx? habit,
    String? hint,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider<JournalBloc>.value(
          value: bloc,
          child: JournalEditorPage(
            entry: entry,
            date: date,
            habit: habit,
            hint: hint,
          ),
        ),
      ),
    );
  }

  @override
  State<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<JournalEditorPage> {
  late final TextEditingController _controller;
  final TextEditingController _tagController = TextEditingController();
  late JournalMood? _mood = widget.entry?.mood;
  late int? _energy = widget.entry?.energy;
  late int? _sleepMinutes = widget.entry?.sleepMinutes;
  late List<String> _tags = widget.entry?.tags ?? const <String>[];

  bool get _isEdit => widget.entry != null;

  /// Edits that leaving would lose. Create mode keeps its text in the shared
  /// draft, so only the metadata counts there.
  bool get _hasUnsavedEdits {
    final entry = widget.entry;
    if (entry == null) {
      return _mood != null ||
          _energy != null ||
          _sleepMinutes != null ||
          _tags.isNotEmpty;
    }
    return _controller.text != entry.content ||
        _mood != entry.mood ||
        _energy != entry.energy ||
        _sleepMinutes != entry.sleepMinutes ||
        !listEquals(_tags, entry.tags);
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text:
          widget.entry?.content ??
          context.read<JournalBloc>().state.draftContent,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _tagController.dispose();
    super.dispose();
  }

  // Adds the typed tag; invalid input (too many/too long) is left in the field.
  void _addTag(String value) {
    try {
      final tags = SaveJournalEntryUseCase.normalizeTags(<String>[
        ..._tags,
        value,
      ]);
      setState(() => _tags = tags);
      _tagController.clear();
    } on FormatException {
      // Field limits make this unreachable in practice.
    }
  }

  Future<void> _pickSleep() async {
    // CupertinoTimerPicker needs a value on its 5-minute grid.
    var minutes = ((_sleepMinutes ?? 7 * 60) ~/ 5) * 5;
    final picked = await showAppSheet<int>(
      context: context,
      title: 'journal.sleep_title'.tr(),
      doneLabel: 'journal.sleep_done'.tr(),
      doneKey: const Key('journal-sleep-done'),
      onDone: () => minutes,
      child: SizedBox(
        height: 216,
        child: CupertinoTimerPicker(
          mode: CupertinoTimerPickerMode.hm,
          minuteInterval: 5,
          initialTimerDuration: Duration(minutes: minutes),
          onTimerDurationChanged: (value) => minutes = value.inMinutes,
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _sleepMinutes = picked);
  }

  AsyncStatus _status(JournalState state) =>
      _isEdit ? state.updateStatus : state.saveStatus;

  /// Sentence start for the picked mood, offered while the note is empty.
  String? get _moodSuggestion =>
      _mood == null || _controller.text.trim().isNotEmpty
      ? null
      : 'journal.mood_suggestion_${_mood!.name}'.tr();

  void _useMoodSuggestion(String suggestion) {
    _controller.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
    _onChanged(suggestion);
  }

  void _onChanged(String value) {
    // Create mode shares the inline input bar's draft.
    if (!_isEdit) context.read<JournalBloc>().add(JournalDraftChanged(value));
    setState(() {});
  }

  void _onSavePressed() {
    final bloc = context.read<JournalBloc>();
    final entry = widget.entry;
    // A tag still in the field is saved too.
    final tags = <String>[..._tags, _tagController.text];
    if (entry == null) {
      bloc.add(
        JournalSaveRequested(
          date: widget.date,
          mood: _mood,
          energy: _energy,
          sleepMinutes: _sleepMinutes,
          tags: tags,
        ),
      );
    } else {
      bloc.add(
        JournalEntryUpdated(
          entry,
          content: _controller.text,
          mood: _mood,
          energy: _energy,
          sleepMinutes: _sleepMinutes,
          tags: tags,
        ),
      );
    }
  }

  void _onStateChanged(BuildContext context, JournalState state) {
    final status = _status(state);
    if (status == AsyncStatus.success) {
      Navigator.of(context).pop(true);
    } else if (_isEdit && status == AsyncStatus.failure) {
      // Create-mode failures are reported by JournalPage's listener.
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('journal.save_general_error'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = widget.entry?.createdAt ?? widget.date ?? DateTime.now();

    return BlocListener<JournalBloc, JournalState>(
      listenWhen: (previous, current) =>
          previous.feedbackCount != current.feedbackCount,
      listener: _onStateChanged,
      child: DiscardChangesScope(
        dirty: _hasUnsavedEdits,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                Padding(
                  // Same 56px band the Material app bar used to take.
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal,
                    vertical: AppSpacing.xxs,
                  ),
                  child: AppPageHeader(
                    title:
                        (_isEdit
                                ? 'journal.editor_edit_title'
                                : 'journal.editor_new_title')
                            .tr(),
                    centerTitle: true,
                    backIcon: HugeIconsStrokeRounded.strokeRoundedCancel01,
                    backKey: const Key('journal-editor-close'),
                    backTooltip: 'journal.editor_close'.tr(),
                    onBack: () => Navigator.of(context).maybePop(),
                    trailing: BlocBuilder<JournalBloc, JournalState>(
                      builder: (context, state) {
                        final busy = _status(state) == AsyncStatus.inProgress;
                        final enabled =
                            !busy &&
                            _controller.text.trim().isNotEmpty &&
                            (_isEdit || state.hasStarnyx);
                        return TextButton(
                          key: const Key('journal-editor-save'),
                          onPressed: enabled ? _onSavePressed : null,
                          style: TextButton.styleFrom(
                            backgroundColor: context.accent,
                            foregroundColor: AppColors.onPrimary,
                            disabledBackgroundColor: AppColors.track,
                            disabledForegroundColor: AppColors.textDisabled,
                            minimumSize: const Size(0, AppSize.iconButton),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.pageHorizontal,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: Text('journal.editor_save'.tr()),
                        );
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.xs,
                      AppSpacing.pageHorizontal,
                      AppSpacing.xl,
                    ),
                    children: <Widget>[
                      _ContextLine(habit: widget.habit, date: date),
                      const SizedBox(height: AppSpacing.md),
                      // ponytail: text first, metadata after; the list scrolls instead
                      // of an expanding field so the inputs fit small screens.
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 150),
                        child: TextField(
                          key: const Key('journal-editor-input'),
                          controller: _controller,
                          onChanged: _onChanged,
                          autofocus: true,
                          minLines: 3,
                          maxLines: null,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          inputFormatters: <TextInputFormatter>[
                            LengthLimitingTextInputFormatter(4000),
                          ],
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            height: 1.4,
                          ),
                          decoration: InputDecoration(
                            hintText: _moodSuggestion != null
                                ? '${_moodSuggestion!.trimRight()}…'
                                : widget.hint ?? 'journal.editor_hint'.tr(),
                            hintStyle: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                              color: AppColors.textTertiary,
                            ),
                            filled: false,
                            constraints: null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_moodSuggestion case final suggestion?)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const Key('journal-mood-suggestion-use'),
                            // Flush with the text above.
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () => _useMoodSuggestion(suggestion),
                            icon: const AppIcon(
                              icon: HugeIconsStrokeRounded
                                  .strokeRoundedArrowTurnBackward,
                              size: 16,
                            ),
                            label: Text('journal.mood_suggestion_use'.tr()),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLevel1,
                          borderRadius: BorderRadius.circular(AppRadius.hero),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _MetaSection(
                              title: 'journal.mood_title'.tr(),
                              child: _MoodGrid(
                                selected: _mood,
                                onChanged: (mood) =>
                                    setState(() => _mood = mood),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.roomy),
                            _MetaSection(
                              title: 'journal.energy_title'.tr(),
                              child: _EnergyBar(
                                value: _energy,
                                onChanged: (level) =>
                                    setState(() => _energy = level),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.roomy),
                            _MetaButton(
                              key: const Key('journal-sleep-button'),
                              onTap: _pickSleep,
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      'journal.sleep_title'.tr(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    _sleepMinutes == null
                                        ? 'journal.sleep_empty'.tr()
                                        : formatSleepMinutes(_sleepMinutes!),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontFeatures: AppFonts.tabularFigures,
                                    ),
                                  ),
                                  if (_sleepMinutes != null)
                                    GestureDetector(
                                      key: const Key('journal-sleep-clear'),
                                      onTap: () =>
                                          setState(() => _sleepMinutes = null),
                                      child: Semantics(
                                        button: true,
                                        label: 'journal.sleep_clear'.tr(),
                                        child: const Padding(
                                          padding: EdgeInsets.only(
                                            left: AppSpacing.xs,
                                          ),
                                          child: AppIcon(
                                            icon: HugeIconsStrokeRounded
                                                .strokeRoundedCancel01,
                                            size: 16,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (_tags.isNotEmpty) ...<Widget>[
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: <Widget>[
                                  for (final tag in _tags)
                                    InputChip(
                                      label: Text('#$tag'),
                                      labelStyle: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: AppColors.textPrimary,
                                          ),
                                      deleteButtonTooltipMessage:
                                          'journal.tag_remove_semantics'.tr(
                                            args: <String>[tag],
                                          ),
                                      onDeleted: () => setState(
                                        () => _tags = <String>[
                                          for (final t in _tags)
                                            if (t != tag) t,
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            if (_tags.length < JournalEntry.maxTags)
                              _MetaButton(
                                dashed: true,
                                child: TextField(
                                  key: const Key('journal-tag-input'),
                                  controller: _tagController,
                                  onSubmitted: _addTag,
                                  textInputAction: TextInputAction.done,
                                  inputFormatters: <TextInputFormatter>[
                                    LengthLimitingTextInputFormatter(
                                      JournalEntry.maxTagLength,
                                    ),
                                  ],
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: '+ ${'journal.tags_title'.tr()}',
                                    filled: false,
                                    isDense: true,
                                    constraints: const BoxConstraints(),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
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

/// Overline title + content.
class _MetaSection extends StatelessWidget {
  const _MetaSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSectionLabel(title),
        const SizedBox(height: AppSpacing.cozy),
        child,
      ],
    );
  }
}

/// `{sign glyph} {habit} · {weekday, dd/MM}` above the editor field.
class _ContextLine extends StatelessWidget {
  const _ContextLine({required this.habit, required this.date});

  final StarNyx? habit;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final habit = this.habit;
    final style = Theme.of(context).textTheme.bodySmall;
    final day = DateFormat(
      'EEEE, dd/MM',
      context.locale.toLanguageTag(),
    ).format(date);
    return Row(
      children: <Widget>[
        if (habit != null) ...<Widget>[
          AppGlyph(
            icon: HabitSymbols.iconFor(habit.icon),
            color: starnyxColorFromHex(habit.color),
            size: 14,
            strokeWidth: 2.2,
            glow: 3,
          ),
          const SizedBox(width: AppSpacing.snug),
        ],
        Expanded(
          child: Text(
            habit == null ? day : '${habit.title} · $day',
            key: const Key('journal-editor-context'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// 2×2 mood buttons; tapping the selected mood clears it.
class _MoodGrid extends StatelessWidget {
  const _MoodGrid({required this.selected, required this.onChanged});

  final JournalMood? selected;
  final ValueChanged<JournalMood?> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget button(JournalMood mood) {
      final isSelected = mood == selected;
      return Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? context.accentSoft : AppColors.surfaceLevel2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.tile),
            side: isSelected
                ? BorderSide(color: context.accent)
                : BorderSide.none,
          ),
          child: InkWell(
            key: Key('journal-mood-${mood.name}'),
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            onTap: () => onChanged(isSelected ? null : mood),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.iconButton),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  child: Text(
                    mood.label,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: isSelected
                          ? context.accent
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    const moods = JournalMood.values;
    return Column(
      children: <Widget>[
        for (var row = 0; row < moods.length; row += 2) ...<Widget>[
          if (row > 0) const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              Expanded(child: button(moods[row])),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: row + 1 < moods.length
                    ? button(moods[row + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Five 44px segments; the ones up to [value] are gold with rising opacity.
class _EnergyBar extends StatelessWidget {
  const _EnergyBar({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    const levels = JournalEntry.maxEnergy - JournalEntry.minEnergy + 1;
    return Row(
      children: <Widget>[
        for (
          var level = JournalEntry.minEnergy;
          level <= JournalEntry.maxEnergy;
          level++
        ) ...<Widget>[
          if (level > JournalEntry.minEnergy)
            const SizedBox(width: AppSpacing.snug),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == level,
              label: 'journal.energy_level_semantics'.tr(
                args: <String>['$level'],
              ),
              child: GestureDetector(
                key: Key('journal-energy-$level'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(value == level ? null : level),
                child: Container(
                  height: AppSize.iconButton,
                  decoration: BoxDecoration(
                    color: (value ?? 0) >= level
                        ? context.accent.withValues(
                            alpha:
                                0.48 +
                                0.52 *
                                    (level - JournalEntry.minEnergy) /
                                    (levels - 1),
                          )
                        : AppColors.track,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 48px `surfaceLevel2` button (sleep) or dashed field (tags).
class _MetaButton extends StatelessWidget {
  const _MetaButton({
    required this.child,
    super.key,
    this.onTap,
    this.dashed = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.tile);
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Align(
          alignment: dashed ? Alignment.center : Alignment.centerLeft,
          child: child,
        ),
      ),
    );
    if (dashed) {
      return CustomPaint(
        painter: _DashedRRectPainter(radius: AppRadius.tile),
        child: body,
      );
    }
    // Design: transparent fill, 1px border.
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(borderRadius: radius, onTap: onTap, child: body),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) => old.radius != radius;
}
