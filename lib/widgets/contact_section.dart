import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/portfolio_data.dart';
import '../services/sfx.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'section_header.dart';
import 'web_link.dart';

class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  static Future<void> open(String url) async {
    await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
  }

  static void email() => open('mailto:${ProfileData.email}');

  static Future<void> copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: ProfileData.email));
    Sfx.play(Sound.click);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);

    return ResponsiveSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            index: '06',
            label: 'Contact',
            title: 'Let’s talk',
            caption:
                'Hiring, building something, or just want to argue about '
                'state management? My inbox is open.',
          ),
          Reveal(child: _EmailCard(isMobile: isMobile)),
          const SizedBox(height: AppSpacing.md),
          Reveal(
            delay: const Duration(milliseconds: 80),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _LinkChip(
                  icon: Icons.code,
                  label: 'GitHub',
                  detail: '@${ProfileData.githubHandle}',
                  url: ProfileData.githubUrl,
                ),
                _LinkChip(
                  icon: Icons.work_outline,
                  label: 'LinkedIn',
                  detail: 'Connect',
                  url: ProfileData.linkedinUrl,
                ),
                _LinkChip(
                  icon: Icons.edit_note,
                  label: 'Blog',
                  detail: 'Hashnode',
                  url: ProfileData.blogUrl,
                ),
                _LinkChip(
                  icon: Icons.palette_outlined,
                  label: 'Behance',
                  detail: 'Design',
                  url: ProfileData.behanceUrl,
                ),
                _LinkChip(
                  icon: Icons.description_outlined,
                  label: 'Resume',
                  detail: 'PDF',
                  url: 'assets/${ProfileData.resumeAssetPath}',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Container(height: 1, color: AppColors.line),
          const SizedBox(height: AppSpacing.md),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Built in Flutter, after hours.',
                style: AppText.bodyMuted.copyWith(fontSize: 13),
              ),
              if (isMobile) const SizedBox(height: AppSpacing.xs),
              Text(
                '© ${DateTime.now().year} ${ProfileData.name}',
                style: AppText.bodyMuted.copyWith(fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmailCard extends StatefulWidget {
  final bool isMobile;

  const _EmailCard({required this.isMobile});

  @override
  State<_EmailCard> createState() => _EmailCardState();
}

class _EmailCardState extends State<_EmailCard> {
  bool _hover = false;

  /// Briefly true after a copy: the icon morphs to a check, the label to
  /// "Copied", then both settle back.
  bool _copied = false;
  int _copies = 0;

  Future<void> _copy() async {
    await ContactSection.copyEmail(context);
    if (!mounted) return;
    final copy = ++_copies;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (mounted && copy == _copies) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy email address ${ProfileData.email}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: _copy,
          child: AnimatedContainer(
            duration: AppMotion.hover,
            width: double.infinity,
            padding: EdgeInsets.all(
              widget.isMobile ? AppSpacing.md : AppSpacing.lg,
            ),
            decoration: BoxDecoration(
              color: _hover ? AppColors.raised : AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _hover ? AppColors.textMuted : AppColors.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AnimatedSwitcher(
                      duration: AppMotion.hover,
                      child: Text(
                        _copied ? 'COPIED' : 'EMAIL · CLICK TO COPY',
                        key: ValueKey(_copied),
                        style: AppText.label.copyWith(
                          fontSize: 11,
                          color: _copied ? AppColors.text : null,
                        ),
                      ),
                    ),
                    const Spacer(),
                    AnimatedSwitcher(
                      duration: AppMotion.big,
                      switchInCurve: AppMotion.ease,
                      switchOutCurve: AppMotion.exit,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: ScaleTransition(
                          scale: Tween(begin: 0.6, end: 1.0).animate(a),
                          child: child,
                        ),
                      ),
                      child: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        key: ValueKey(_copied),
                        size: 18,
                        color: _hover || _copied
                            ? AppColors.text
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    ProfileData.email,
                    style: AppText.display.copyWith(
                      fontSize: widget.isMobile ? 30 : 52,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                if (!widget.isMobile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'or press '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.night,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Text(
                              'E',
                              style: AppText.mono.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const TextSpan(text: ' to open your mail app'),
                      ],
                    ),
                    style: AppText.bodyMuted.copyWith(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String detail;
  final String url;

  const _LinkChip({
    required this.icon,
    required this.label,
    required this.detail,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return WebLink(
      url: url,
      semanticLabel: label,
      builder: (context, hover) => AnimatedContainer(
        duration: AppMotion.hover,
        padding: const EdgeInsets.fromLTRB(16, 14, 20, 14),
        decoration: BoxDecoration(
          color: hover ? AppColors.raised : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hover ? AppColors.textMuted : AppColors.line,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: AppColors.text),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            Text(
              detail,
              style: AppText.bodyMuted.copyWith(fontSize: 14, height: 1.2),
            ),
            AnimatedSlide(
              offset: Offset(hover ? 0.3 : 0, 0),
              duration: AppMotion.hover,
              curve: AppMotion.spring,
              child: const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.north_east,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
