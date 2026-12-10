import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:starnyx/app/confirm_discard.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/date_utils.dart' as core_date_utils;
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
  const JournalEditorPage({this.entry, this.date, super.key});

  final JournalEntry? entry;

  /// Day a new entry is saved for (create mode); null means today.
  final DateTime? date;

  /// Pushes the editor on top of the current route, sharing [bloc].
  static Future<bool?> open(
    BuildContext context, {
    required JournalBloc bloc,
    JournalEntry? entry,
    DateTime? date,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider<JournalBloc>.value(
          value: bloc,
          child: JournalEditorPage(entry: entry, date: date),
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
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xxs,
                    AppSpacing.xxs,
                    AppSpacing.pageHorizontal,
                    AppSpacing.xxs,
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
                      Text(
                        core_date_utils.DateUtils.formatShortDateTime(
                          date,
                          context.locale.toLanguageTag(),
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontFamily: AppFonts.body,
                          fontFeatures: AppFonts.tabularFigures,
                          letterSpacing: 0.6,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      // ponytail: text first, metadata after; the list scrolls instead
                      // of an expanding field so the inputs fit small screens.
                      TextField(
                        key: const Key('journal-editor-input'),
                        controller: _controller,
                        onChanged: _onChanged,
                        autofocus: true,
                        minLines: 8,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        inputFormatters: <TextInputFormatter>[
                          LengthLimitingTextInputFormatter(4000),
                        ],
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontFamily: AppFonts.body,
                          height: 1.6,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'journal.today_hint'.tr(),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _MetaSection(
                        title: 'journal.mood_title'.tr(),
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            for (final mood in JournalMood.values)
                              ChoiceChip(
                                key: Key('journal-mood-${mood.name}'),
                                selected: _mood == mood,
                                avatar: AppIcon(
                                  icon: mood.icon,
                                  size: 16,
                                  color: mood.color,
                                ),
                                label: Text(mood.label),
                                labelStyle: theme.textTheme.labelMedium
                                    ?.copyWith(
                                      color: _mood == mood
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                    ),
                                side: BorderSide(
                                  color: _mood == mood
                                      ? mood.color
                                      : AppColors.borderSubtle,
                                ),
                                onSelected: (selected) => setState(
                                  () => _mood = selected ? mood : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _MetaSection(
                        title: 'journal.energy_title'.tr(),
                        child: Row(
                          children: <Widget>[
                            for (
                              var level = JournalEntry.minEnergy;
                              level <= JournalEntry.maxEnergy;
                              level++
                            )
                              Semantics(
                                button: true,
                                selected: _energy == level,
                                label: 'journal.energy_level_semantics'.tr(
                                  args: <String>['$level'],
                                ),
                                child: InkResponse(
                                  key: Key('journal-energy-$level'),
                                  radius: 22,
                                  onTap: () => setState(
                                    () => _energy = _energy == level
                                        ? null
                                        : level,
                                  ),
                                  child: SizedBox.square(
                                    dimension: 44,
                                    child: Center(
                                      child: Container(
                                        width: 14,
                                        height: 14,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: (_energy ?? 0) >= level
                                              ? AppColors.primary
                                              : AppColors.track,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _MetaSection(
                        title: 'journal.sleep_title'.tr(),
                        child: Row(
                          children: <Widget>[
                            ActionChip(
                              key: const Key('journal-sleep-button'),
                              avatar: const AppIcon(
                                icon:
                                    HugeIconsStrokeRounded.strokeRoundedMoon02,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                _sleepMinutes == null
                                    ? 'journal.sleep_empty'.tr()
                                    : formatSleepMinutes(_sleepMinutes!),
                              ),
                              labelStyle: theme.textTheme.labelMedium?.copyWith(
                                fontFamily: AppFonts.body,
                                fontFeatures: AppFonts.tabularFigures,
                                color: AppColors.textPrimary,
                              ),
                              onPressed: _pickSleep,
                            ),
                            if (_sleepMinutes != null)
                              IconButton(
                                key: const Key('journal-sleep-clear'),
                                tooltip: 'journal.sleep_clear'.tr(),
                                onPressed: () =>
                                    setState(() => _sleepMinutes = null),
                                icon: const AppIcon(
                                  icon: HugeIconsStrokeRounded
                                      .strokeRoundedCancel01,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _MetaSection(
                        title: 'journal.tags_title'.tr(),
                        child: Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            for (final tag in _tags)
                              InputChip(
                                label: Text('#$tag'),
                                labelStyle: theme.textTheme.labelMedium
                                    ?.copyWith(
                                      fontFamily: AppFonts.body,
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
                            if (_tags.length < JournalEntry.maxTags)
                              SizedBox(
                                width: 160,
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
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'journal.tags_hint'.tr(),
                                    isDense: true,
                                    // Chip height, so the field reads as one more pill.
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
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

/// Overline title + content, spaced like the rest of the editor.
class _MetaSection extends StatelessWidget {
  const _MetaSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSectionLabel(title),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}
