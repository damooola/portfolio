import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The DN monogram as geometry, not type: a D (stem plus bowl) and an N
/// (two stems and a diagonal), stroked on a 100 × 100 grid.
///
/// The same numbers drive every copy of the mark: this painter, the SVG on
/// the loading screen (web/index.html) and the icons (tool/make_icons.py).
/// Change one, change all three.
class DnGeometry {
  DnGeometry._();

  static const stroke = 9.0;

  /// The cap-height band the whole mark sits in: the D's bars reach out to
  /// these lines (centred on 28 and 72, half a stroke each way), and the N
  /// runs edge to edge of it, its sharp points clipped flat to match.
  static const top = 28 - stroke / 2;
  static const bottom = 72 + stroke / 2;

  /// Drawing order matters for the draw-on animation: D starts halfway up
  /// its stem (so its two ends meet on a straight, not at a corner), goes
  /// up, across the top, round the bowl and back; then N up, down the
  /// diagonal and up again.
  static Path path(double size) {
    final k = size / 100;
    Offset p(double x, double y) => Offset(x * k, y * k);
    return Path()
      ..moveTo(20 * k, 50 * k)
      ..lineTo(20 * k, 28 * k)
      ..lineTo(30 * k, 28 * k)
      ..arcToPoint(
        p(30, 72),
        radius: Radius.elliptical(20 * k, 22 * k),
        clockwise: true,
      )
      ..lineTo(20 * k, 72 * k)
      ..close()
      ..moveTo(61 * k, bottom * k)
      ..lineTo(61 * k, top * k)
      ..lineTo(79 * k, bottom * k)
      ..lineTo(79 * k, top * k);
  }
}

/// Paints the first [progress] (0–1) of the mark's total stroke length, so
/// it can draw itself on.
class DnMarkPainter extends CustomPainter {
  final Animation<double> progress;
  final Color color;

  DnMarkPainter({required this.progress, required this.color})
    : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value.clamp(0.0, 1.0);
    if (t == 0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = DnGeometry.stroke * size.width / 100
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter
      // Sharp miters on the N; the clip below cuts them flat at the band.
      ..strokeMiterLimit = 10;
    final k = size.width / 100;
    canvas.clipRect(
      Rect.fromLTRB(0, DnGeometry.top * k, size.width, DnGeometry.bottom * k),
    );
    final full = DnGeometry.path(size.width);
    // Finished: the real path, so the closed D gets proper corner joins.
    if (t >= 1) {
      canvas.drawPath(full, paint);
      return;
    }
    final metrics = full.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var left = total * t;
    final partial = Path();
    for (final m in metrics) {
      if (left <= 0) break;
      partial.addPath(m.extractPath(0, left.clamp(0, m.length)), Offset.zero);
      left -= m.length;
    }
    canvas.drawPath(partial, paint);
  }

  @override
  bool shouldRepaint(DnMarkPainter old) =>
      old.progress != progress || old.color != color;
}

/// The white tile with the monogram. Draws itself on when first built and
/// retraces when hovered.
class DnTile extends StatefulWidget {
  final double size;

  const DnTile({super.key, this.size = 38});

  @override
  State<DnTile> createState() => _DnTileState();
}

class _DnTileState extends State<DnTile> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: AppMotion.ease,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.value = 1;
    } else if (_c.value == 0 && !_c.isAnimating) {
      _draw(const Duration(milliseconds: 1100));
    }
  }

  void _draw(Duration duration) {
    _c.duration = duration;
    _c.forward(from: 0);
  }

  void _retrace() {
    if (AppMotion.reduced(context) || _c.isAnimating) return;
    _draw(const Duration(milliseconds: 700));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return MouseRegion(
      onEnter: (_) => _retrace(),
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: AppColors.text,
          borderRadius: BorderRadius.circular(s * 0.26),
        ),
        child: CustomPaint(
          size: Size.square(s),
          painter: DnMarkPainter(progress: _t, color: AppColors.night),
        ),
      ),
    );
  }
}
