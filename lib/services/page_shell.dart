/// The instant HTML hero in web/index.html, seen from Flutter.
///
/// On the web the real implementation reads what the page set; elsewhere
/// (tests, desktop builds) there is no shell and nothing to signal.
library;

export 'page_shell_stub.dart'
    if (dart.library.js_interop) 'page_shell_web.dart';
