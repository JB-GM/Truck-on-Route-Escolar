import 'dart:async';

import 'package:flutter/foundation.dart';

import 'notice.dart';

/// Obtiene los avisos: datos de ejemplo ahora, GET /public/notices después.
typedef NoticesLoader = Future<List<Notice>> Function();

/// Intervalo acordado en specs/50-comunicacion.md.
const noticesRefreshInterval = Duration(seconds: 60);

/// Estado de la lista de avisos con refresco periódico.
class NoticesController extends ChangeNotifier {
  NoticesController(this._load);

  final NoticesLoader _load;
  List<Notice> _notices = const [];
  bool _loading = false;
  bool _failed = false;
  Timer? _timer;
  bool _disposed = false;

  /// Del más reciente al más antiguo.
  List<Notice> get notices => _notices;
  bool get isLoading => _loading;

  /// La última actualización falló; se conservan los avisos anteriores.
  bool get hasError => _failed;
  bool get isAutoRefreshing => _timer != null;

  Future<void> refresh() async {
    if (_loading || _disposed) return;
    _loading = true;
    _notify();
    try {
      final items = await _load();
      _notices = List.unmodifiable(
        [...items]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      );
      _failed = false;
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      _notify();
    }
  }

  /// Refresca cada 60 segundos hasta [stopAutoRefresh] o [dispose].
  void startAutoRefresh() {
    _timer?.cancel();
    _timer = Timer.periodic(noticesRefreshInterval, (_) => refresh());
  }

  void stopAutoRefresh() {
    _timer?.cancel();
    _timer = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopAutoRefresh();
    super.dispose();
  }
}
