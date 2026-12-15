import 'dart:js_interop';

@JS('__heroShell')
external JSBoolean? get _heroShell;

@JS('__shellDone')
external JSFunction? get _shellDone;

/// True when web/index.html already showed the hero and played its
/// entrance, so Flutter should start in the finished state.
bool get heroShellShown => _heroShell?.toDart ?? false;

/// Tells the page Flutter has drawn the real thing, so the HTML hero can
/// fade out over an identical screen.
void shellReady() => _shellDone?.callAsFunction();
