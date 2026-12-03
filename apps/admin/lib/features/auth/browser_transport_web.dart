import 'dart:js_interop';

import 'browser_transport.dart';

@JS('window.location.href')
external String get _href;
@JS('window.location.assign')
external void _navigate(String uri);
@JS('window.history.replaceState')
external void _replace(JSAny? data, String title, String uri);
@JS('window.sessionStorage.getItem')
external String? _get(String key);
@JS('window.sessionStorage.setItem')
external void _set(String key, String value);
@JS('window.sessionStorage.removeItem')
external void _remove(String key);

BrowserTransport createBrowserTransport() => _WebBrowserTransport();

class _WebBrowserTransport implements BrowserTransport {
  static const _key = 'truck-auth:pkce-pending';
  @override
  Uri get currentUri => Uri.parse(_href);
  @override
  String? readPending() => _get(_key);
  @override
  void writePending(String value) => _set(_key, value);
  @override
  void clearPending() => _remove(_key);
  @override
  void navigate(Uri uri) => _navigate(uri.toString());
  @override
  void replaceLocation(Uri uri) => _replace(null, '', uri.toString());
}
