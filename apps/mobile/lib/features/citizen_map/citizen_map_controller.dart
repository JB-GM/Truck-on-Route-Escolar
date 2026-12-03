import 'dart:async';

import 'package:flutter/foundation.dart';

import 'public_route_models.dart';

/// La API respondió 404: la ruta ya no tiene recorrido active/paused.
class PublicRouteNotFound implements Exception {
  const PublicRouteNotFound();
}

/// Carga `GET /public/routes`. La distancia y el orden los decide la API.
typedef RouteListLoader = Future<List<PublicRouteSummary>> Function({
  String? search,
  double? latitude,
  double? longitude,
});

/// Carga `GET /public/routes/{id}`; lanza [PublicRouteNotFound] en 404.
typedef RouteDetailLoader = Future<PublicRouteDetail> Function(String routeId);

enum RouteListStatus { idle, loading, ready, empty, error }

/// Qué puede mostrarse del camión, en orden de prioridad (spec 40).
enum TruckDisplay {
  /// Sin posición: no se coloca el camión en coordenadas falsas.
  noPosition,

  /// En pausa: última posición de recolección y ETA no disponible.
  paused,

  /// Más de 120 s sin actualizar: última posición y "sin actualización".
  stale,

  /// Posición reciente de un recorrido activo.
  live,
}

/// Estado de la pantalla del mapa ciudadano (sin sesión).
///
/// - Consulta cada 60 s solo entre [startPolling] y [stopPolling]; la pantalla
///   los llama al mostrarse/ocultarse y [dispose] cancela el timer.
/// - Si falla la red conserva el último dato e indica desconexión; no inventa
///   movimiento ni calcula ETA.
/// - Si el recorrido termina (404) vuelve al listado.
class CitizenMapController extends ChangeNotifier {
  CitizenMapController({
    required this._loadRoutes,
    required this._loadDetail,
    DateTime Function()? clock,
    this.pollInterval = const Duration(seconds: 60),
  }) : _clock = clock ?? DateTime.now;

  /// Umbral de datos antiguos (specs/02-contrato.md).
  static const staleAfter = Duration(seconds: 120);

  final RouteListLoader _loadRoutes;
  final RouteDetailLoader _loadDetail;
  final DateTime Function() _clock;
  final Duration pollInterval;

  Timer? _timer;
  int _detailRequest = 0;
  int _listRequest = 0;
  bool _disposed = false;
  bool _autoSelected = false;

  RouteListStatus _listStatus = RouteListStatus.idle;
  List<PublicRouteSummary> _routes = const [];
  String _search = '';
  double? _latitude;
  double? _longitude;

  String? _selectedRouteId;
  PublicRouteDetail? _detail;
  bool _detailLoading = false;
  bool _connectionLost = false;
  DateTime? _lastSuccess;
  String? _notice;

  RouteListStatus get listStatus => _listStatus;
  List<PublicRouteSummary> get routes => _routes;
  String get search => _search;
  bool get hasLocation => _latitude != null && _longitude != null;
  String? get selectedRouteId => _selectedRouteId;
  PublicRouteDetail? get detail => _detail;
  bool get detailLoading => _detailLoading;

  /// La última consulta falló; se muestra el último dato recibido.
  bool get connectionLost => _connectionLost;

  /// Momento de la última respuesta correcta de la API.
  DateTime? get lastSuccess => _lastSuccess;

  /// Mensaje informativo, p. ej. cuando el recorrido seleccionado terminó.
  String? get notice => _notice;

  bool get isPolling => _timer != null;

  /// Estado del camión para la UI, o null sin detalle cargado.
  TruckDisplay? get truckDisplay {
    final service = _detail?.service;
    if (service == null) return null;
    final position = service.position;
    if (position == null) return TruckDisplay.noPosition;
    if (service.isPaused) return TruckDisplay.paused;
    final age = _clock().toUtc().difference(position.recordedAt);
    if (service.stale || age > staleAfter) return TruckDisplay.stale;
    return TruckDisplay.live;
  }

  /// ETA de un punto para mostrar; null si no es válida ahora.
  int? etaMinutesFor(String pointId) {
    final display = truckDisplay;
    if (display != TruckDisplay.live) return null;
    return _detail!.service.etaMinutesFor(pointId);
  }

  /// Fija o quita la ubicación del ciudadano (solo en memoria, nunca se envía
  /// a otro lugar que la consulta de cercanía) y recarga el listado.
  Future<void> setLocation(double? latitude, double? longitude) {
    if ((latitude == null) != (longitude == null)) {
      throw ArgumentError('latitude y longitude deben venir juntas');
    }
    _latitude = latitude;
    _longitude = longitude;
    return loadRoutes();
  }

  /// Búsqueda manual por nombre (también cuando se rechaza el GPS).
  Future<void> setSearch(String search) {
    _search = search.trim();
    return loadRoutes();
  }

  /// Carga el listado. La primera vez que hay GPS selecciona la ruta más
  /// cercana (la primera, porque la API ordena por distancia). La ruta elegida
  /// se conserva aunque la búsqueda no la incluya; si su recorrido termina,
  /// [refreshDetail] recibe 404 y vuelve al listado.
  Future<void> loadRoutes() async {
    final request = ++_listRequest;
    _listStatus = RouteListStatus.loading;
    _notify();
    try {
      final routes = await _loadRoutes(
        search: _search.isEmpty ? null : _search,
        latitude: _latitude,
        longitude: _longitude,
      );
      if (_disposed || request != _listRequest) return;
      _routes = routes;
      _listStatus = routes.isEmpty
          ? RouteListStatus.empty
          : RouteListStatus.ready;
      _lastSuccess = _clock().toUtc();
      _connectionLost = false;
      _notify();
      // Selección automática una sola vez; después decide el ciudadano.
      if (!_autoSelected &&
          _selectedRouteId == null &&
          hasLocation &&
          routes.isNotEmpty) {
        _autoSelected = true;
        await selectRoute(routes.first.id);
      }
    } on Object {
      if (_disposed || request != _listRequest) return;
      _listStatus = RouteListStatus.error;
      _connectionLost = true;
      _notify();
    }
  }

  /// Elige una ruta activa del listado y carga su detalle.
  Future<void> selectRoute(String routeId) {
    if (_selectedRouteId != routeId) {
      _selectedRouteId = routeId;
      _detail = null;
      _notice = null;
    }
    return refreshDetail();
  }

  /// Vuelve al listado sin ruta seleccionada.
  void clearSelection() {
    _clearSelection();
    _notify();
  }

  /// Recarga el detalle de la ruta seleccionada.
  Future<void> refreshDetail() async {
    final routeId = _selectedRouteId;
    if (routeId == null) return;
    final request = ++_detailRequest;
    _detailLoading = true;
    _notify();
    try {
      final detail = await _loadDetail(routeId);
      if (_disposed || request != _detailRequest) return;
      _detail = detail;
      _connectionLost = false;
      _lastSuccess = _clock().toUtc();
    } on PublicRouteNotFound {
      if (_disposed || request != _detailRequest) return;
      _clearSelection();
      _notice = 'El recorrido de esta ruta ya no está activo.';
      _detailLoading = false;
      _notify();
      await loadRoutes();
      return;
    } on Object {
      if (_disposed || request != _detailRequest) return;
      // Conservar el último dato e indicar desconexión.
      _connectionLost = true;
    }
    _detailLoading = false;
    _notify();
  }

  /// Inicia la consulta periódica. Llamar al mostrar la pantalla.
  void startPolling() {
    if (_disposed || _timer != null) return;
    _timer = Timer.periodic(pollInterval, (_) => _poll());
  }

  /// Detiene la consulta periódica. Llamar al ocultar o salir de la pantalla.
  void stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _poll() =>
      _selectedRouteId == null ? loadRoutes() : refreshDetail();

  void _clearSelection() {
    _selectedRouteId = null;
    _detail = null;
    _detailLoading = false;
    _detailRequest++;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopPolling();
    super.dispose();
  }
}
