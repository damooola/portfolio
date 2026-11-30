import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/portfolio_data.dart';
import '../services/music.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'now_playing.dart';

class NavLink {
  final String label;
  final VoidCallback onTap;

  const NavLink(this.label, this.onTap);
}

class NavBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onHome;
  final List<NavLink> links;
  final List<Widget> trailing;

  /// The page's scroll and the hero name: once the big name scrolls under
  /// the nav, a small copy writes itself in beside the logo.
  final ScrollController? scroll;
  final GlobalKey? heroNameKey;

  /// Label of the section on screen; its link reads as current.
  final ValueListenable<String?>? active;

  const NavBar({
    super.key,
    required this.onHome,
    required this.links,
    this.trailing = const [],
    this.scroll,
    this.heroNameKey,
    this.active,
  });

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = AppBreakpoints.isMobile(width);
    // Phones only get room for the two links recruiters need most.
    // Phones get the two links recruiters need most, tablets the main four,
    // desktops everything.
    const phoneLinks = {'Work', 'Contact'};
    const tabletLinks = {'Work', 'Career', 'Writing', 'Contact'};
    final shown = isMobile
        ? links.where((l) => phoneLinks.contains(l.label))
        : width < 1100
        ? links.where((l) => tabletLinks.contains(l.label))
        : links;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.night.withValues(alpha: 0.72),
            border: const Border(bottom: BorderSide(color: AppColors.line)),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppSpacing.sm : AppSpacing.xl,
          ),
          child: SafeArea(
            bottom: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: AppBreakpoints.contentWidth(width),
                ),
                child: SizedBox(
                  height: preferredSize.height,
                  child: Row(
                    children: [
                      _Monogram(onTap: onHome),
                      // The name (when shown) and the gap before the links
                      // share one slot, so the links stay pinned right.
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: scroll != null && heroNameKey != null
                              ? _ScrolledName(
                                  scroll: scroll!,
                                  heroNameKey: heroNameKey!,
                                  navBottom:
                                      MediaQuery.paddingOf(context).top +
                                      preferredSize.height,
                                  onTap: onHome,
                                )
                              : null,
                        ),
                      ),
                      _NavLinks(
                        links: shown.toList(),
                        active: active ?? const _NoActive(),
                        gap: isMobile ? AppSpacing.sm : AppSpacing.md,
                      ),
                      ...trailing,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Monogram extends StatelessWidget {
  final VoidCallback onTap;

  const _Monogram({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Semantics(
          label: '${ProfileData.name}, back to top',
          button: true,
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            // The monogram: a solid white tile with black initials, the same
            // mark as the favicon, app icons and loading screen.
            decoration: BoxDecoration(
              color: AppColors.text,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              ProfileData.initials,
              style: AppText.display.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                color: AppColors.night,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavText extends StatefulWidget {
  final NavLink link;
  final bool active;

  const _NavText({required this.link, this.active = false});

  @override
  State<_NavText> createState() => _NavTextState();
}

class _NavTextState extends State<_NavText> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.link.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedDefaultTextStyle(
              duration: AppMotion.hover,
              curve: AppMotion.ease,
              style: AppText.body.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _hover || widget.active
                    ? AppColors.text
                    : AppColors.textMuted,
              ),
              child: Text(widget.link.label),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sound effects toggle (clicks, dings, the sync stamp). Off until the
/// visitor turns it on. Music is separate: it has its own play button.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Sfx.enabled,
      builder: (context, on, _) => Tooltip(
        message: on ? 'Sound effects on (S)' : 'Sound effects off (S)',
        child: IconButton(
          onPressed: Sfx.toggle,
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            backgroundColor: on ? AppColors.raised : Colors.transparent,
            side: const BorderSide(color: AppColors.line),
          ),
          icon: AnimatedSwitcher(
            duration: AppMotion.hover,
            transitionBuilder: (child, a) =>
                ScaleTransition(scale: a, child: child),
            child: Icon(
              on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              key: ValueKey(on),
              size: 18,
              color: on ? AppColors.text : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows up in the nav while music is playing (or paused mid-song), so the
/// visitor can stop it from anywhere on the page, not just the hero.
class NowPlayingPill extends StatelessWidget {
  const NowPlayingPill({super.key});

  @override
  Widget build(BuildContext context) {
    final music = PlaylistController.instance;
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return ListenableBuilder(
      listenable: music,
      builder: (context, _) {
        final track = music.current;
        final show = music.active && track != null;

        return AnimatedSize(
          duration: AppMotion.big,
          curve: AppMotion.settle,
          child: !show
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Tooltip(
                    message: music.playing ? 'Pause music' : 'Resume music',
                    child: Semantics(
                      button: true,
                      label: music.playing
                          ? 'Pause ${track.title}'
                          : 'Resume ${track.title}',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: music.toggle,
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (music.playing)
                                  const EqualizerBars(size: 12)
                                else
                                  const Icon(
                                    Icons.music_note_rounded,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                if (!isMobile) ...[
                                  const SizedBox(width: 8),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 150,
                                    ),
                                    child: Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.body.copyWith(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 6),
                                Icon(
                                  music.playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 18,
                                  color: AppColors.text,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// "Damola Nelson" beside the logo, tied to scroll position rather than a
/// timer: as the hero name slides under the nav, the letters rise in one by
/// one; scroll back up and they sink away again.
class _ScrolledName extends StatelessWidget {
  final ScrollController scroll;
  final GlobalKey heroNameKey;
  final double navBottom;
  final VoidCallback onTap;

  const _ScrolledName({
    required this.scroll,
    required this.heroNameKey,
    required this.navBottom,
    required this.onTap,
  });

  /// 0 while the hero name is fully visible below the nav, 1 once it has
  /// completely passed under it.
  double _progress() {
    final box = heroNameKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    final top = box.localToGlobal(Offset.zero).dy;
    final height = box.size.height;
    if (height <= 0) return 0;
    return ((navBottom - top) / height).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    const name = ProfileData.name;
    const stagger = 5.0; // how many letters are mid-animation at once

    return ListenableBuilder(
      listenable: scroll,
      builder: (context, _) {
        final p = _progress();
        if (p == 0) return const SizedBox.shrink();

        return Semantics(
          label: name,
          button: true,
          excludeSemantics: true,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < name.length; i++)
                        Builder(
                          builder: (context) {
                            // Each letter has its own slice of the scroll.
                            final t = reduced
                                ? p
                                : ((p * (name.length + stagger) - i) / stagger)
                                      .clamp(0.0, 1.0);
                            final eased = Curves.easeOutCubic.transform(t);
                            return Opacity(
                              opacity: eased,
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  reduced ? 0 : (1 - eased) * 14,
                                ),
                                child: Text(
                                  name[i],
                                  style: AppText.display.copyWith(
                                    fontSize: 18,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Stand-in when no active section is tracked.
class _NoActive implements ValueListenable<String?> {
  const _NoActive();
  @override
  String? get value => null;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}

/// The nav links with one shared marker under the current section's link.
/// The marker slides from link to link as the page scrolls, rather than
/// each link drawing its own.
class _NavLinks extends StatefulWidget {
  final List<NavLink> links;
  final ValueListenable<String?> active;
  final double gap;

  const _NavLinks({
    required this.links,
    required this.active,
    required this.gap,
  });

  @override
  State<_NavLinks> createState() => _NavLinksState();
}

class _NavLinksState extends State<_NavLinks> {
  final _stack = GlobalKey();
  final _keys = <String, GlobalKey>{};

  /// Centre x of the current link, relative to the row; null when none.
  double? _x;

  GlobalKey _keyFor(String label) => _keys.putIfAbsent(label, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    widget.active.addListener(_measureSoon);
    _measureSoon();
  }

  @override
  void didUpdateWidget(_NavLinks old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) {
      old.active.removeListener(_measureSoon);
      widget.active.addListener(_measureSoon);
    }
    _measureSoon();
  }

  @override
  void dispose() {
    widget.active.removeListener(_measureSoon);
    super.dispose();
  }

  void _measureSoon() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());

  void _measure() {
    if (!mounted) return;
    final label = widget.active.value;
    final row = _stack.currentContext?.findRenderObject() as RenderBox?;
    final link = label == null
        ? null
        : _keys[label]?.currentContext?.findRenderObject() as RenderBox?;
    double? x;
    if (row != null && link != null && link.attached && row.attached) {
      final topLeft = link.localToGlobal(Offset.zero, ancestor: row);
      x = topLeft.dx + link.size.width / 2;
    }
    if (x != _x) setState(() => _x = x);
  }

  @override
  Widget build(BuildContext context) {
    const width = 18.0;
    return ValueListenableBuilder(
      valueListenable: widget.active,
      builder: (context, current, _) => Stack(
        key: _stack,
        clipBehavior: Clip.none,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final link in widget.links) ...[
                KeyedSubtree(
                  key: _keyFor(link.label),
                  child: _NavText(link: link, active: current == link.label),
                ),
                SizedBox(width: widget.gap),
              ],
            ],
          ),
          AnimatedPositioned(
            duration: AppMotion.big,
            curve: AppMotion.ease,
            left: (_x ?? 0) - width / 2,
            bottom: -6,
            child: AnimatedOpacity(
              duration: AppMotion.hover,
              opacity: _x == null ? 0 : 1,
              child: Container(
                width: width,
                height: 1.5,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
