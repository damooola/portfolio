import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../data/portfolio_data.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';
import 'contact_section.dart';
import 'motion.dart';
import 'responsive_section.dart';

class HeroSection extends StatelessWidget {
  final VoidCallback onViewWork;
  final VoidCallback onContact;

  /// On the big name, so the nav can tell when it has scrolled away.
  final Key? nameKey;

  /// The page scroll: the name eases up and fades as it scrolls away,
  /// handing off to the small name the nav writes in.
  final ScrollController? scroll;

  const HeroSection({
    super.key,
    required this.onViewWork,
    required this.onContact,
    this.nameKey,
    this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = AppBreakpoints.isMobile(size.width);
    final nameSize = isMobile
        ? 64.0
        : (AppBreakpoints.isDesktop(size.width) ? 148.0 : 104.0);
    final reduced = AppMotion.reduced(context);
    // The page's HTML hero already played the entrance: start finished.
    final instant = AppMotion.skipEntrance;

    // Entrance, once per visit: each name line rises from behind its
    // baseline like a film title, then the paragraph, buttons and stats.
    // Each line fits its own row, so long names never overflow.
    Widget nameLine(String word, int line) => LineReveal(
      delay: Duration(milliseconds: 200 + 130 * line),
      instant: instant,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          word,
          // Bold only here: the name is the one heavy moment on the page,
          // section titles stay medium.
          style: AppText.display.copyWith(
            fontSize: nameSize,
            fontWeight: FontWeight.w700,
            height: 0.92,
            letterSpacing: AppText.tracking(nameSize) * 1.1,
          ),
        ),
      ),
    );

    Widget rise(Widget child, int ms) => instant
        ? child
        : reduced
        ? child.animate().fadeIn(delay: ms.ms, duration: AppMotion.big)
        : child
              .animate()
              .fadeIn(
                delay: ms.ms,
                duration: AppMotion.slow,
                curve: AppMotion.ease,
              )
              .moveY(
                begin: 14,
                end: 0,
                delay: ms.ms,
                duration: AppMotion.slow,
                curve: AppMotion.ease,
              );

    final name = Column(
      key: nameKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        nameLine(ProfileData.firstName, 0),
        nameLine(ProfileData.lastName, 1),
      ],
    );

    // Wide screens put the numbers beside the name, in the empty right half,
    // so they're above the fold. Narrower screens stack them under the
    // buttons.
    final statsBeside = AppBreakpoints.isDesktop(size.width);

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const _StatusPill(),
        const SizedBox(height: AppSpacing.lg),
        if (scroll == null || reduced)
          name
        else
          _ScrollOut(scroll: scroll!, child: name),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${ProfileData.role} ',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: ProfileData.tagline,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
            style: AppText.body.copyWith(
              fontSize: isMobile ? 18 : 21,
              height: 1.5,
            ),
          ),
        ).let((w) => rise(w, 560)),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PrimaryButton(
              label: 'Resume',
              icon: Icons.arrow_outward_rounded,
              onTap: () =>
                  ContactSection.open('assets/${ProfileData.resumeAssetPath}'),
            ),
            SecondaryButton(label: 'Say hello', onTap: onContact),
          ],
        ).let((w) => rise(w, 680)),
        if (!statsBeside) ...[
          const SizedBox(height: AppSpacing.xl),
          rise(const HeroStats(), 800),
        ],
      ],
    );

    // Content height, not a near-full-screen block: on a laptop the top of
    // Work shows under the buttons, so the first screen has no dead space
    // and invites the scroll.
    return ResponsiveSection(
      top: AppSpacing.xl,
      bottom: AppSpacing.lg,
      child: statsBeside
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: intro),
                const SizedBox(width: AppSpacing.xl),
                // Level with the top of the name (status pill + its gap
                // above it), so the numbers sit beside the name rather than
                // in a corner under empty space.
                const Padding(
                  padding: EdgeInsets.only(top: 76),
                  child: SizedBox(
                    width: 380,
                    child: HeroStats(columns: 2, beside: true),
                  ),
                ).let((w) => rise(w, 800)),
              ],
            )
          : intro,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PulsingDot(),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              ProfileData.status,
              style: AppText.body.copyWith(fontSize: 14, height: 1.3),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(
      duration: AppMotion.skipEntrance ? Duration.zero : AppMotion.slow,
      curve: AppMotion.ease,
    );
  }
}

/// Green "online" dot with a soft ring that breathes.
class PulsingDot extends StatelessWidget {
  final Color color;

  const PulsingDot({super.key, this.color = AppColors.online});

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    if (AppMotion.reduced(context)) return dot;

    return SizedBox(
      width: 8,
      height: 8,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
              )
              .animate(onPlay: (c) => c.repeat())
              .scaleXY(
                begin: 1,
                end: 2.6,
                duration: 1600.ms,
                curve: Curves.easeOut,
              )
              .fadeOut(duration: 1600.ms),
          dot,
        ],
      ),
    );
  }
}

/// The headline numbers, compact: big figure, a few words under it.
/// Hover (or long-press) one for the full sentence. Every figure is from
/// the resume.
class HeroStats extends StatelessWidget {
  /// Fixed column count; otherwise it picks one from the width.
  final int? columns;

  /// Sitting beside the name: a left rule instead of a top one.
  final bool beside;

  const HeroStats({super.key, this.columns, this.beside = false});

  @override
  Widget build(BuildContext context) {
    const stats = TrophiesData.trophies;
    return LayoutBuilder(
      builder: (context, box) {
        final count =
            columns ??
            (box.maxWidth >= 980 ? 6 : (box.maxWidth >= 560 ? 3 : 2));
        // Leave room for the padding and the 1px divider, rounded down so
        // the last column never wraps over by a fraction.
        final width =
            ((box.maxWidth - (beside ? AppSpacing.md : 0) - 2) / count)
                .floorToDouble();
        return Container(
          padding: beside
              ? const EdgeInsets.only(left: AppSpacing.md)
              : const EdgeInsets.only(top: AppSpacing.md),
          decoration: BoxDecoration(
            border: beside
                ? const Border(left: BorderSide(color: AppColors.line))
                : const Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Wrap(
            runSpacing: beside ? AppSpacing.lg : AppSpacing.md,
            children: [
              for (final (i, t) in stats.indexed)
                SizedBox(
                  width: width,
                  child: Tooltip(
                    message: t.detail,
                    waitDuration: const Duration(milliseconds: 250),
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CountUp(
                            value: t.value,
                            delay: Duration(milliseconds: 900 + 80 * i),
                            // Tabular figures: +15% and −25% line up,
                            // and the width holds while digits tick.
                            style: AppText.display.copyWith(
                              fontSize: 34,
                              letterSpacing: AppText.tracking(34),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.label,
                            style: AppText.bodyMuted.copyWith(
                              fontSize: 13.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// As the page scrolls, the name eases up and fades a little, so it hands
/// off to the small name the nav writes in rather than just vanishing.
class _ScrollOut extends StatelessWidget {
  final ScrollController scroll;
  final Widget child;

  const _ScrollOut({required this.scroll, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scroll,
      child: child,
      builder: (context, child) {
        final offset = scroll.hasClients ? scroll.offset : 0.0;
        final t = AppMotion.ease.transform((offset / 420).clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, -56 * t),
          child: Opacity(opacity: 1 - 0.75 * t, child: child),
        );
      },
    );
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
