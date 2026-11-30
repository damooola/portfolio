import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/portfolio_data.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';

/// Side projects on narrow screens, as their own block under Work. When
/// Work is side by side, [SideProjectsList] sits in its left column instead
/// and this renders nothing.
class SideProjectsSection extends StatelessWidget {
  const SideProjectsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= AppBreakpoints.tablet) return const SizedBox.shrink();
    return const ResponsiveSection(child: SideProjectsList());
  }
}

/// A small heading, then one row per side project between hairlines:
/// name, one line, what it's built with, and the live link.
class SideProjectsList extends StatelessWidget {
  const SideProjectsList({super.key});

  @override
  Widget build(BuildContext context) {
    const projects = SideProjectsData.projects;
    if (projects.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A real subheading: the section titles' display face, one step down.
        Text(
          'Side projects',
          style: AppText.display.copyWith(
            fontSize: 36,
            letterSpacing: AppText.tracking(36),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Small things, live and clickable.',
          style: AppText.bodyMuted.copyWith(fontSize: 17),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < projects.length; i++)
          Reveal(
            delay: Duration(milliseconds: 60 * i),
            child: _SideProjectRow(project: projects[i]),
          ),
        Container(height: 1, color: AppColors.line),
      ],
    );
  }
}

class _SideProjectRow extends StatefulWidget {
  final SideProject project;

  const _SideProjectRow({required this.project});

  @override
  State<_SideProjectRow> createState() => _SideProjectRowState();
}

class _SideProjectRowState extends State<_SideProjectRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.project;
    return Semantics(
      link: true,
      label: '${p.name}, ${p.host}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () {
            Sfx.play(Sound.click);
            launchUrl(Uri.parse(p.url), webOnlyWindowName: '_blank');
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: const BoxDecoration(
              color: Colors.transparent, // whole row is the hit target
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: AppText.heading.copyWith(fontSize: 18),
                      ),
                    ),
                    AnimatedSlide(
                      duration: AppMotion.hover,
                      offset: Offset(_hover ? 0.2 : 0, _hover ? -0.2 : 0),
                      child: Icon(
                        Icons.north_east_rounded,
                        size: 18,
                        color: _hover ? AppColors.text : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  p.blurb,
                  style: AppText.bodyMuted.copyWith(fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${p.host}  ·  ${p.builtWith.join(' · ')}',
                  style: AppText.bodyMuted.copyWith(
                    fontSize: 13.5,
                    color: _hover ? AppColors.text : AppColors.textMuted,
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
