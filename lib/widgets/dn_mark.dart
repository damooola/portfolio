import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../data/portfolio_data.dart';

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

/// The eye that lives in the D's counter: where it looks, how open it is,
/// and whether it's squinting happily. Repaints the eye layer only.
class _Eye extends ChangeNotifier {
  /// Where the pupil sits, as a fraction of its travel (−1 to 1 each way).
  Offset look = Offset.zero;

  /// 0 closed, 1 open. Blinks, dozing and the first opening all feed it.
  double open = 0;
  bool happy = false;

  void changed() => notifyListeners();
}

/// The pupil inside the D. Centre (35, 50) on the 100-unit grid, the middle
/// of the D's counter (inner edges x 24.5–45.5, y 32.5–67.5); it travels
/// ±3.5 across and ±7 up and down, which keeps a radius-5 pupil clear of
/// the strokes even at the bowl's curve.
class _EyePainter extends CustomPainter {
  final _Eye eye;
  final Color color;

  _EyePainter(this.eye, this.color) : super(repaint: eye);

  static const _centre = Offset(35, 50);
  static const _travel = Offset(3.5, 7);
  static const _radius = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (eye.open <= 0.02 && !eye.happy) return;
    final k = size.width / 100;
    final c = Offset(
      (_centre.dx + _travel.dx * eye.look.dx) * k,
      (_centre.dy + _travel.dy * eye.look.dy) * k,
    );
    final paint = Paint()..color = color;
    if (eye.happy) {
      // A happy squint: an upturned arc, like ^.
      final r = _radius * 1.3 * k;
      canvas.drawArc(
        Rect.fromCircle(center: c.translate(0, r * 0.5), radius: r),
        math.pi * 1.15,
        math.pi * 0.7,
        false,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * k
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: c,
        width: _radius * 2 * k,
        height: _radius * 2 * k * eye.open.clamp(0.08, 1.0),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_EyePainter old) => old.eye != eye || old.color != color;
}

/// The logo, alive: the DN mark that unfolds into words.
///
/// At rest it is the white tile with the drawn DN and an eye in the D: the
/// eye follows the pointer, blinks, dozes when nothing happens, and squints
/// happily when [celebrate] fires.
///
/// It also turns into words that start with D and contain N, with those two
/// letters as the anchors: the strokes undraw, the tile stretches into a
/// pill and the word writes in. Scrolling the hero name away turns it into
/// "Damola Nelson" (and back at the top). Hovering it plays a short run of
/// verbs, DesigNing, DeployiNg, DoNe., then settles back.
///
/// With reduced motion it swaps states without animating.
class DnWordmark extends StatefulWidget {
  /// The page scroll and the hero name, to know when the name has scrolled
  /// under the nav. Without them it never shows the name.
  final ScrollController? scroll;
  final GlobalKey? heroNameKey;

  /// Bottom edge of the nav, in global coordinates.
  final double navBottom;
  final VoidCallback onTap;

  const DnWordmark({
    super.key,
    this.scroll,
    this.heroNameKey,
    this.navBottom = 68,
    required this.onTap,
  });

  /// Bump to make the eye squint happily (the Konami code does).
  static final celebrate = ValueNotifier(0);

  /// Played once on hover. Capital D and N are the anchors.
  static const verbs = ['DesigNing', 'DeployiNg', 'DoNe.'];

  @override
  State<DnWordmark> createState() => _DnWordmarkState();
}

class _DnWordmarkState extends State<DnWordmark> with TickerProviderStateMixin {
  static const _tile = 38.0;
  static const _padX = 14.0;
  static final _style = AppText.display.copyWith(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: AppColors.night,
    height: 1,
  );

  // Strokes.
  late final _draw = AnimationController(vsync: this);
  late final Animation<double> _t = CurvedAnimation(
    parent: _draw,
    curve: AppMotion.ease,
  );

  // Eye.
  final _eye = _Eye();
  final _rng = math.Random();
  final _key = GlobalKey();
  late final Ticker _follow = createTicker(_onTick);
  Offset _target = Offset.zero;
  late final _lid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );
  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
  );
  Timer? _blinkTimer;
  Timer? _dozeTimer;
  Timer? _happyTimer;
  bool _dozing = false;

  // Words.
  /// The word on show, or null for the mark.
  String? _word;
  bool _nameMode = false;
  bool _cycling = false;

  /// Bumped on every state change, so a stale async step can tell it was
  /// overtaken and stop.
  int _seq = 0;

  bool _reduced = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _lid.addListener(_syncOpen);
    _blink.addListener(_syncOpen);
    DnWordmark.celebrate.addListener(_onCelebrate);
    widget.scroll?.addListener(_onScroll);
    _draw.addStatusListener((s) {
      if (s == AnimationStatus.completed && _word == null && _lid.value == 0) {
        _openEye();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduced(context);
    if (_started) return;
    _started = true;
    if (_reduced) {
      _draw.value = 1;
      _lid.value = 1;
      return;
    }
    if (AppMotion.skipEntrance) {
      // The HTML hero's logo was already drawing on screen: start drawn,
      // and let the eye open as the page takes over.
      _draw.value = 1;
      _openEye();
    } else {
      _draw.duration = const Duration(milliseconds: 1100);
      _draw.forward(from: 0);
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didUpdateWidget(DnWordmark old) {
    super.didUpdateWidget(old);
    if (old.scroll != widget.scroll) {
      old.scroll?.removeListener(_onScroll);
      widget.scroll?.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    if (!_reduced) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    }
    widget.scroll?.removeListener(_onScroll);
    DnWordmark.celebrate.removeListener(_onCelebrate);
    _blinkTimer?.cancel();
    _dozeTimer?.cancel();
    _happyTimer?.cancel();
    _follow.dispose();
    _draw.dispose();
    _lid.dispose();
    _blink.dispose();
    _eye.dispose();
    super.dispose();
  }

  // ── Words ────────────────────────────────────────────────────────────

  /// 0 while the hero name is fully below the nav, 1 once it has passed
  /// under it.
  double _nameProgress() {
    final box = widget.heroNameKey?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    final top = box.localToGlobal(Offset.zero).dy;
    final height = box.size.height;
    if (height <= 0) return 0;
    return ((widget.navBottom - top) / height).clamp(0.0, 1.0);
  }

  void _onScroll() {
    final p = _nameProgress();
    // Hysteresis: in late, out early, so it doesn't flicker at the edge.
    final next = _nameMode ? p > 0.25 : p > 0.6;
    if (next == _nameMode) return;
    _nameMode = next;
    if (!_cycling) _settle();
  }

  /// Where it rests when nothing is playing: the name, or the mark.
  void _settle() => _nameMode ? _toWord(ProfileData.name) : _toMark();

  Future<void> _toWord(String word) async {
    if (!mounted || _word == word) return;
    final seq = ++_seq;
    if (_word == null) {
      // The eye closes and the strokes undraw before the tile stretches.
      _lid.animateTo(0, duration: AppMotion.fast);
      if (!_reduced) {
        await _draw.animateBack(0, duration: const Duration(milliseconds: 280));
      } else {
        _draw.value = 0;
      }
      if (!mounted || seq != _seq) return;
    }
    setState(() => _word = word);
  }

  Future<void> _toMark() async {
    if (!mounted || _word == null) return;
    final seq = ++_seq;
    setState(() => _word = null);
    if (_reduced) {
      _draw.value = 1;
      _lid.value = 1;
      return;
    }
    // Let the pill fold back to a tile, then the strokes draw on again and
    // the eye reopens when they finish.
    await Future<void>.delayed(AppMotion.big);
    if (!mounted || seq != _seq) return;
    _draw.duration = const Duration(milliseconds: 750);
    _draw.forward(from: 0);
  }

  Future<void> _playVerbs() async {
    if (_cycling || !mounted) return;
    _cycling = true;
    for (final verb in DnWordmark.verbs) {
      await _toWord(verb);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
    }
    _cycling = false;
    _settle();
  }

  double _wordWidth(String word) {
    var w = 0.0;
    for (final ch in word.characters) {
      final tp = TextPainter(
        text: TextSpan(text: ch, style: _style),
        textDirection: TextDirection.ltr,
      )..layout();
      w += tp.width;
    }
    return w;
  }

  // ── Eye ──────────────────────────────────────────────────────────────

  void _openEye() {
    _lid.animateTo(1, curve: AppMotion.ease);
    _scheduleBlink();
    _restartDozeTimer();
  }

  void _syncOpen() {
    // A blink is a quick close-and-open: 1 → 0 → 1 over its duration.
    final blink = 1 - math.sin(_blink.value * math.pi);
    _eye.open = _lid.value * blink;
    _eye.changed();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 4000 + _rng.nextInt(5000)),
      () async {
        if (!mounted) return;
        if (!_dozing && !_eye.happy && _word == null) {
          await _blink.forward(from: 0);
          // Now and then, a double blink.
          if (mounted && _rng.nextDouble() < 0.25) {
            await Future<void>.delayed(const Duration(milliseconds: 90));
            if (mounted) await _blink.forward(from: 0);
          }
        }
        if (mounted) _scheduleBlink();
      },
    );
  }

  void _restartDozeTimer() {
    _dozeTimer?.cancel();
    _dozeTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted || _word != null) return;
      _dozing = true;
      _target = const Offset(0, 0.35); // eyes drift down as it nods off
      if (!_follow.isActive) _follow.start();
      _lid.animateTo(0.3, curve: AppMotion.ease);
    });
  }

  void _wake() {
    if (_dozing) {
      _dozing = false;
      if (_word == null) _lid.animateTo(1, curve: AppMotion.ease);
    }
    _restartDozeTimer();
  }

  void _onPointer(PointerEvent e) {
    if (!mounted || _eye.open == 0) return;
    if (e is! PointerHoverEvent &&
        e is! PointerMoveEvent &&
        e is! PointerDownEvent) {
      return;
    }
    _wake();
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    // Look from the tile's centre (the left square when stretched).
    final centre = box.localToGlobal(const Offset(_tile / 2, _tile / 2));
    final v = e.position - centre;
    // Saturates softly: close by it looks a little, far away it looks all
    // the way, never past the edge of the counter.
    final d = v.distance;
    _target = d == 0 ? Offset.zero : v / (d + 140);
    if (!_follow.isActive) _follow.start();
  }

  void _onTick(Duration _) {
    final next = Offset.lerp(_eye.look, _target, 0.16)!;
    _eye.look = next;
    _eye.changed();
    if ((next - _target).distance < 0.002) _follow.stop();
  }

  void _onCelebrate() {
    if (_reduced || !mounted || _word != null) return;
    _wake();
    _happyTimer?.cancel();
    _eye.happy = true;
    _eye.changed();
    _happyTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      _eye.happy = false;
      _eye.changed();
    });
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final word = _word;
    final width = word == null ? _tile : _wordWidth(word) + _padX * 2;
    final isName = word == ProfileData.name;

    final pill = AnimatedContainer(
      key: _key,
      duration: _reduced ? Duration.zero : AppMotion.big,
      curve: AppMotion.ease,
      width: width,
      height: _tile,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(_tile * 0.26),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            left: 0,
            top: 0,
            width: _tile,
            height: _tile,
            child: CustomPaint(
              painter: DnMarkPainter(progress: _t, color: AppColors.night),
              foregroundPainter: _EyePainter(_eye, AppColors.night),
            ),
          ),
          // Laid out at full width from the start; the growing pill's edge
          // clips it, which is part of the reveal.
          if (word != null)
            Positioned(
              left: _padX,
              top: 0,
              bottom: 0,
              width: _wordWidth(word) + 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _Letters(
                  key: ValueKey(word),
                  word: word,
                  style: _style,
                  // The name reads as one; verbs show their D and N anchors.
                  anchorsOnly: !isName,
                  animate: !_reduced,
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(
      label: isName ? ProfileData.name : '${ProfileData.name}, back to top',
      button: true,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          if (!_reduced) _playVerbs();
        },
        child: GestureDetector(onTap: widget.onTap, child: pill),
      ),
    );
  }
}

/// A word written in letter by letter. With [anchorsOnly], only the capital
/// D and N are full black and the rest are grey, so the mark's two letters
/// stay legible inside it.
class _Letters extends StatelessWidget {
  final String word;
  final TextStyle style;
  final bool anchorsOnly;
  final bool animate;

  const _Letters({
    super.key,
    required this.word,
    required this.style,
    required this.anchorsOnly,
    required this.animate,
  });

  static const _quiet = Color(0xFF8A8A8A);

  @override
  Widget build(BuildContext context) {
    final chars = word.characters.toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < chars.length; i++)
          () {
            final anchor = chars[i] == 'D' || chars[i] == 'N';
            final letter = Text(
              chars[i],
              style: anchorsOnly && !anchor
                  ? style.copyWith(color: _quiet)
                  : style,
            );
            // The anchors hold steady between words; only the letters
            // around them write in.
            if (!animate || anchor) return letter;
            final delay = 40 + 22 * i;
            return letter
                .animate(delay: delay.ms)
                .fadeIn(duration: AppMotion.big, curve: AppMotion.ease)
                .moveY(
                  begin: 6,
                  end: 0,
                  duration: AppMotion.big,
                  curve: AppMotion.ease,
                );
          }(),
      ],
    );
  }
}
