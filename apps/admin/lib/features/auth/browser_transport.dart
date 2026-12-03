abstract interface class BrowserTransport {
  Uri get currentUri;
  String? readPending();
  void writePending(String value);
  void clearPending();
  void navigate(Uri uri);
  void replaceLocation(Uri uri);
}
