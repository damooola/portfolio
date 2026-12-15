import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';

/// Motion building blocks shared across the page. All of them play once when
/// built (inside a [Reveal], that means once when scrolled into view) and
/// fall back to a plain fade when the visitor asked for reduced motion.

/// A line of text that rises into place from behind an invisible edge, like
/// a film title. The clip is the edge: the child starts one full height
/// below it.
class LineReveal extends StatelessWidget {
  final Widget child;
  final Duration delay;

  /// Show the line in place, no motion (the HTML hero already played it).
  final bool instant;

  const LineReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.instant = false,
  });

  @override
  Widget build(BuildContext context) {
    if (instant) return child;
    if (AppMotion.reduced(context)) {
      return child.animate(delay: delay).fadeIn(duration: AppMotion.big);
    }
    // Clip only below the line (with room for descenders): tall glyphs
    // that poke above a tight line height must not be cut off.
    return ClipRect(
      clipper: const _BelowLine(),
      child: child
          .animate(delay: delay)
          .slideY(
            begin: 1.25,
            end: 0,
            duration: AppMotion.slow,
            curve: AppMotion.ease,
          ),
    );
  }
}

class _BelowLine extends CustomClipper<Rect> {
  const _BelowLine();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-2000, -2000, size.width + 2000, size.height * 1.12);

  @override
  bool shouldReclip(_BelowLine oldClipper) => false;
}

/// A 1px rule that draws itself from left to right.
class DrawnLine extends StatelessWidget {
  final Duration delay;
  final Color color;

  const DrawnLine({
    super.key,
    this.delay = Duration.zero,
    this.color = AppColors.line,
  });

  @override
  Widget build(BuildContext context) {
    final line = Container(height: 1, color: color);
    if (AppMotion.reduced(context)) return line;
    return line
        .animate(delay: delay)
        .scaleX(
          begin: 0,
          end: 1,
          alignment: Alignment.centerLeft,
          duration: const Duration(milliseconds: 1100),
          curve: AppMotion.ease,
        );
  }
}

/// A figure like "+15%", "−25%" or "27" that counts up from zero, keeping
/// its sign and unit. Use tabular figures in [style] so the width holds
/// steady while the digits change.
class CountUp extends StatefulWidget {
  final String value;
  final TextStyle style;
  final Duration delay;

  const CountUp({
    super.key,
    required this.value,
    required this.style,
    this.delay = Duration.zero,
  });

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: AppMotion.ease,
  );

  static final _parts = RegExp(r'^(\D*)(\d+)(.*)$');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion, or the HTML hero already counted: show the figure.
    if (AppMotion.reduced(context) || AppMotion.skipEntrance) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      Future.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _parts.firstMatch(widget.value);
    if (m == null) return Text(widget.value, style: widget.style);
    final target = int.parse(m.group(2)!);
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) => Text(
        '${m.group(1)}${(target * _t.value).round()}${m.group(3)}',
        style: widget.style,
      ),
    );
  }
}

/// An underline that draws in from the left on hover and retracts on exit,
/// instead of snapping on. Sits just under [child] without changing its
/// layout.
class HoverUnderline extends StatelessWidget {
  final bool hover;
  final Color color;
  final Widget child;

  const HoverUnderline({
    super.key,
    required this.hover,
    required this.child,
    this.color = AppColors.text,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: -2,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: hover ? 1 : 0),
            duration: AppMotion.big,
            curve: AppMotion.ease,
            builder: (context, t, _) => Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: t,
                child: Container(height: 1, color: color),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
