import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../data/portfolio_data.dart';
import '../theme/app_theme.dart';
import 'responsive_section.dart';
import 'reveal.dart';
import 'package:url_launcher/link.dart';
import '../services/sfx.dart';
import 'section_header.dart';
import 'web_link.dart';

class Article {
  final String title;
  final String url;
  final String platform;

  /// Other platforms the same piece is cross-posted to.
  final List<String> alsoOn;
  final String snippet;
  final int readMinutes;
  final String date;

  const Article({
    required this.title,
    required this.url,
    required this.platform,
    this.alsoOn = const [],
    required this.snippet,
    required this.readMinutes,
    required this.date,
  });

  factory Article.fromJson(Map<String, dynamic> json) => Article(
    title: json['title'] as String,
    url: json['url'] as String,
    platform: json['platform'] as String,
    alsoOn: [for (final p in json['alsoOn'] as List? ?? const []) p as String],
    snippet: json['snippet'] as String? ?? '',
    readMinutes: json['readMinutes'] as int? ?? 1,
    date: json['date'] as String? ?? '',
  );

  bool isOn(String p) => platform == p || alsoOn.contains(p);

  /// Articles come from assets/articles.json, written at build time by
  /// tool/fetch_articles.dart.
  static Future<List<Article>> load() async {
    final raw = await rootBundle.loadString('assets/articles.json');
    final list = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in list) Article.fromJson(item as Map<String, dynamic>),
    ];
  }
}

/// A short pick of technical articles (the ones my resume features, then
/// the newest) as an index of rows, with links to read the rest on the
/// blogs. Below them, a few personal essays in the same row style.
class WritingSection extends StatefulWidget {
  const WritingSection({super.key});

  /// How many articles to show before "read the rest".
  static const shownCount = 6;

  /// Featured first, in this order (matched by title).
  static const featured = [
    'Designing a Scalable, High-Performance Real-Time Social Feed with Flutter',
    'The Selfie Was Fine. The Pixels Were Sideways.',
    'The OTP Boxes That Would Not Let Go',
  ];

  /// The featured posts, then the newest others, up to [shownCount].
  static List<Article> pick(List<Article> all) {
    final byTitle = {for (final a in all) a.title: a};
    final picked = <Article>[
      for (final t in featured)
        if (byTitle[t] != null) byTitle[t]!,
    ];
    for (final a in all) {
      if (picked.length >= shownCount) break;
      if (!picked.contains(a)) picked.add(a);
    }
    return picked;
  }

  @override
  State<WritingSection> createState() => _WritingSectionState();
}

class _WritingSectionState extends State<WritingSection> {
  late final Future<List<Article>> _articles = Article.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _articles,
      builder: (context, snapshot) {
        final articles = snapshot.data ?? const <Article>[];
        const personal = PersonalPostsData.posts;
        if (articles.isEmpty && personal.isEmpty) {
          return const SizedBox.shrink();
        }
        final shown = WritingSection.pick(articles);

        return ResponsiveSection(
          top: AppSpacing.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                index: '05',
                label: 'Writing',
                title: 'Notes from the desk',
                caption:
                    'Things I figured out the hard way, written down so you don’t have to.',
              ),
              if (articles.isNotEmpty) ...[
                const _ListLabel(
                  'On the record',
                  'A few favourites. Flutter, mostly.',
                ),
                Reveal(
                  child: _RowList(
                    previews: [for (final a in shown) a.snippet],
                    rows: [
                      for (final a in shown)
                        _WritingRow(
                          key: ValueKey(a.url),
                          url: a.url,
                          date: _monthYear(a.date),
                          title: a.title,
                          blurb: a.snippet,
                          meta:
                              '${[a.platform, ...a.alsoOn].join(' + ')} · '
                              '${a.readMinutes} min read',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _MoreLink(
                      label: 'Read all my posts on Daily Flutters',
                      url: ProfileData.blogUrl,
                      primary: true,
                    ),
                    const _MoreLink(
                      label: 'Coder Legion',
                      url: 'https://coderlegion.com/user/damolanelson',
                    ),
                  ],
                ),
              ],
              if (personal.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxl),
                const _ListLabel(
                  'Off the clock',
                  'Personal essays on Medium. Not about code at all.',
                ),
                Reveal(
                  child:
                      AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width)
                      // Phones: swipe through the essays side by side.
                      ? SizedBox(
                          height: 440,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            itemCount: personal.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: AppSpacing.md),
                            itemBuilder: (_, i) =>
                                _PersonalPhone(post: personal[i], index: i),
                          ),
                        )
                      : Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.lg,
                          children: [
                            for (var i = 0; i < personal.length; i++)
                              _PersonalPhone(post: personal[i], index: i),
                          ],
                        ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// '2026-08-14' → 'Aug 2026'.
String _monthYear(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return '';
  final m = int.tryParse(parts[1]);
  if (m == null || m < 1 || m > 12) return '';
  return '${_months[m - 1]} ${parts[0]}';
}

/// 'APR 2024' → 'Apr 2024'.
String _titleCaseMonth(String s) => s.isEmpty
    ? s
    : s
          .split(' ')
          .map((w) {
            if (w.length < 2 || int.tryParse(w) != null) return w;
            return '${w[0]}${w.substring(1).toLowerCase()}';
          })
          .join(' ');

/// A small heading over a list, one step under the section title.
class _ListLabel extends StatelessWidget {
  final String title;
  final String detail;

  const _ListLabel(this.title, this.detail);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppText.display.copyWith(
              fontSize: 28,
              letterSpacing: AppText.tracking(28),
            ),
          ),
          const SizedBox(height: 6),
          Text(detail, style: AppText.bodyMuted.copyWith(fontSize: 15)),
        ],
      ),
    );
  }
}

/// Rows between hairlines, closed with one at the bottom.
/// Rows between hairlines, closed with one at the bottom.
///
/// With [previews] (desktop only), hovering a row shows a small card near
/// the cursor with that piece's opening lines. The card glides after the
/// mouse rather than snapping to it, and fades between rows.
class _RowList extends StatefulWidget {
  final List<Widget> rows;
  final List<String>? previews;

  const _RowList({required this.rows, this.previews});

  @override
  State<_RowList> createState() => _RowListState();
}

class _RowListState extends State<_RowList> {
  int? _hovered;
  Offset _pointer = Offset.zero;

  static const _cardWidth = 320.0;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    final previews = isMobile || AppMotion.reduced(context)
        ? null
        : widget.previews;

    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.rows.length; i++)
          previews == null
              ? widget.rows[i]
              : MouseRegion(
                  onEnter: (_) => setState(() => _hovered = i),
                  onExit: (_) {
                    if (_hovered == i) setState(() => _hovered = null);
                  },
                  child: widget.rows[i],
                ),
        Container(height: 1, color: AppColors.line),
      ],
    );
    if (previews == null) return list;

    final text = _hovered == null ? '' : previews[_hovered!];
    return _PreviewScope(
      child: LayoutBuilder(
        builder: (context, box) {
          // Right of and below the cursor, kept inside the list's width.
          final target = Offset(
            (_pointer.dx + 28).clamp(0.0, box.maxWidth - _cardWidth),
            _pointer.dy + 20,
          );
          return MouseRegion(
            onHover: (e) => setState(() => _pointer = e.localPosition),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                list,
                TweenAnimationBuilder<Offset>(
                  tween: Tween(end: target),
                  duration: const Duration(milliseconds: 380),
                  curve: AppMotion.ease,
                  builder: (context, at, child) =>
                      Positioned(left: at.dx, top: at.dy, child: child!),
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      duration: AppMotion.hover,
                      curve: AppMotion.ease,
                      opacity: _hovered == null || text.isEmpty ? 0 : 1,
                      child: AnimatedScale(
                        duration: AppMotion.big,
                        curve: AppMotion.ease,
                        scale: _hovered == null ? 0.96 : 1,
                        alignment: Alignment.topLeft,
                        child: _PreviewCard(text: text, width: _cardWidth),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Tells rows in a preview list to leave the opening lines to the card.
class _PreviewScope extends InheritedWidget {
  const _PreviewScope({required super.child});

  static bool on(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PreviewScope>() != null;

  @override
  bool updateShouldNotify(_PreviewScope oldWidget) => false;
}

class _PreviewCard extends StatelessWidget {
  final String text;
  final double width;

  const _PreviewCard({required this.text, required this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('OPENING LINES', style: AppText.label.copyWith(fontSize: 10)),
          const SizedBox(height: 8),
          // Swap text with a quick fade as the card moves between rows.
          AnimatedSwitcher(
            duration: AppMotion.hover,
            child: Text(
              text,
              key: ValueKey(text),
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: AppText.body.copyWith(fontSize: 14, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }
}

/// One piece of writing: date in a left column, title and a line of what
/// it's about, where it lives and how long it takes. The whole row links.
class _WritingRow extends StatelessWidget {
  final String url;
  final String date;
  final String title;
  final String blurb;
  final String meta;

  const _WritingRow({
    super.key,
    required this.url,
    required this.date,
    required this.title,
    required this.blurb,
    required this.meta,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(MediaQuery.sizeOf(context).width);
    return WebLink(
      url: url,
      semanticLabel: title,
      builder: (context, hover) {
        final arrow = AnimatedSlide(
          duration: AppMotion.hover,
          offset: Offset(hover ? 0.2 : 0, hover ? -0.2 : 0),
          child: Icon(
            Icons.north_east_rounded,
            size: 18,
            color: hover ? AppColors.text : AppColors.textMuted,
          ),
        );
        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Text(
                '$date · $meta',
                style: AppText.bodyMuted.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 6),
            ],
            AnimatedDefaultTextStyle(
              duration: AppMotion.hover,
              style: AppText.heading.copyWith(
                fontSize: isMobile ? 18 : 20,
                color: hover ? Colors.white : AppColors.text,
              ),
              child: Text(title),
            ),
            if (blurb.isNotEmpty &&
                (isMobile || !_PreviewScope.on(context))) ...[
              const SizedBox(height: 6),
              Text(
                blurb,
                maxLines: isMobile ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodyMuted.copyWith(fontSize: 15, height: 1.5),
              ),
            ],
          ],
        );
        return Container(
          padding: EdgeInsets.symmetric(vertical: isMobile ? 18 : 22),
          decoration: const BoxDecoration(
            color: Colors.transparent, // whole row is the hit target
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: isMobile
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: body),
                    const SizedBox(width: AppSpacing.sm),
                    arrow,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          date,
                          style: AppText.bodyMuted.copyWith(
                            fontSize: 14,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: body),
                    const SizedBox(width: AppSpacing.lg),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        meta,
                        style: AppText.bodyMuted.copyWith(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: arrow,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _MoreLink extends StatelessWidget {
  final String label;
  final String url;
  final bool primary;

  const _MoreLink({
    required this.label,
    required this.url,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return WebLink(
      url: url,
      semanticLabel: label,
      builder: (context, hover) => AnimatedContainer(
        duration: AppMotion.hover,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          // Primary matches the site's one filled button: a white pill.
          color: primary
              ? (hover ? Colors.white : AppColors.text)
              : (hover ? AppColors.raised : Colors.transparent),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: primary ? AppColors.text : AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: AppText.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: primary ? AppColors.night : AppColors.text,
                ),
              ),
            ),
            const SizedBox(width: 6),
            AnimatedSlide(
              offset: Offset(hover ? 0.25 : 0, 0),
              duration: AppMotion.hover,
              curve: AppMotion.spring,
              child: Icon(
                Icons.arrow_forward,
                size: 16,
                color: primary ? AppColors.night : AppColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A personal Medium essay, shown as a screenshot of the article on a
/// phone. Fanned out like phones left on a desk; straightens and lifts on
/// hover, and a click opens the post.
class _PersonalPhone extends StatefulWidget {
  final PersonalPost post;
  final int index;

  const _PersonalPhone({required this.post, required this.index});

  @override
  State<_PersonalPhone> createState() => _PersonalPhoneState();
}

class _PersonalPhoneState extends State<_PersonalPhone> {
  static const _width = 220.0;
  static const _height = 400.0;
  static const _tilts = [-0.006, 0.004, -0.003]; // in turns

  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final reduced = AppMotion.reduced(context);

    return Semantics(
      link: true,
      label: '${p.title}, personal essay on Medium',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: Link(
          uri: Uri.parse(p.url),
          target: LinkTarget.blank,
          builder: (context, followLink) => GestureDetector(
            onTap: () {
              Sfx.play(Sound.click);
              followLink?.call();
            },
            child: SizedBox(
              width: _width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedRotation(
                    turns: _hover || reduced ? 0 : _tilts[widget.index % 3],
                    duration: AppMotion.big,
                    curve: AppMotion.spring,
                    child: AnimatedSlide(
                      offset: Offset(0, _hover && !reduced ? -0.03 : 0),
                      duration: AppMotion.hover,
                      curve: AppMotion.spring,
                      child: _phone(p),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    p.title,
                    style: AppText.heading.copyWith(fontSize: 17, height: 1.25),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_titleCaseMonth(p.date)} · ${p.readMinutes} min read',
                    style: AppText.bodyMuted.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _phone(PersonalPost p) {
    return AnimatedContainer(
      duration: AppMotion.hover,
      width: _width,
      height: _height,
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: _hover
              ? AppColors.textMuted
              : Colors.white.withValues(alpha: 0.14),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: _hover ? 40 : 24,
            offset: Offset(0, _hover ? 22 : 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Loads only once the phone comes near the screen: these sit at
            // the bottom of the page and used to compete with the engine
            // download at startup.
            _LazyImage(
              asset: p.image,
              semanticLabel: 'Screenshot of ${p.title} on Medium',
            ),
            // Fade the bottom so the article reads as "keep going".
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, 0.35),
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, AppColors.night],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: AnimatedContainer(
                  duration: AppMotion.hover,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _hover ? AppColors.text : AppColors.raised,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Read on Medium ↗',
                    style: AppText.body.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _hover ? AppColors.night : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An asset image that isn't requested until its spot is about to scroll
/// into view; it then fades in. Until then the space holds the phone's
/// surface colour.
class _LazyImage extends StatefulWidget {
  final String asset;
  final String semanticLabel;

  const _LazyImage({required this.asset, required this.semanticLabel});

  @override
  State<_LazyImage> createState() => _LazyImageState();
}

class _LazyImageState extends State<_LazyImage> {
  final _key = UniqueKey();
  bool _load = false;

  @override
  Widget build(BuildContext context) {
    if (!_load) {
      return VisibilityDetector(
        key: _key,
        onVisibilityChanged: (info) {
          if (info.visibleFraction > 0 && mounted) setState(() => _load = true);
        },
        child: const ColoredBox(color: AppColors.surface),
      );
    }
    return Image.asset(
      widget.asset,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      semanticLabel: widget.semanticLabel,
      frameBuilder: (context, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: AppMotion.big,
              curve: AppMotion.ease,
              child: child,
            ),
    );
  }
}
