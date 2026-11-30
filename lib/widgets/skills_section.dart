import 'package:flutter/material.dart';
import '../data/portfolio_data.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'section_header.dart';
import 'motion.dart';

/// "How I build": capabilities, each with the work that proves it and a
/// link to the live demo that shows it. The grouped toolkit sits under it
/// as a footnote.
class SkillsSection extends StatelessWidget {
  /// Opens a demo in Work (and scrolls there).
  final ValueChanged<DemoKind>? onShowDemo;

  const SkillsSection({super.key, this.onShowDemo});

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    const items = CapabilitiesData.items;

    return ResponsiveSection(
      bottom: AppSpacing.xl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            index: '03',
            label: 'Skills',
            title: 'How I build',
            caption: 'What I’m good at, and the shipped work that proves it.',
          ),
          for (var i = 0; i < items.length; i++)
            Reveal(
              delay: Duration(milliseconds: 40 * (i % 3)),
              child: _CapabilityRow(
                item: items[i],
                compact: isMobile,
                onShowDemo: onShowDemo,
              ),
            ),
          Container(height: 1, color: AppColors.line),
          const SizedBox(height: AppSpacing.xl),
          Reveal(child: _Toolkit(compact: isMobile)),
        ],
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  final Capability item;
  final bool compact;
  final ValueChanged<DemoKind>? onShowDemo;

  const _CapabilityRow({
    required this.item,
    required this.compact,
    this.onShowDemo,
  });

  @override
  Widget build(BuildContext context) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: AppText.display.copyWith(
            fontSize: compact ? 24 : 28,
            letterSpacing: AppText.tracking(28),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          item.line,
          style: AppText.bodyMuted.copyWith(fontSize: 15, height: 1.5),
        ),
      ],
    );
    final demo = item.demo;
    final proof = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.proof,
          style: AppText.body.copyWith(fontSize: 16, height: 1.55),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              item.tools.join('  ·  '),
              style: AppText.bodyMuted.copyWith(fontSize: 13.5),
            ),
            if (demo != null && onShowDemo != null)
              _DemoLink(
                label: 'See the ${demo.label.toLowerCase()} demo',
                onTap: () => onShowDemo!(demo),
              ),
          ],
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.symmetric(vertical: compact ? 22 : 28),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: AppSpacing.sm),
                proof,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 400, child: title),
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: proof),
              ],
            ),
    );
  }
}

/// "See the chat demo →": jumps to Work with that demo open.
class _DemoLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _DemoLink({required this.label, required this.onTap});

  @override
  State<_DemoLink> createState() => _DemoLinkState();
}

class _DemoLinkState extends State<_DemoLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () {
            Sfx.play(Sound.click);
            widget.onTap();
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HoverUnderline(
                hover: _hover,
                child: Text(
                  widget.label,
                  style: AppText.body.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedSlide(
                offset: Offset(0, _hover ? -0.15 : 0),
                duration: AppMotion.hover,
                curve: AppMotion.spring,
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  size: 15,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The full stack as a quiet footnote: grey group label, tools in white.
class _Toolkit extends StatelessWidget {
  final bool compact;

  const _Toolkit({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('TOOLKIT', style: AppText.label),
        const SizedBox(height: AppSpacing.sm),
        for (final (label, tools) in ToolkitData.groups)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: compact
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$label  ',
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                        TextSpan(text: tools.join(', ')),
                      ],
                    ),
                    style: AppText.body.copyWith(fontSize: 14.5),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 400 + AppSpacing.xl,
                        child: Text(
                          label,
                          style: AppText.bodyMuted.copyWith(fontSize: 14.5),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          tools.join(', '),
                          style: AppText.body.copyWith(fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
          ),
      ],
    );
  }
}
