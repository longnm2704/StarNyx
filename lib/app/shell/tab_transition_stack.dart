import 'package:flutter/material.dart';

/// Keeps every tab alive (like an `IndexedStack`) and cross-fades between the
/// outgoing and incoming tab: out over 90 ms, in + scale 0.98 -> 1 over 210 ms.
/// Only those two tabs are painted and ticking; the rest are offstage with
/// tickers off. Reduced motion switches instantly.
class TabTransitionStack extends StatefulWidget {
  const TabTransitionStack({
    required this.index,
    required this.children,
    super.key,
  });

  final int index;
  final List<Widget> children;

  @override
  State<TabTransitionStack> createState() => _TabTransitionStackState();
}

class _TabTransitionStackState extends State<TabTransitionStack>
    with SingleTickerProviderStateMixin {
  static const _outFraction = 90 / 210;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 210),
    value: 1,
  );
  int? _previous;

  @override
  void didUpdateWidget(TabTransitionStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _previous = null;
      _controller.value = 1;
    } else {
      _previous = old.index;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final animating = t < 1;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            for (var i = 0; i < widget.children.length; i++)
              _slot(
                i,
                widget.children[i],
                t,
                incoming: i == widget.index,
                outgoing: animating && i == _previous,
              ),
          ],
        );
      },
    );
  }

  Widget _slot(
    int i,
    Widget child,
    double t, {
    required bool incoming,
    required bool outgoing,
  }) {
    final visible = incoming || outgoing;
    final opacity = incoming
        ? Curves.easeOut.transform(t)
        : (1 - t / _outFraction).clamp(0.0, 1.0);
    final scale = incoming ? 0.98 + 0.02 * Curves.easeOut.transform(t) : 1.0;
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !incoming,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(scale: scale, child: child),
          ),
        ),
      ),
    );
  }
}
