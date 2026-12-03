import 'dart:math' as math;

import 'service_rules.dart';

/// Distancia máxima permitida entre el nuevo tramo y la última posición, y
/// entre el nuevo tramo y cada punto pendiente (specs/02-contrato.md).
const double detourToleranceMeters = 100;

/// Vértices máximos de un trazado según el contrato.
const int maxPathVertices = 2000;

const double _earthRadiusMeters = 6371008.8;

/// Resultado de aplicar un desvío a un servicio pausado.
class DetourResult {
  const DetourResult({
    required this.path,
    required this.progress,
    required this.revision,
  });

  /// Nuevo trazado del servicio: tramo ya recorrido + nuevo tramo pendiente.
  final List<List<double>> path;

  /// Avance recalculado respecto a la nueva longitud (0 a 1).
  final double progress;

  /// Revisión incrementada; el chofer la recarga antes de reanudar.
  final int revision;
}

/// Aplica un incidente: PATCH /services/{id} con `remaining_path`.
///
/// - Solo con el recorrido en pausa (409 si no).
/// - `remainingPath` tiene al menos dos vértices `[longitude, latitude]`.
/// - Con posición: el nuevo tramo inicia a menos de 100 m de la última
///   posición válida, se conserva el tramo ya recorrido (gris) y se recalcula
///   el avance sobre la nueva longitud.
/// - Sin posición todavía: reemplaza todo el trazado y el avance queda en 0.
/// - El nuevo tramo debe pasar a menos de 100 m de cada punto pendiente. Los
///   puntos atendidos no se tocan: viven en el servicio, no en el trazado.
///
/// No modifica la ruta fija ni otros servicios. El aviso al ciudadano lo
/// genera quien guarde el resultado, en la misma transacción.
DetourResult applyDetour({
  required ServiceStatus status,
  required List<List<double>> path,
  required double progress,
  required int revision,
  required List<List<double>> remainingPath,
  required List<List<double>> pendingPoints,
  List<double>? lastPosition,
}) {
  if (status != ServiceStatus.paused) {
    throw const ServiceRuleException.conflict(
      'El desvío solo se aplica con el recorrido en pausa',
    );
  }
  if (progress.isNaN || progress < 0 || progress > 1) {
    throw ArgumentError.value(progress, 'progress', 'Debe estar entre 0 y 1');
  }
  if (path.length < 2 || !path.every(_isValidVertex)) {
    throw ArgumentError.value(path, 'path', 'Trazado guardado inválido');
  }
  if (remainingPath.length < 2 || !remainingPath.every(_isValidVertex)) {
    throw const ServiceRuleException.validation(
      'El nuevo tramo debe tener al menos dos vértices válidos',
    );
  }
  if (lastPosition != null && !_isValidVertex(lastPosition)) {
    throw ArgumentError.value(
      lastPosition,
      'lastPosition',
      'Posición inválida',
    );
  }

  final plane = _Plane(path.first);
  for (final point in pendingPoints) {
    if (_distanceToPolyline(plane, point, remainingPath) >
        detourToleranceMeters) {
      throw const ServiceRuleException.validation(
        'El nuevo tramo debe pasar por los puntos pendientes',
      );
    }
  }

  final List<List<double>> newPath;
  final double traveledMeters;
  if (lastPosition == null) {
    newPath = [for (final vertex in remainingPath) List.of(vertex)];
    traveledMeters = 0;
  } else {
    if (plane.distance(lastPosition, remainingPath.first) >
        detourToleranceMeters) {
      throw const ServiceRuleException.validation(
        'El nuevo tramo debe iniciar a menos de 100 m de la última posición',
      );
    }
    final prefix = _traveledPrefix(plane, path, progress);
    // 021 no admite vértices consecutivos repetidos: si el nuevo tramo
    // empieza justo donde termina el recorrido, no se duplica ese vértice.
    final joinsExactly = _sameVertex(prefix.last, remainingPath.first);
    newPath = [
      ...prefix,
      for (final vertex in remainingPath.skip(joinsExactly ? 1 : 0))
        List.of(vertex),
    ];
    traveledMeters = _length(plane, prefix);
  }

  if (newPath.length > maxPathVertices) {
    throw const ServiceRuleException.validation(
      'El trazado no puede superar 2000 vértices',
    );
  }
  final total = _length(plane, newPath);
  if (total <= 0) {
    throw const ServiceRuleException.validation(
      'El nuevo tramo no tiene longitud',
    );
  }
  return DetourResult(
    path: newPath,
    progress: (traveledMeters / total).clamp(0.0, 1.0).toDouble(),
    revision: revision + 1,
  );
}

/// Vértices del tramo ya recorrido, terminando en el punto exacto del avance.
List<List<double>> _traveledPrefix(
  _Plane plane,
  List<List<double>> path,
  double progress,
) {
  final traveled = progress * _length(plane, path);
  final prefix = <List<double>>[List.of(path.first)];
  var covered = 0.0;
  for (var i = 1; i < path.length; i++) {
    final segment = plane.distance(path[i - 1], path[i]);
    if (covered + segment <= traveled) {
      prefix.add(List.of(path[i]));
      covered += segment;
      continue;
    }
    final t = segment == 0 ? 0.0 : (traveled - covered) / segment;
    if (t > 0) {
      prefix.add([
        path[i - 1][0] + (path[i][0] - path[i - 1][0]) * t,
        path[i - 1][1] + (path[i][1] - path[i - 1][1]) * t,
      ]);
    }
    break;
  }
  return prefix;
}

double _length(_Plane plane, List<List<double>> path) {
  var total = 0.0;
  for (var i = 1; i < path.length; i++) {
    total += plane.distance(path[i - 1], path[i]);
  }
  return total;
}

double _distanceToPolyline(
  _Plane plane,
  List<double> point,
  List<List<double>> polyline,
) {
  final (px, py) = plane.xy(point);
  var best = double.infinity;
  for (var i = 1; i < polyline.length; i++) {
    final (ax, ay) = plane.xy(polyline[i - 1]);
    final (bx, by) = plane.xy(polyline[i]);
    final dx = bx - ax;
    final dy = by - ay;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : (((px - ax) * dx + (py - ay) * dy) / lengthSquared)
              .clamp(0.0, 1.0)
              .toDouble();
    best = math.min(best, _hypot(px - (ax + t * dx), py - (ay + t * dy)));
  }
  return best;
}

bool _isValidVertex(List<double> vertex) =>
    vertex.length == 2 &&
    vertex[0].isFinite &&
    vertex[1].isFinite &&
    vertex[0] >= -180 &&
    vertex[0] <= 180 &&
    vertex[1] >= -90 &&
    vertex[1] <= 90;

double _hypot(double a, double b) => math.sqrt(a * a + b * b);

bool _sameVertex(List<double> a, List<double> b) =>
    a[0] == b[0] && a[1] == b[1];

/// Proyección local en metros, suficiente para la escala de un municipio.
class _Plane {
  _Plane(List<double> origin)
    : _lon0 = origin[0],
      _lat0 = origin[1],
      _cosLat0 = math.cos(origin[1] * math.pi / 180);

  final double _lon0;
  final double _lat0;
  final double _cosLat0;

  (double, double) xy(List<double> vertex) => (
    (vertex[0] - _lon0) * math.pi / 180 * _earthRadiusMeters * _cosLat0,
    (vertex[1] - _lat0) * math.pi / 180 * _earthRadiusMeters,
  );

  double distance(List<double> a, List<double> b) {
    final (ax, ay) = xy(a);
    final (bx, by) = xy(b);
    return _hypot(bx - ax, by - ay);
  }
}
