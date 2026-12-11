import 'package:flutter/material.dart';
import 'package:zodia/app/di/service_locator.dart';
import 'package:zodia/app/router/app_routes.dart';
import 'package:zodia/app/app_root.dart';
import 'package:zodia/app/shell/app_shell.dart';
import 'package:zodia/core/services/core_services.dart';
import 'package:zodia/features/habits/presentation/pages/habit_list_page.dart';

export 'app_routes.dart';

/// Maps a deep-link / named route to the tab the shell should open.
AppShellTab appShellTabForRoute(String? name) {
  return switch (name) {
    AppRoutes.overview => AppShellTab.overview,
    AppRoutes.journal => AppShellTab.journal,
    AppRoutes.settings => AppShellTab.settings,
    _ => AppShellTab.sky,
  };
}

class AppRouter {
  const AppRouter();

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    if (settings.name == AppRoutes.habitList) {
      return MaterialPageRoute<void>(
        builder: (_) => const HabitListPage(),
        settings: settings,
      );
    }

    // Every top-level destination is hosted by the same shell route so tab
    // state is preserved and deep links simply choose the initial tab.
    return MaterialPageRoute<void>(
      builder: (_) => AppRoot(
        initialTab: appShellTabForRoute(settings.name),
        initialAccentColor: serviceLocator<ActiveHabitColorCache>().readColor(),
      ),
      settings: settings,
    );
  }
}
