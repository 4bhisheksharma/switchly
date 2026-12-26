import 'dart:js_interop';

@JS('window.open')
external JSObject? _open(String url, String target, String features);

/// Opens [url] in a new tab.
void openUrl(String url) => _open(url, '_blank', 'noopener');
