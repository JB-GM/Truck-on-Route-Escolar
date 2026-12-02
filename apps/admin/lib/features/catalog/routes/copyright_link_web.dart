import 'dart:js_interop';

@JS('window.open')
external void _open(String url, String target, String features);

void openOsmCopyright() => _open(
  'https://www.openstreetmap.org/copyright',
  '_blank',
  'noopener,noreferrer',
);
