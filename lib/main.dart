import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'data/portfolio_data.dart';
import 'services/page_shell.dart';
import 'services/sfx.dart';
import 'theme/app_theme.dart';
import 'widgets/after_hours_section.dart';
import 'widgets/career_section.dart';
import 'widgets/confetti.dart';
import 'widgets/dn_mark.dart';
import 'widgets/contact_section.dart';
import 'widgets/hero_section.dart';
import 'widgets/nav_bar.dart';
import 'widgets/shortcut_sheet.dart';
import 'widgets/side_projects_section.dart';
import 'widgets/skills_section.dart';
import 'widgets/toast.dart';
import 'widgets/work_section.dart';
import 'widgets/writing_section.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts ship with the site (assets/google_fonts/), so nothing waits on
  // fonts.gstatic.com and text never swaps fonts mid-load.
  GoogleFonts.config.allowRuntimeFetching = false;
  AppMotion.skipEntrance = heroShellShown;
  await Sfx.init();
  runApp(const PortfolioApp());
  // Once the first frame is up and the bundled fonts have landed (so text is
  // in Geist, not a fallback), tell the HTML hero it can fade out.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await GoogleFonts.pendingFonts();
    WidgetsBinding.instance.addPostFrameCallback((_) => shellReady());
    WidgetsBinding.instance.scheduleFrame();
  });
}

class PortfolioApp extends StatelessWidget {
  const PortfolioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Damola Nelson — Flutter Mobile Engineer',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // This is a website: arrows scroll, like Flutter's web defaults, rather
      // than hopping focus between widgets. Spelled out so tests and desktop
      // builds behave like the real site.
      shortcuts: {
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.arrowUp): const ScrollIntent(
          direction: AxisDirection.up,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowDown): const ScrollIntent(
          direction: AxisDirection.down,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): const ScrollIntent(
          direction: AxisDirection.left,
        ),
        const SingleActivator(LogicalKeyboardKey.arrowRight):
            const ScrollIntent(direction: AxisDirection.right),
      },
      home: const PortfolioHome(),
    );
  }
}

class PortfolioHome extends StatefulWidget {
  const PortfolioHome({super.key});

  @override
  State<PortfolioHome> createState() => _PortfolioHomeState();
}

class _PortfolioHomeState extends State<PortfolioHome> {
  final _scrollController = ScrollController();
  final _project = ValueNotifier(0);
  final _workKey = GlobalKey();
  final _careerKey = GlobalKey();
  final _skillsKey = GlobalKey();
  final _afterHoursKey = GlobalKey();
  final _heroNameKey = GlobalKey();
  final _writingKey = GlobalKey();
  final _contactKey = GlobalKey();

  /// Sections below Work are built one per frame after the first frame,
  /// so the first frame (the one people wait for) only lays out the hero
  /// and Work. [_staged] completes once every section exists.
  final _stage = ValueNotifier(0);
  final _staged = Completer<void>();
  static const _stages = 6;

  void _advanceStage(Duration _) {
    if (!mounted) return;
    if (_stage.value < _stages) {
      _stage.value++;
      WidgetsBinding.instance.addPostFrameCallback(_advanceStage);
    } else if (!_staged.isCompleted) {
      _staged.complete();
    }
  }

  /// Nav label of the section on screen, for the nav's current marker.
  final _activeSection = ValueNotifier<String?>(null);

  static const _konami = [
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyB,
    LogicalKeyboardKey.keyA,
  ];
  int _konamiProgress = 0;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    // The demos' code is split into its own file: fetch it as soon as the
    // first frame is up, while the visitor reads the hero.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WorkSection.loadDemos();
      _advanceStage(Duration.zero);
    });
    _scrollController.addListener(_trackSection);
    // Deep links: /#work, /#skills, /#contact jump straight to a section,
    // and /#work-2 opens the second project.
    final fragment = Uri.base.fragment.replaceAll('/', '');
    final project = RegExp(r'^work-(\d)$').firstMatch(fragment);
    if (project != null) {
      _project.value = (int.parse(project.group(1)!) - 1).clamp(
        0,
        ProjectsData.projects.length - 1,
      );
    }
    final target = switch (project != null ? 'work' : fragment) {
      'work' => _workKey,
      'after-hours' || 'trophies' => _afterHoursKey,
      'writing' => _writingKey,
      'skills' => _skillsKey,
      'career' => _careerKey,
      'contact' => _contactKey,
      _ => null,
    };
    if (target != null) {
      // Wait until the lower sections are built, or the target is empty.
      _staged.future.then((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ctx = target.currentContext;
          if (ctx != null) Scrollable.ensureVisible(ctx);
        });
      });
    }
  }

  /// Page-wide keyboard play. Ignored while typing in a field (the OTP
  /// demo), so digits and arrows still go where the visitor expects.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    usingKeyboard.value = true;
    final typing =
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>() !=
        null;
    if (typing) return false;

    final key = event.logicalKey;
    _konamiProgress = key == _konami[_konamiProgress]
        ? _konamiProgress + 1
        : (key == _konami.first ? 1 : 0);
    if (_konamiProgress == _konami.length) {
      _konamiProgress = 0;
      Sfx.play(Sound.ding);
      showConfetti(context);
      DnWordmark.celebrate.value++; // the logo squints happily
      showToast(
        context,
        'Blue is the colour',
        icon: Icons.sports_soccer,
        color: AppColors.blue,
      );
      return true;
    }
    if (_sheetOpen) return false;

    if (key == LogicalKeyboardKey.arrowRight) {
      WorkSection.select(_project, _project.value + 1);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      WorkSection.select(_project, _project.value - 1);
    } else if (key == LogicalKeyboardKey.enter) {
      _scrollTo(_workKey);
    } else if (key == LogicalKeyboardKey.keyE) {
      ContactSection.email();
    } else if (key == LogicalKeyboardKey.keyS) {
      Sfx.toggle();
    } else if (event.character == '?') {
      _sheetOpen = true;
      Sfx.play(Sound.chime);
      showShortcutSheet(context).whenComplete(() => _sheetOpen = false);
    } else {
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _scrollController.dispose();
    _project.dispose();
    _stage.dispose();
    _activeSection.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  /// The current section is the last one whose top has passed a line a
  /// third of the way down the screen. Above Work, nothing is current.
  void _trackSection() {
    final line = MediaQuery.sizeOf(context).height / 3;
    String? current;
    for (final (label, key) in [
      ('Work', _workKey),
      ('Career', _careerKey),
      ('Skills', _skillsKey),
      ('After hours', _afterHoursKey),
      ('Writing', _writingKey),
      ('Contact', _contactKey),
    ]) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= line) current = label;
    }
    // At the very bottom, Contact may never reach the line: count it anyway.
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 4) current = 'Contact';
    _activeSection.value = current;
  }

  void _scrollToTop() => _scrollController.animateTo(
    0,
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeInOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.night,
      extendBodyBehindAppBar: true,
      appBar: NavBar(
        onHome: _scrollToTop,
        scroll: _scrollController,
        heroNameKey: _heroNameKey,
        active: _activeSection,
        links: [
          NavLink('Work', () => _scrollTo(_workKey)),
          NavLink('Career', () => _scrollTo(_careerKey)),
          NavLink('Skills', () => _scrollTo(_skillsKey)),
          NavLink('After hours', () => _scrollTo(_afterHoursKey)),
          NavLink('Writing', () => _scrollTo(_writingKey)),
          NavLink('Contact', () => _scrollTo(_contactKey)),
        ],
        trailing: const [NowPlayingPill(), SoundToggle()],
      ),
      // SelectionArea: text can be selected and copied like on any web
      // page (Flutter web draws to a canvas, so it can't by default).
      body: SelectionArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              const SizedBox(height: 68),
              HeroSection(
                nameKey: _heroNameKey,
                scroll: _scrollController,
                onViewWork: () => _scrollTo(_workKey),
                onContact: () => _scrollTo(_contactKey),
              ),
              KeyedSubtree(
                key: _workKey,
                child: WorkSection(selected: _project),
              ),
              _Staged(stage: _stage, index: 1, child: SideProjectsSection()),
              KeyedSubtree(
                key: _careerKey,
                child: _Staged(stage: _stage, index: 2, child: CareerSection()),
              ),
              KeyedSubtree(
                key: _skillsKey,
                child: _Staged(
                  stage: _stage,
                  index: 3,
                  child: SkillsSection(
                    onShowDemo: (kind) {
                      WorkSection.showDemo(_project, kind);
                      _scrollTo(_workKey);
                    },
                  ),
                ),
              ),
              KeyedSubtree(
                key: _afterHoursKey,
                child: _Staged(
                  stage: _stage,
                  index: 4,
                  child: AfterHoursSection(),
                ),
              ),
              KeyedSubtree(
                key: _writingKey,
                child: _Staged(
                  stage: _stage,
                  index: 5,
                  child: WritingSection(),
                ),
              ),
              KeyedSubtree(
                key: _contactKey,
                child: _Staged(
                  stage: _stage,
                  index: 6,
                  child: ContactSection(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section that appears once the page's build stage reaches [index]:
/// nothing (zero height) before that, the real section after.
class _Staged extends StatelessWidget {
  final ValueListenable<int> stage;
  final int index;
  final Widget child;

  const _Staged({
    required this.stage,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: stage,
    builder: (context, value, child) =>
        value >= index ? child! : const SizedBox.shrink(),
    child: child,
  );
}
