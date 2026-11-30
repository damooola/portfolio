import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Centers content, caps its width on large screens, and scales padding
/// by breakpoint. Wrap every top-level section in this.
///
/// [top] and [bottom] override the default desktop gap (xxl) so spacing can
/// follow content: light sections sit closer to their neighbours, heavy ones
/// get more air. Phones always use the tighter lg rhythm.
class ResponsiveSection extends StatelessWidget {
  final Widget child;
  final Color? background;
  final double? top;
  final double? bottom;

  const ResponsiveSection({
    super.key,
    required this.child,
    this.background,
    this.top,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = AppBreakpoints.isMobile(width);
    final contentWidth = AppBreakpoints.contentWidth(width);

    return Container(
      width: double.infinity,
      color: background,
      // Phones get tighter rhythm: 2 × xl left ~150px gaps that read as the
      // end of the page.
      padding: EdgeInsets.fromLTRB(
        isMobile ? AppSpacing.sm : AppSpacing.xl,
        isMobile ? AppSpacing.lg : (top ?? AppSpacing.xxl),
        isMobile ? AppSpacing.sm : AppSpacing.xl,
        isMobile ? AppSpacing.lg : (bottom ?? AppSpacing.xxl),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
