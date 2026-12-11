import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

/// In-app splash (STX-N024): the 260px zodiac wheel on a breathing gold
/// glow, the StarNyx wordmark and tagline (fading in over 200 ms so the
/// native splash hands off as one screen), and the privacy footer.
class StarnyxSplash extends StatefulWidget {
  const StarnyxSplash({super.key});

  @override
  State<StarnyxSplash> createState() => _StarnyxSplashState();
}

class _StarnyxSplashState extends State<StarnyxSplash>
    with SingleTickerProviderStateMixin {
  // Glow 0 → 18 → 0 px over 2.4 s.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      key: const Key('starnyx-splash'),
      backgroundColor: AppColors.background,
      body: Stack(
        children: <Widget>[
          // 640px gold @ 10 % glow, about 60px above center.
          Align(
            alignment: const Alignment(0, -0.15),
            child: IgnorePointer(
              child: Container(
                width: 640,
                height: 640,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      AppColors.primary.withValues(alpha: 0.10),
                      AppColors.primary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, child) => DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius:
                              18 * Curves.easeInOut.transform(_pulse.value),
                        ),
                      ],
                    ),
                    child: child,
                  ),
                  child: const ExcludeSemantics(child: ZodiacWheel(size: 260)),
                ),
                const SizedBox(height: AppSpacing.lg),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 200),
                  builder: (context, opacity, child) =>
                      Opacity(opacity: opacity, child: child),
                  child: Column(
                    children: <Widget>[
                      Text('app.title'.tr(), style: textTheme.displaySmall),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'splash.tagline'.tr(),
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: AppSpacing.pageHorizontal,
            right: AppSpacing.pageHorizontal,
            bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xxl,
            child: Text(
              'splash.footer'.tr(),
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                letterSpacing: 1,
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
