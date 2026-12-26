import 'main_app.dart' if (dart.library.js_interop) 'landing/main_landing.dart' as entry;

/// Android runs the app. The web build is only a page about it, so none of the app is compiled in.
void main() => entry.main();
