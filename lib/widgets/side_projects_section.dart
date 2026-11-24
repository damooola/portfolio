import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/portfolio_data.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';

/// A short row of things built on the side, under Work: name, one line,
/// what it's built with, and the live link.
class SideProjectsSection extends StatelessWidget {
  const SideProjectsSection({super.key});

  @override
  Widget build(BuildContext context) {
    const projects = SideProjectsData.projects;
    if (projects.isEmpty) return const SizedBox.shrink();
    return ResponsiveSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                'Side projects',
                style: AppText.heading.copyWith(fontSize: 24),
              ),
              Text(
                'Small things, live and clickable',
                style: AppText.monoLabel.copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, box) {
              const gap = AppSpacing.sm;
              final columns = box.maxWidth >= 980
                  ? 3
                  : (box.maxWidth >= 600 ? 2 : 1);
              final width = ((box.maxWidth - gap * (columns - 1)) / columns)
                  .floorToDouble();
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < projects.length; i++)
                    Reveal(
                      delay: Duration(milliseconds: 60 * i),
                      child: SizedBox(
                        width: width,
                        child: _SideProjectCard(project: projects[i]),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SideProjectCard extends StatefulWidget {
  final SideProject project;

  const _SideProjectCard({required this.project});

  @override
  State<_SideProjectCard> createState() => _SideProjectCardState();
}

class _SideProjectCardState extends State<_SideProjectCard> {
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
          child: AnimatedContainer(
            duration: AppMotion.hover,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: _hover ? AppColors.raised : AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _hover ? AppColors.blue : AppColors.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.name,
                        style: AppText.heading.copyWith(fontSize: 19),
                      ),
                    ),
                    AnimatedSlide(
                      duration: AppMotion.hover,
                      offset: Offset(_hover ? 0.2 : 0, _hover ? -0.2 : 0),
                      child: Icon(
                        Icons.north_east_rounded,
                        size: 18,
                        color: _hover ? AppColors.blue : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  p.blurb,
                  style: AppText.bodyMuted.copyWith(
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final t in p.builtWith)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.night,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Text(
                          t,
                          style: AppText.mono.copyWith(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  p.host,
                  style: AppText.mono.copyWith(
                    fontSize: 12,
                    color: _hover ? AppColors.blue : AppColors.textMuted,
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
