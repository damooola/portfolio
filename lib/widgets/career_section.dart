import 'package:flutter/material.dart';
import '../data/portfolio_data.dart';
import '../theme/app_theme.dart';
import 'hero_section.dart' show PulsingDot;
import 'contact_section.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'section_header.dart';

/// Work history as a vertical log, newest first. The current role gets a
/// live green node.
class CareerSection extends StatelessWidget {
  const CareerSection({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    const roles = CareerData.roles;

    return ResponsiveSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            index: '02',
            label: 'Career',
            title: 'Career log',
            caption: 'Newest first. Dates match my LinkedIn.',
          ),
          for (var i = 0; i < roles.length; i++)
            Reveal(
              delay: Duration(milliseconds: 40 * (i % 3)),
              child: _RoleRow(
                role: roles[i],
                last: i == roles.length - 1,
                compact: isMobile,
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Reveal(
            child: Row(
              children: [
                const Icon(
                  Icons.school_outlined,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    CareerData.education,
                    style: AppText.bodyMuted.copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleRow extends StatefulWidget {
  final Role role;
  final bool last;
  final bool compact;

  const _RoleRow({
    required this.role,
    required this.last,
    required this.compact,
  });

  @override
  State<_RoleRow> createState() => _RoleRowState();
}

class _RoleRowState extends State<_RoleRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.role;
    final dates = '${r.start} — ${r.end}'.toUpperCase();

    // Plain text on the page, no card: the rail already groups each role.
    final card = Padding(
      padding: EdgeInsets.only(
        top: widget.compact ? 14 : 16,
        bottom: widget.compact ? AppSpacing.md : AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.compact) ...[
            Text(dates, style: AppText.monoLabel.copyWith(fontSize: 10)),
            const SizedBox(height: 4),
          ],
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(r.title, style: AppText.heading.copyWith(fontSize: 20)),
              _CompanyName(role: r),
              if (r.current)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.online.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'NOW',
                    style: AppText.mono.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.online,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [?r.product, r.place].join(' · '),
            style: AppText.bodyMuted.copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.xs),
          // No max-width box here: IntrinsicHeight measures through it at
          // full width and the row comes up a line short.
          Text(
            r.summary,
            style: AppText.body.copyWith(
              fontSize: 16,
              height: 1.55,
              color: _hover
                  ? AppColors.text
                  : AppColors.text.withValues(alpha: 0.85),
            ),
          ),
          if (r.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              r.tags.join('  ·  '),
              style: AppText.bodyMuted.copyWith(fontSize: 13.5),
            ),
          ],
        ],
      ),
    );

    // Timeline rail: a node per role joined by a line.
    final rail = SizedBox(
      width: 28,
      child: Column(
        children: [
          const SizedBox(height: 24),
          if (r.current)
            const SizedBox(
              width: 12,
              height: 12,
              child: Center(child: PulsingDot()),
            )
          else
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.night,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.textMuted, width: 2),
              ),
            ),
          if (!widget.last)
            Expanded(
              child: Container(
                width: 2,
                margin: const EdgeInsets.only(top: 6),
                color: AppColors.line,
              ),
            ),
        ],
      ),
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.compact)
              SizedBox(
                width: 170,
                child: Padding(
                  padding: const EdgeInsets.only(top: 20, right: AppSpacing.sm),
                  child: Text(
                    dates,
                    textAlign: TextAlign.right,
                    style: AppText.monoLabel.copyWith(
                      fontSize: 11,
                      color: r.current ? AppColors.text : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            rail,
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: card),
          ],
        ),
      ),
    );
  }
}

/// "@ Company", linked to the company's site when there is one.
class _CompanyName extends StatefulWidget {
  final Role role;

  const _CompanyName({required this.role});

  @override
  State<_CompanyName> createState() => _CompanyNameState();
}

class _CompanyNameState extends State<_CompanyName> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final url = widget.role.url;
    final text = Text(
      'at ${widget.role.company}',
      style: AppText.heading.copyWith(
        fontSize: 20,
        color: _hover ? AppColors.text : AppColors.textMuted,
        decoration: _hover ? TextDecoration.underline : null,
        decorationColor: AppColors.text,
      ),
    );
    if (url == null) return text;
    return Semantics(
      link: true,
      label: '${widget.role.company} website',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: () => ContactSection.open(url),
          child: text,
        ),
      ),
    );
  }
}
