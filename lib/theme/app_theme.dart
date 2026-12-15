import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens for the portfolio site. Keep every color, font, and
/// spacing value here — nothing hardcoded in widgets — so the whole
/// site stays visually consistent and easy to retheme from one place.
///
/// Neutral near-black, white and greys. Blue is for links and focus only;
/// Chelsea blue and gold stay in the playful bits (After Hours, demos).
class AppColors {
  AppColors._();

  static const night = Color(0xFF111111); // page background
  static const surface = Color(0xFF181818); // cards, phone frame body
  static const raised = Color(0xFF222222); // hovered cards, popovers
  static const line = Color(0x1AFFFFFF); // white @ 10% — borders, dividers
  static const text = Color(0xFFEDEDED); // main text
  static const textMuted = Color(0xFF8E8E8E); // captions, labels
  static const blue = Color(0xFF3D6BFF); // accent: links, focus, cursor glow
  static const blueDeep = Color(0xFF034694); // Chelsea royal blue: big fills
  static const gold = Color(0xFFF2C14E); // trophies only
  static const online = Color(0xFF4ADE80); // sync and status dots
}

class AppSpacing {
  AppSpacing._();

  static const xs = 8.0;
  static const sm = 16.0;
  static const md = 24.0;
  static const lg = 40.0;
  static const xl = 64.0;
  static const xxl = 96.0;
}

class AppBreakpoints {
  AppBreakpoints._();

  static const mobile = 600.0;
  static const tablet = 960.0;
  static const desktop = 1200.0;

  static bool isMobile(double width) => width < mobile;
  static bool isTablet(double width) => width >= mobile && width < desktop;
  static bool isDesktop(double width) => width >= desktop;

  /// Max content width so text doesn't stretch edge-to-edge on wide screens.
  static double contentWidth(double width) => width < desktop ? width : desktop;
}

/// One motion language, calm and editorial: a single decelerating curve,
/// no overshoot, a few fixed durations. Fast for hover, slower for page
/// moments. ([spring] and [settle] are kept as names for existing call
/// sites; both now mean the same calm curve.)
class AppMotion {
  AppMotion._();

  static const fast = Duration(milliseconds: 150);
  static const hover = Duration(milliseconds: 200);
  static const big = Duration(milliseconds: 450);
  static const slow = Duration(milliseconds: 800);
  static const stagger = Duration(milliseconds: 70);

  /// Starts quick, lands softly (Material's "emphasized decelerate").
  static const ease = Cubic(0.2, 0.0, 0.0, 1.0);

  /// For things leaving: gentle start, quick finish.
  static const exit = Cubic(0.3, 0.0, 0.8, 0.15);

  static const spring = ease;
  static const settle = ease;

  /// Set at startup when the page's HTML hero already played the entrance
  /// (web/index.html): the Flutter hero and logo then start finished.
  static bool skipEntrance = false;

  /// True when the visitor asked the OS for less motion. Swap movement
  /// for fades when this is on.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

class AppText {
  AppText._();

  /// Bundled glyphs Geist lacks (the Naira sign), tried before Flutter
  /// fetches a whole fallback font from the network.
  static const _fallback = ['NairaSign'];

  /// Hero name, section titles, player-card rating. Medium weight with
  /// tight tracking: big type reads as confident, not loud.
  static TextStyle get display => GoogleFonts.geist(
    color: AppColors.text,
    fontWeight: FontWeight.w500,
    height: 1.0,
    letterSpacing: -0.5,
  ).copyWith(fontFamilyFallback: _fallback);

  static TextStyle get heading => GoogleFonts.geist(
    color: AppColors.text,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: -0.3,
  ).copyWith(fontFamilyFallback: _fallback);

  /// Big type wants tighter tracking than small type.
  static double tracking(double size) => -size * 0.04;

  static TextStyle get body => GoogleFonts.geist(
    color: AppColors.text,
    fontWeight: FontWeight.w400,
    height: 1.6,
  ).copyWith(fontFamilyFallback: _fallback);

  static TextStyle get bodyMuted => GoogleFonts.geist(
    color: AppColors.textMuted,
    fontWeight: FontWeight.w400,
    height: 1.6,
  ).copyWith(fontFamilyFallback: _fallback);

  /// Numbers and status lines. Tabular digits so figures line up.
  static TextStyle get mono => GoogleFonts.geistMono(
    color: AppColors.text,
    fontWeight: FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
  ).copyWith(fontFamilyFallback: _fallback);

  /// Small uppercase eyebrow labels in the body face ("LAST WIN",
  /// "LEARNING"). Mono is kept for code-like things only.
  static TextStyle get label => GoogleFonts.geist(
    color: AppColors.textMuted,
    fontWeight: FontWeight.w600,
    fontSize: 11,
    letterSpacing: 0.9,
  ).copyWith(fontFamilyFallback: _fallback);

  /// Mono labels: section indexes ("01 / WORK"), key hints, the shortcut
  /// sheet. Code-ish things, not decoration.
  static TextStyle get monoLabel => GoogleFonts.geistMono(
    color: AppColors.textMuted,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    letterSpacing: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  ).copyWith(fontFamilyFallback: _fallback);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.night,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: Brightness.dark,
      primary: AppColors.blue,
      surface: AppColors.surface,
    ),
    textTheme: GoogleFonts.geistTextTheme(
      ThemeData.dark().textTheme,
    ).apply(fontFamilyFallback: const ['NairaSign']),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.blue,
      selectionColor: AppColors.text.withValues(alpha: 0.25),
    ),
  );
}
