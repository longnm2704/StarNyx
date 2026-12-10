import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/app/router/app_routes.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/date_utils.dart' as core_date_utils;
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/features/habits/presentation/pages/habit_list_page.dart';
import 'package:starnyx/features/home/presentation/pages/home_page.dart';
import 'package:starnyx/features/journal/presentation/pages/journal_page.dart';
import 'package:starnyx/features/overview/presentation/pages/overview_page.dart';
import 'package:starnyx/features/settings/presentation/pages/settings_page.dart';
import 'package:starnyx/features/starnyx_form/presentation/pages/starnyx_form_page.dart';

/// Stable ids for the four primary destinations hosted by [AppShell].
enum AppShellTab { sky, overview, journal, settings }

extension AppShellTabX on AppShellTab {
  String get labelKey {
    return switch (this) {
      AppShellTab.sky => 'nav.sky',
      AppShellTab.overview => 'nav.overview',
      AppShellTab.journal => 'nav.journal',
      AppShellTab.settings => 'nav.settings',
    };
  }

  List<List<dynamic>> get icon {
    return switch (this) {
      AppShellTab.sky => HugeIconsStrokeRounded.strokeRoundedSparkles,
      AppShellTab.overview => HugeIconsStrokeRounded.strokeRoundedChartBarLine,
      AppShellTab.journal => HugeIconsStrokeRounded.strokeRoundedNote01,
      AppShellTab.settings => HugeIconsStrokeRounded.strokeRoundedSettings01,
    };
  }
}

/// Root navigation shell.
///
/// Every top-level tab is kept alive in an [IndexedStack] so scroll offsets,
/// in-progress check-ins, and search state survive tab switches. Tab taps
/// update local state instead of pushing routes; deep links choose the initial
/// tab via [initialTab]. System back on any tab other than Sky returns to
/// Sky, matching the platform habit of backing out of a secondary section
/// before leaving the app.
class AppShell extends StatefulWidget {
  const AppShell({
    this.initialTab = AppShellTab.sky,
    this.initialAccentColor,
    this.tabs,
    this.onDataReplaced,
    super.key,
  });

  final AppShellTab initialTab;
  final Color? initialAccentColor;

  /// Fires after an import or delete-all from Settings, once the shell has
  /// reloaded Habits. The app root uses it to re-check onboarding.
  final VoidCallback? onDataReplaced;

  /// Optional injected tab children (indexed by [AppShellTab]). Used by tests
  /// and by future feature modules that want to compose the shell themselves.
  final List<Widget>? tabs;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  late int _index = widget.initialTab.index;
  int _homeReloadToken = 0;
  int _overviewReloadToken = 0;
  int _journalReloadToken = 0;
  int _settingsReloadToken = 0;
  DateTime _today = core_date_utils.DateUtils.nowDate();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // "Today" must roll over when the app comes back after midnight. Home moves
  // its selection to the new day if it was on the old one (see HomeBloc).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final today = core_date_utils.DateUtils.nowDate();
    if (core_date_utils.DateUtils.isSameDate(today, _today)) return;
    setState(() {
      _today = today;
      _homeReloadToken++;
      _overviewReloadToken++;
    });
  }

  void _selectIndex(int index) {
    if (index == _index) {
      return;
    }
    setState(() {
      _index = index;
      // Habits, check-ins, or the active habit may have changed on another tab
      // (habit list opened from Journal, habit created from Overview...).
      if (index == AppShellTab.sky.index) _homeReloadToken++;
      if (index == AppShellTab.overview.index) _overviewReloadToken++;
      if (index == AppShellTab.journal.index) _journalReloadToken++;
      if (index == AppShellTab.settings.index) _settingsReloadToken++;
    });
  }

  /// Habit list for every tab (Home search icon, Journal header). Its exit
  /// actions switch tabs here so they work wherever the list was opened.
  Future<void> _openHabitList() async {
    if (!context.isTopRoute) return;
    final action = await Navigator.of(
      context,
    ).pushNamed<HabitListExitAction>(AppRoutes.habitList);
    if (!mounted) return;
    // Select, edit, create, delete or reorder may have happened in the list.
    setState(() {
      _homeReloadToken++;
      _overviewReloadToken++;
      _journalReloadToken++;
    });
    switch (action) {
      case HabitListExitAction.settingsRequested:
        _selectIndex(AppShellTab.settings.index);
      case HabitListExitAction.journalRequested:
        _selectIndex(AppShellTab.journal.index);
      case null:
        break;
    }
  }

  Future<void> _openCreateHabit() async {
    if (!context.isTopRoute) return;
    final result = await StarnyxFormPage.open(context);
    if (!mounted || result == null || !result.hasChanges) {
      return;
    }
    setState(() {
      _homeReloadToken++;
    });
  }

  List<Widget> _buildTabs() {
    final injected = widget.tabs;
    if (injected != null) {
      assert(injected.length == AppShellTab.values.length);
      return injected;
    }

    return <Widget>[
      HomePage(
        initialAccentColor: widget.initialAccentColor,
        reloadToken: _homeReloadToken,
        onCreatePressed: _openCreateHabit,
        onSettingsPressed: () => _selectIndex(AppShellTab.settings.index),
        onHabitListPressed: _openHabitList,
      ),
      OverviewPage(
        key: const ValueKey<String>('overview-tab'),
        reloadToken: _overviewReloadToken,
        onProfilePressed: () => _selectIndex(AppShellTab.settings.index),
      ),
      JournalPage(
        key: const ValueKey<String>('journal-tab'),
        reloadToken: _journalReloadToken,
        onHabitListPressed: _openHabitList,
      ),
      SettingsPage(
        key: const ValueKey<String>('settings-tab'),
        reloadToken: _settingsReloadToken,
        // Import or delete-all replaced everything: show the fresh Sky tab.
        onDataReplaced: () {
          setState(() {
            _homeReloadToken++;
            _index = AppShellTab.sky.index;
          });
          widget.onDataReplaced?.call();
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == AppShellTab.sky.index,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && _index != AppShellTab.sky.index) {
          _selectIndex(AppShellTab.sky.index);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        // Content scrolls under the floating bar (pages add navBarClearance).
        extendBody: true,
        body: Stack(
          children: <Widget>[
            IndexedStack(index: _index, children: _buildTabs()),
            // 132px fade gradient behind the nav bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Container(
                  height: 132,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Colors.transparent,
                        Color(0x9E070A17), // #070A17 at 62%
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: AppShellBottomNavBar(
          currentIndex: _index,
          onDestinationSelected: _selectIndex,
        ),
      ),
    );
  }
}

/// Floating pill bottom navigation (STX-N006): 68px bar, 16px from the sides
/// and 24px above the safe area, `navBar` fill with a 20px blur, 1px border.
/// The active tab is a 52px gold-soft pill with the icon and its label and a
/// glowing 20×2 indicator on top; the others are 52px icon circles with a
/// semantics label. The pill width animates (250 ms, off with reduced motion).
class AppShellBottomNavBar extends StatelessWidget {
  const AppShellBottomNavBar({
    required this.currentIndex,
    required this.onDestinationSelected,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const double barHeight = 68;
  static const double barRadius = 34;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final radius = BorderRadius.circular(barRadius);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0xE6000000), // rgba(0,0,0,0.9)
                offset: Offset(0, 20),
                blurRadius: 40,
                spreadRadius: -14,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                height: barHeight,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.navBar,
                  borderRadius: radius,
                  border: Border.all(color: AppColors.border),
                ),
                // 1px inner top highlight.
                foregroundDecoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: <double>[0, 0.03, 0.03],
                    colors: <Color>[
                      Color(0x0FFFFFFF),
                      Color(0x0FFFFFFF),
                      Color(0x00FFFFFF),
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    for (final tab in AppShellTab.values)
                      if (tab.index == currentIndex)
                        Flexible(
                          child: _ActiveDestination(
                            tab: tab,
                            reduceMotion: reduceMotion,
                            onTap: () => onDestinationSelected(tab.index),
                          ),
                        )
                      else
                        _InactiveDestination(
                          tab: tab,
                          onTap: () => onDestinationSelected(tab.index),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveDestination extends StatelessWidget {
  const _ActiveDestination({
    required this.tab,
    required this.reduceMotion,
    required this.onTap,
  });

  final AppShellTab tab;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = tab.labelKey.tr();
    return Semantics(
      selected: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: AnimatedSize(
        duration: reduceMotion ? Duration.zero : AppDurations.medium,
        curve: Curves.easeOutCubic,
        child: Material(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(26),
          child: InkWell(
            key: Key('bottom-nav-${tab.name}'),
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: <Widget>[
                Container(
                  height: 52,
                  padding: const EdgeInsets.fromLTRB(14, 0, 18, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AppIcon(
                        icon: tab.icon,
                        size: 22,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontFamily: AppFonts.headline,
                                color: AppColors.primary,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: -1,
                  child: Container(
                    width: 20,
                    height: 2,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(color: AppColors.primary, blurRadius: 10),
                      ],
                    ),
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

class _InactiveDestination extends StatelessWidget {
  const _InactiveDestination({required this.tab, required this.onTap});

  final AppShellTab tab;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: false,
      label: tab.labelKey.tr(),
      excludeSemantics: true,
      child: InkResponse(
        key: Key('bottom-nav-${tab.name}'),
        onTap: onTap,
        radius: 26,
        child: SizedBox.square(
          dimension: 52,
          child: Center(
            child: AppIcon(
              icon: tab.icon,
              size: 22,
              color: AppColors.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}
