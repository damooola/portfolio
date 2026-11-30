import 'package:flutter/material.dart';
import 'package:url_launcher/link.dart';

import '../services/sfx.dart';

/// A link that behaves like one on the web: on Flutter web, [Link] puts a
/// real `<a href>` under the widget, so right-click "Open in new tab",
/// middle-click, cmd-click and the URL preview in the status bar all work.
/// A plain GestureDetector + launchUrl gives none of that.
///
/// [builder] gets the hover state so each caller keeps its own look.
class WebLink extends StatefulWidget {
  final String url;
  final Widget Function(BuildContext context, bool hover) builder;

  /// External sites open in a new tab; same-site files (the resume) too,
  /// so the visitor never loses the page.
  final bool newTab;
  final String? semanticLabel;

  const WebLink({
    super.key,
    required this.url,
    required this.builder,
    this.newTab = true,
    this.semanticLabel,
  });

  @override
  State<WebLink> createState() => _WebLinkState();
}

class _WebLinkState extends State<WebLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Link(
      uri: Uri.parse(widget.url),
      target: widget.newTab ? LinkTarget.blank : LinkTarget.self,
      builder: (context, followLink) => Semantics(
        link: true,
        label: widget.semanticLabel,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Sfx.play(Sound.click);
              followLink?.call();
            },
            child: widget.builder(context, _hover),
          ),
        ),
      ),
    );
  }
}
