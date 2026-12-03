import 'dart:math' as math;

/// Radio medio de la Tierra en metros.
const double _earthRadiusMeters = 6371008.8;

/// Diferencia de distancia con la que dos tramos se consideran empatados.
const double _tieMeters = 5;

/// Resultado de proyectar una posición GPS sobre el trazado de un servicio.
class ProgressUpdate {
  const ProgressUpdate({
    required this.progress,
    required this.onRoute,
    required this.distanceToRouteMeters,
  });

  /// Fracción recorrida del trazado, de 0 a 1. Nunca disminuye.
  final double progress;

  /// `false` si la posición quedó fuera del corredor esperado. En ese caso se
  /// conserva el avance anterior y el servicio puede avisar al administrador.
  final bool onRoute;

  /// Distancia en metros al punto candidato más cercano del trazado.
  final double distanceToRouteMeters;
}

/// Cálculo conservador del avance sobre un trazado ordenado (spec 30).
///
/// - El avance se mide por distancia sobre el trazado, no por índice de vértice.
/// - Solo se buscan puntos cercanos al avance anterior, de modo que un cruce o
///   un tramo paralelo no provoca un salto hacia adelante.
/// - El ruido hacia atrás no hace retroceder el avance.
/// - Fuera del corredor (100 m por defecto) se conserva el avance anterior.
class RouteProgress {
  RouteProgress._(
    this._lon0,
    this._lat0,
    this._cosLat0,
    this._xs,
    this._ys,
    this._cumulative,
  );

  /// Crea el cálculo a partir de `path`: pares `[longitude, latitude]` en orden
  /// de recorrido, como define specs/02-contrato.md.
  factory RouteProgress(List<List<double>> path) {
    if (path.length < 2) {
      throw ArgumentError.value(
        path.length,
        'path',
        'Se requieren al menos dos vértices',
      );
    }
    for (final vertex in path) {
      if (vertex.length != 2 || !_validCoordinates(vertex[1], vertex[0])) {
        throw ArgumentError.value(
          vertex,
          'path',
          'Vértice inválido; se espera [longitude, latitude]',
        );
      }
    }
    final lon0 = path.first[0];
    final lat0 = path.map((v) => v[1]).reduce((a, b) => a + b) / path.length;
    final cosLat0 = math.cos(_radians(lat0));
    final xs = <double>[];
    final ys = <double>[];
    for (final vertex in path) {
      xs.add(_radians(vertex[0] - lon0) * _earthRadiusMeters * cosLat0);
      ys.add(_radians(vertex[1] - lat0) * _earthRadiusMeters);
    }
    final cumulative = <double>[0];
    for (var i = 1; i < path.length; i++) {
      cumulative.add(
        cumulative.last + _hypot(xs[i] - xs[i - 1], ys[i] - ys[i - 1]),
      );
    }
    if (cumulative.last <= 0) {
      throw ArgumentError.value(path, 'path', 'El trazado no tiene longitud');
    }
    return RouteProgress._(lon0, lat0, cosLat0, xs, ys, cumulative);
  }

  /// Corredor permitido alrededor del trazado (spec 30).
  static const double defaultCorridorMeters = 100;

  /// Retroceso tolerado al buscar el punto más cercano, por ruido del GPS.
  static const double defaultBackwardToleranceMeters = 30;

  final double _lon0;
  final double _lat0;
  final double _cosLat0;
  final List<double> _xs;
  final List<double> _ys;
  final List<double> _cumulative;

  /// Longitud total del trazado en metros.
  double get totalMeters => _cumulative.last;

  /// Avance máximo creíble desde la última posición guardada.
  static double maxAdvanceFor(Duration elapsed, {double maxSpeedKmh = 60}) {
    if (elapsed.isNegative) return 0;
    return maxSpeedKmh * 1000 / 3600 * elapsed.inMilliseconds / 1000;
  }

  /// Calcula el nuevo avance a partir del avance anterior y una posición.
  ///
  /// `maxAdvanceMeters` limita cuánto puede avanzar respecto al anterior; se
  /// obtiene normalmente con [maxAdvanceFor] y el tiempo entre posiciones.
  ProgressUpdate update({
    required double previousProgress,
    required double latitude,
    required double longitude,
    required double maxAdvanceMeters,
    double corridorMeters = defaultCorridorMeters,
    double backwardToleranceMeters = defaultBackwardToleranceMeters,
  }) {
    if (previousProgress.isNaN ||
        previousProgress < 0 ||
        previousProgress > 1) {
      throw ArgumentError.value(
        previousProgress,
        'previousProgress',
        'Debe estar entre 0 y 1',
      );
    }
    if (!_validCoordinates(latitude, longitude)) {
      throw ArgumentError('Coordenadas inválidas');
    }
    if (!maxAdvanceMeters.isFinite || maxAdvanceMeters < 0) {
      throw ArgumentError.value(
        maxAdvanceMeters,
        'maxAdvanceMeters',
        'Debe ser un número no negativo',
      );
    }

    final previous = previousProgress * totalMeters;
    final low = math.max(0.0, previous - backwardToleranceMeters);
    final high = math.min(totalMeters, previous + maxAdvanceMeters);
    final x = _radians(longitude - _lon0) * _earthRadiusMeters * _cosLat0;
    final y = _radians(latitude - _lat0) * _earthRadiusMeters;

    final candidates = <({double distance, double along})>[];
    double? bestDistance;
    var bestAlong = previous;
    for (var i = 0; i < _xs.length - 1; i++) {
      final start = _cumulative[i];
      final end = _cumulative[i + 1];
      final length = end - start;
      if (length == 0 || end < low || start > high) continue;

      final dx = _xs[i + 1] - _xs[i];
      final dy = _ys[i + 1] - _ys[i];
      final tMin = math.max(0.0, (low - start) / length);
      final tMax = math.min(1.0, (high - start) / length);
      final projected =
          ((x - _xs[i]) * dx + (y - _ys[i]) * dy) / (length * length);
      final t = projected.clamp(tMin, tMax).toDouble();
      final distance = _hypot(x - (_xs[i] + t * dx), y - (_ys[i] + t * dy));
      final along = start + t * length;

      candidates.add((distance: distance, along: along));
      final clearlyCloser =
          bestDistance == null || distance < bestDistance - _tieMeters;
      final tiedButEarlier =
          bestDistance != null &&
          (distance - bestDistance).abs() <= _tieMeters &&
          along < bestAlong;
      if (clearlyCloser || tiedButEarlier) {
        bestDistance = distance;
        bestAlong = along;
      }
    }

    // Una lectura por minuto no demuestra que se recorrió un bucle cercano.
    // Si varios tramos quedan dentro del corredor GPS, se prefiere continuidad
    // con el primero plausible, sin saltar a una vuelta posterior más cercana.
    final plausible =
        candidates.where((c) => c.distance <= corridorMeters).toList()
          ..sort((a, b) => a.along.compareTo(b.along));
    if (plausible.isNotEmpty) {
      final limit = plausible.first.along + corridorMeters * 2;
      final local = plausible.where((c) => c.along <= limit).toList()
        ..sort((a, b) {
          final d = a.distance - b.distance;
          return d.abs() <= _tieMeters
              ? a.along.compareTo(b.along)
              : d.compareTo(0);
        });
      bestDistance = local.first.distance;
      bestAlong = local.first.along;
    }
    // El intervalo [low, high] siempre contiene el avance anterior.
    final distance = bestDistance!;
    if (distance > corridorMeters || bestAlong <= previous) {
      return ProgressUpdate(
        progress: previousProgress,
        onRoute: distance <= corridorMeters,
        distanceToRouteMeters: distance,
      );
    }
    return ProgressUpdate(
      progress: (bestAlong / totalMeters).clamp(0.0, 1.0).toDouble(),
      onRoute: true,
      distanceToRouteMeters: distance,
    );
  }
}

bool _validCoordinates(double latitude, double longitude) =>
    latitude.isFinite &&
    longitude.isFinite &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180;

double _radians(double degrees) => degrees * math.pi / 180;

double _hypot(double a, double b) => math.sqrt(a * a + b * b);
