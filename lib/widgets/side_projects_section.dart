import 'package:flutter/material.dart';

import '../data/portfolio_data.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'web_link.dart';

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
          'What I’m building on my own time.',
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

class _SideProjectRow extends StatelessWidget {
  final SideProject project;

  const _SideProjectRow({required this.project});

  @override
  Widget build(BuildContext context) {
    final p = project;
    final url = p.url;
    Widget row(bool hover) => Container(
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
              Text(p.name, style: AppText.heading.copyWith(fontSize: 18)),
              const SizedBox(width: 10),
              // Where it stands: Live, Prototype or In progress.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  p.status.label.toUpperCase(),
                  style: AppText.label.copyWith(fontSize: 9.5),
                ),
              ),
              const Spacer(),
              if (url != null)
                AnimatedSlide(
                  duration: AppMotion.hover,
                  offset: Offset(hover ? 0.2 : 0, hover ? -0.2 : 0),
                  child: Icon(
                    Icons.north_east_rounded,
                    size: 18,
                    color: hover ? AppColors.text : AppColors.textMuted,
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
            '${p.linkText ?? p.note ?? ''}  ·  ${p.builtWith.join(' · ')}',
            style: AppText.bodyMuted.copyWith(
              fontSize: 13.5,
              color: hover ? AppColors.text : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
    // Private work has no link: a plain row, nothing to click.
    if (url == null) return row(false);
    return WebLink(
      url: url,
      semanticLabel: '${p.name}, ${p.linkText}',
      builder: (context, hover) => row(hover),
    );
  }
}
