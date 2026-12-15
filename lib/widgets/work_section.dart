import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../data/portfolio_data.dart';
import '../demos/demos.dart' deferred as demos;
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'demo_phone.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'section_header.dart';
import 'shortcut_sheet.dart';
import 'side_projects_section.dart';
import 'web_link.dart';
import 'motion.dart';

/// Projects as rows, each paired with a live demo in a phone frame. The
/// phone tilts toward the cursor, and switching projects slides the screen
/// across like an app switcher.
///
/// Side by side, the left column also carries the side projects: the phone
/// is tall, and two rows alone left a big empty block beside it.
///
/// [selected] is owned by the page so the arrow keys can drive it too.
class WorkSection extends StatelessWidget {
  final ValueNotifier<int> selected;

  const WorkSection({super.key, required this.selected});

  /// Fetches the demos' code (a separate file). Started right after the
  /// page's first frame, so it is usually there before anyone scrolls to
  /// the phone. Dart caches the load, so calling it again is cheap.
  static Future<void> loadDemos() => demos.loadLibrary();

  /// A demo another section asked to open (How I build's "See it" links).
  /// The phone column switches to it once its project is showing. It stays
  /// set until the visitor picks something else: Reveal rebuilds the phone
  /// when Work scrolls into view, and the new phone must still see it.
  static final demoRequest = ValueNotifier<DemoKind?>(null);

  /// Opens the project that has [kind] and switches its phone to that demo.
  static void showDemo(ValueNotifier<int> selected, DemoKind kind) {
    final project = ProjectsData.projects.indexWhere(
      (p) => p.demos.contains(kind),
    );
    if (project < 0) return;
    demoRequest.value = kind;
    select(selected, project, keepRequest: true);
  }

  static void select(
    ValueNotifier<int> selected,
    int index, {
    bool keepRequest = false,
  }) {
    if (!keepRequest) demoRequest.value = null;
    final count = ProjectsData.projects.length;
    final next = index % count < 0 ? index % count + count : index % count;
    if (next == selected.value) return;
    Sfx.play(Sound.chime);
    selected.value = next;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final sideBySide = width >= AppBreakpoints.tablet;
    final isMobile = AppBreakpoints.isMobile(width);

    // Less air above: Work's title should peek in under the hero.
    return ResponsiveSection(
      top: AppSpacing.xl,
      child: ValueListenableBuilder(
        valueListenable: selected,
        builder: (context, index, _) {
          final project = ProjectsData.projects[index];
          final phone = _PhoneColumn(index: index, project: project);
          // On narrow screens the demo opens right under the chosen project,
          // so nobody has to scroll past every card to reach something to try.
          final list = _ProjectList(
            selected: index,
            onSelect: (i) => select(selected, i),
            compact: isMobile,
            inline: sideBySide ? null : phone,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                index: '01',
                label: 'Work',
                title: 'Things I’ve built',
                caption:
                    'The real apps belong to the companies I built them for, so '
                    'these are small working versions I rebuilt for this site. '
                    'Go ahead and poke them.',
              ),
              if (sideBySide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Reveal(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            list,
                            const SizedBox(height: AppSpacing.xl),
                            const SideProjectsList(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    Reveal(
                      delay: const Duration(milliseconds: 120),
                      child: phone,
                    ),
                  ],
                )
              else
                Reveal(child: list),
            ],
          );
        },
      ),
    );
  }
}

class _ProjectList extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final bool compact;

  /// Shown directly under the selected tile (narrow layouts only).
  final Widget? inline;

  const _ProjectList({
    required this.selected,
    required this.onSelect,
    required this.compact,
    this.inline,
  });

  @override
  Widget build(BuildContext context) {
    final projects = ProjectsData.projects;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < projects.length; i++) ...[
          _ProjectTile(
            index: i,
            project: projects[i],
            selected: i == selected,
            compact: compact,
            onTap: () => onSelect(i),
          ),
          if (inline != null && i == selected) ...[
            Center(child: inline!),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
        Container(height: 1, color: AppColors.line),
        if (!compact)
          // Only once the visitor has pressed a key: mouse and touch users
          // don't need keyboard hints cluttering the list.
          ValueListenableBuilder(
            valueListenable: usingKeyboard,
            builder: (context, on, child) => AnimatedSize(
              duration: AppMotion.hover,
              alignment: Alignment.topLeft,
              child: on ? child : const SizedBox(width: double.infinity),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const KeyCap('←', size: 11),
                    const SizedBox(width: 4),
                    const KeyCap('→', size: 11),
                    const SizedBox(width: 10),
                    Text(
                      'switch project',
                      style: AppText.bodyMuted.copyWith(fontSize: 13),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const KeyCap('?', size: 11),
                    const SizedBox(width: 10),
                    Text(
                      'all shortcuts',
                      style: AppText.bodyMuted.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ProjectTile extends StatefulWidget {
  final int index;
  final Project project;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _ProjectTile({
    required this.index,
    required this.project,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  State<_ProjectTile> createState() => _ProjectTileState();
}

class _ProjectTileState extends State<_ProjectTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    final selected = widget.selected;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Show ${p.name} demo',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          // A row between hairlines, not a card: the phone is the only box.
          child: Container(
            padding: EdgeInsets.symmetric(
              vertical: widget.compact ? AppSpacing.md : 28,
            ),
            decoration: const BoxDecoration(
              color: Colors.transparent, // whole row is the hit target
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      (widget.index + 1).toString().padLeft(2, '0'),
                      style: AppText.bodyMuted.copyWith(
                        fontSize: 14,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: AppMotion.hover,
                        style: AppText.heading.copyWith(
                          fontSize: widget.compact ? 22 : 28,
                          letterSpacing: AppText.tracking(28) / 2,
                          color: selected || _hover
                              ? AppColors.text
                              : AppColors.textMuted,
                        ),
                        child: Text(p.name),
                      ),
                    ),
                    AnimatedRotation(
                      turns: selected ? 0 : -0.125,
                      duration: AppMotion.big,
                      curve: AppMotion.spring,
                      child: Icon(
                        Icons.arrow_forward,
                        size: 18,
                        color: selected ? AppColors.text : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: EdgeInsets.only(left: widget.compact ? 0 : 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.org} · ${p.period.toLowerCase()}',
                        style: AppText.bodyMuted.copyWith(fontSize: 14),
                      ),
                      // Details only on the open project, to keep one idea on screen.
                      AnimatedSize(
                        duration: AppMotion.big,
                        curve: AppMotion.settle,
                        alignment: Alignment.topLeft,
                        child: selected
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.sm,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Two-tone: the summary in white, what
                                    // was built and the result in grey.
                                    Text(
                                      p.summary,
                                      style: AppText.body.copyWith(
                                        fontSize: 16,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      p.builtForReal,
                                      style: AppText.bodyMuted.copyWith(
                                        fontSize: 15,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      p.result,
                                      style: AppText.bodyMuted.copyWith(
                                        fontSize: 15,
                                        height: 1.55,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: AppSpacing.md,
                                      runSpacing: AppSpacing.xs,
                                      children: [
                                        Text(
                                          p.tags.join('  ·  '),
                                          style: AppText.bodyMuted.copyWith(
                                            fontSize: 13.5,
                                          ),
                                        ),
                                        if (p.linkUrl != null)
                                          _TextLink(
                                            label:
                                                '${p.linkLabel ?? 'Read more'} ↗',
                                            url: p.linkUrl!,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The demo switcher and the phone.
class _PhoneColumn extends StatefulWidget {
  final int index;
  final Project project;

  const _PhoneColumn({required this.index, required this.project});

  @override
  State<_PhoneColumn> createState() => _PhoneColumnState();
}

class _PhoneColumnState extends State<_PhoneColumn> {
  /// Which of the project's demos is on screen.
  int _demo = 0;

  /// The demos' code, loaded once per phone (not per build, which would
  /// restart the wait on every rebuild).
  late final Future<void> _demosReady = WorkSection.loadDemos();

  @override
  void initState() {
    super.initState();
    _demo = _requested() ?? 0;
    WorkSection.demoRequest.addListener(_onRequest);
  }

  @override
  void dispose() {
    WorkSection.demoRequest.removeListener(_onRequest);
    super.dispose();
  }

  @override
  void didUpdateWidget(_PhoneColumn old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _demo = _requested() ?? 0;
  }

  /// Index of the requested demo, if it belongs to this project.
  int? _requested() {
    final kind = WorkSection.demoRequest.value;
    final i = kind == null ? -1 : widget.project.demos.indexOf(kind);
    return i < 0 ? null : i;
  }

  /// Same project already open: switch demos in place.
  void _onRequest() {
    final i = _requested();
    if (i != null && i != _demo && mounted) setState(() => _demo = i);
  }

  void _pick(int i) {
    if (i == _demo) return;
    WorkSection.demoRequest.value = null; // the visitor chose for themselves
    Sfx.play(Sound.chime);
    setState(() => _demo = i);
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final project = widget.project;
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    final kind = project.demos[_demo.clamp(0, project.demos.length - 1)];
    // The demos' code is a deferred library (see WorkSection.loadDemos);
    // until it lands the phone shows its empty screen.
    final demo = FutureBuilder(
      future: _demosReady,
      builder: (context, snap) =>
          snap.connectionState == ConnectionState.done && !snap.hasError
          ? demos.buildDemo(kind)
          : const SizedBox.expand(),
    );
    // One number per screen so the app switcher knows which way to slide.
    final screen = index * 10 + _demo;

    final phone = DemoPhone(
      screenId: screen,
      child: _AppSwitcher(
        index: screen,
        child: KeyedSubtree(key: ValueKey(screen), child: demo),
      ),
    );

    return SizedBox(
      width: isMobile ? double.infinity : DemoPhone.screenWidth + 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (project.demos.length > 1) ...[
            _DemoTabs(demos: project.demos, selected: _demo, onPick: _pick),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (isMobile) phone else Center(child: _TiltOnHover(child: phone)),
        ],
      ),
    );
  }
}

/// Picks between a project's live demos.
class _DemoTabs extends StatelessWidget {
  final List<DemoKind> demos;
  final int selected;
  final ValueChanged<int> onPick;

  const _DemoTabs({
    required this.demos,
    required this.selected,
    required this.onPick,
  });

  static IconData _icon(DemoKind kind) => switch (kind) {
    DemoKind.planner => Icons.calendar_view_day_outlined,
    DemoKind.chat => Icons.chat_bubble_outline,
    DemoKind.routeMap => Icons.map_outlined,
    DemoKind.loanFix => Icons.fact_check_outlined,
    DemoKind.faceCheck => Icons.face_retouching_natural,
    DemoKind.offlineSync => Icons.sync,
    DemoKind.otp => Icons.pin_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                for (final (i, kind) in demos.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == selected,
                      label: '${kind.label} demo',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: () => onPick(i),
                          child: AnimatedContainer(
                            duration: AppMotion.hover,
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: BoxDecoration(
                              color: i == selected
                                  ? AppColors.text
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            // Shrinks rather than overflowing on narrow phones.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _icon(kind),
                                    size: 14,
                                    color: i == selected
                                        ? AppColors.night
                                        : AppColors.textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    kind.label,
                                    style: AppText.body.copyWith(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: i == selected
                                          ? AppColors.night
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TextLink extends StatelessWidget {
  final String label;
  final String url;

  const _TextLink({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return WebLink(
      url: url,
      semanticLabel: label,
      builder: (context, hover) => HoverUnderline(
        hover: hover,
        color: AppColors.blue,
        child: Text(
          label,
          style: AppText.body.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.blue,
          ),
        ),
      ),
    );
  }
}

/// Slides the incoming screen in from the side it's coming from, while the
/// old one shrinks back and slides out — like an app switcher.
class _AppSwitcher extends StatefulWidget {
  final int index;
  final Widget child;

  const _AppSwitcher({required this.index, required this.child});

  @override
  State<_AppSwitcher> createState() => _AppSwitcherState();
}

class _AppSwitcherState extends State<_AppSwitcher> {
  int _direction = 1;

  @override
  void didUpdateWidget(_AppSwitcher old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _direction = widget.index > old.index ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: AppMotion.big,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (current, previous) =>
            Stack(children: [...previous, ?current]),
        transitionBuilder: (child, animation) {
          if (reduced) return FadeTransition(opacity: animation, child: child);
          final incoming = child.key == widget.child.key;
          final from = Offset(
            incoming ? _direction.toDouble() : -_direction.toDouble(),
            0,
          );
          return SlideTransition(
            position: Tween(begin: from, end: Offset.zero).animate(animation),
            child: ScaleTransition(
              scale: Tween(begin: 0.88, end: 1.0).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Tilts the phone in 3D toward the cursor.
class _TiltOnHover extends StatefulWidget {
  final Widget child;

  const _TiltOnHover({required this.child});

  @override
  State<_TiltOnHover> createState() => _TiltOnHoverState();
}

class _TiltOnHoverState extends State<_TiltOnHover> {
  Offset _tilt = Offset.zero;

  void _onHover(PointerHoverEvent e, Size size) {
    final dx = (e.localPosition.dx / size.width - 0.5) * 2;
    final dy = (e.localPosition.dy / size.height - 0.5) * 2;
    setState(() => _tilt = Offset(dx.clamp(-1, 1), dy.clamp(-1, 1)));
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return widget.child;
    const maxAngle = 0.12; // ~7 degrees

    return LayoutBuilder(
      builder: (context, constraints) {
        return MouseRegion(
          onHover: (e) => _onHover(e, context.size ?? Size.zero),
          onExit: (_) => setState(() => _tilt = Offset.zero),
          child: RepaintBoundary(
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(end: _tilt),
              duration: const Duration(milliseconds: 220),
              curve: AppMotion.settle,
              builder: (context, t, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateX(-t.dy * maxAngle)
                  ..rotateY(t.dx * maxAngle),
                child: child,
              ),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
