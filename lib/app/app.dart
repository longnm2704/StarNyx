import 'package:flutter/material.dart';
import 'package:starnyx/app/theme/app_theme.dart';
import 'package:starnyx/app/router/app_router.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/services/active_starnyx_color_cache.dart';
import 'package:easy_localization/easy_localization.dart';

// Root app widget that wires theme, localization, and navigation together.
class StarNyxApp extends StatelessWidget {
  const StarNyxApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Router comes from DI so later route guards or feature modules stay centralized.
    // No initialRoute: '/habits' would also push '/', stacking two app roots
    // (two onboarding flows). '/' already opens the Habits tab.
    final router = serviceLocator<AppRouter>();

    // STX-F013: the whole UI takes the active habit's color (gold without one).
    final accent = serviceLocator.isRegistered<ActiveStarnyxColorCache>()
        ? serviceLocator<ActiveStarnyxColorCache>().color
        : ValueNotifier<Color?>(null);

    return ValueListenableBuilder<Color?>(
      valueListenable: accent,
      builder: (context, color, _) => _app(context, router, color),
    );
  }

  Widget _app(BuildContext context, AppRouter router, Color? accent) {
    return MaterialApp(
      locale: context.locale,
      theme: AppTheme.dark(accent: accent ?? AppColors.primary),
      debugShowCheckedModeBanner: false,
      onGenerateRoute: router.onGenerateRoute,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      onGenerateTitle: (BuildContext context) => 'app.title'.tr(),
      builder: fixedTextBuilder,
      actions: appActions,
    );
  }
}

/// STX-F012: one type size for the whole app; the OS font size and bold-text
/// settings are ignored so layouts always match the design.
Widget fixedTextBuilder(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(
    context,
  ).copyWith(textScaler: TextScaler.noScaling, boldText: false),
  child: child!,
);

/// Tapping outside a text field closes the keyboard on every platform
/// (Flutter only does it for mouse input by default).
final Map<Type, Action<Intent>> appActions = <Type, Action<Intent>>{
  ...WidgetsApp.defaultActions,
  EditableTextTapOutsideIntent: CallbackAction<EditableTextTapOutsideIntent>(
    onInvoke: (intent) => intent.focusNode.unfocus(),
  ),
};
