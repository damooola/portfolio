import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../theme/app_theme.dart';

/// Reveals its child the first time it scrolls into view, then leaves it
/// alone. With reduced motion on, it fades instead of sliding.
class Reveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final double slide;

  /// Slide in from the right instead of from below.
  final bool sideways;
  final VoidCallback? onReveal;

  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.slide = 0.15,
    this.sideways = false,
    this.onReveal,
  });

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  final _key = UniqueKey();
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    if (!_shown) {
      return VisibilityDetector(
        key: _key,
        onVisibilityChanged: (info) {
          if (info.visibleFraction > 0.1 && mounted && !_shown) {
            setState(() => _shown = true);
            widget.onReveal?.call();
          }
        },
        child: Opacity(opacity: 0, child: widget.child),
      );
    }
    // A short rise in pixels (not a fraction of height, which made tall
    // blocks travel far), on the shared curve.
    final a = widget.child
        .animate(delay: widget.delay)
        .fadeIn(duration: AppMotion.slow, curve: AppMotion.ease);
    if (AppMotion.reduced(context)) return a;
    return widget.sideways
        ? a.moveX(
            begin: 24,
            end: 0,
            duration: AppMotion.slow,
            curve: AppMotion.ease,
          )
        : a.moveY(
            begin: 24,
            end: 0,
            duration: AppMotion.slow,
            curve: AppMotion.ease,
          );
  }
}
