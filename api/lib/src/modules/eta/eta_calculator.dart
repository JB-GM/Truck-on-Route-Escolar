import 'dart:math' as math;

/// Velocidad promedio acordada en specs/02-contrato.md (`AVG_SPEED_KMH`).
const double avgSpeedKmh = 10;

/// Una posición con más de 120 segundos se considera antigua (`stale`).
const Duration staleAfter = Duration(seconds: 120);

const double _earthRadiusM = 6371008.8;

/// Punto de un servicio, con su estado de atención.
class EtaPoint {
  const EtaPoint({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.sequence,
    required this.status,
  });

  final String id;
  final double latitude;
  final double longitude;
  final int sequence;

  /// `pending`, `attended` o `skipped`.
  final String status;
}

/// Última posición del servicio. `progress` (0..1) lo calcula el módulo de
/// recorridos por distancia sobre el trazado.
class EtaPosition {
  const EtaPosition({required this.progress, required this.recordedAt});

  final double progress;
  final DateTime recordedAt;
}

/// Elemento de `eta_by_point` en GET /public/routes/{id}.
class PointEta {
  const PointEta({required this.pointId, required this.etaMinutes});

  final String pointId;
  final int? etaMinutes;

  Map<String, Object?> toJson() => {
    'point_id': pointId,
    'eta_minutes': etaMinutes,
  };
}

/// `true` si no hay posición o si `recordedAt` tiene más de 120 segundos.
bool isStale(EtaPosition? position, DateTime now) {
  if (position == null) {
    return true;
  }
  return now.toUtc().difference(position.recordedAt.toUtc()) > staleAfter;
}

/// Calcula la llegada aproximada, en minutos redondeados hacia arriba, a cada
/// punto del servicio. Usa la distancia pendiente sobre el trazado (no la
/// línea recta ni el índice de vértice) y [speedKmh].
///
/// Devuelve `null` para todos los puntos si el servicio no está `active`
/// (por ejemplo, `paused`), si no hay posición o si es antigua; y `null` para
/// los puntos atendidos u omitidos. Un punto pendiente que el camión ya pasó
/// devuelve 0. El resultado sigue el orden de `sequence`.
///
/// [path] es la lista de pares `[longitude, latitude]` del servicio.
List<PointEta> calculateEtaByPoint({
  required List<List<double>> path,
  required List<EtaPoint> points,
  required String serviceStatus,
  required EtaPosition? position,
  required DateTime now,
  double speedKmh = avgSpeedKmh,
}) {
  if (speedKmh <= 0) {
    throw ArgumentError.value(speedKmh, 'speedKmh', 'debe ser mayor que 0');
  }
  final ordered = [...points]..sort((a, b) => a.sequence.compareTo(b.sequence));
  final canEstimate =
      serviceStatus == 'active' && !isStale(position, now) && path.length >= 2;
  if (!canEstimate) {
    return [
      for (final point in ordered)
        PointEta(pointId: point.id, etaMinutes: null),
    ];
  }

  final cumulative = cumulativeDistances(path);
  final current = position!.progress.clamp(0.0, 1.0) * cumulative.last;
  final metersPerMinute = speedKmh * 1000 / 60;
  var fromSegment = 0;
  var fromT = 0.0;
  final result = <PointEta>[];
  for (final point in ordered) {
    // Cada punto se busca a partir del anterior para respetar el orden del
    // recorrido en rutas de ida y vuelta o que pasan dos veces por una calle.
    final projection = _projectOnPath(
      path,
      cumulative,
      point.latitude,
      point.longitude,
      fromSegment,
      fromT,
    );
    fromSegment = projection.segment;
    fromT = projection.t;
    if (point.status != 'pending') {
      result.add(PointEta(pointId: point.id, etaMinutes: null));
      continue;
    }
    final remaining = math.max(0.0, projection.distanceAlong - current);
    // El margen evita que un error de redondeo convierta 6,0 en 7 minutos.
    final minutes = (remaining / metersPerMinute - 1e-9).ceil();
    result.add(PointEta(pointId: point.id, etaMinutes: math.max(0, minutes)));
  }
  return result;
}

/// Distancia acumulada en metros desde el inicio del trazado hasta cada vértice.
List<double> cumulativeDistances(List<List<double>> path) {
  final cumulative = <double>[0];
  for (var i = 1; i < path.length; i++) {
    cumulative.add(cumulative.last + haversineMeters(path[i - 1], path[i]));
  }
  return cumulative;
}

/// Distancia en metros entre dos pares `[longitude, latitude]`.
double haversineMeters(List<double> a, List<double> b) {
  final lat1 = _radians(a[1]);
  final lat2 = _radians(b[1]);
  final dLat = lat2 - lat1;
  final dLon = _radians(b[0] - a[0]);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
  return 2 * _earthRadiusM * math.asin(math.min(1, math.sqrt(h)));
}

double _radians(double degrees) => degrees * math.pi / 180;

class _Projection {
  const _Projection(this.segment, this.t, this.offset, this.distanceAlong);

  final int segment;
  final double t;
  final double offset;
  final double distanceAlong;
}

/// Proyecta el punto sobre el segmento más cercano a partir de
/// [fromSegment]/[fromT], con aproximación plana local por segmento.
_Projection _projectOnPath(
  List<List<double>> path,
  List<double> cumulative,
  double latitude,
  double longitude,
  int fromSegment,
  double fromT,
) {
  _Projection? best;
  for (var i = fromSegment; i < path.length - 1; i++) {
    final a = path[i];
    final b = path[i + 1];
    final k = math.cos(_radians(a[1]));
    final dx = (b[0] - a[0]) * k;
    final dy = b[1] - a[1];
    final px = (longitude - a[0]) * k;
    final py = latitude - a[1];
    final length2 = dx * dx + dy * dy;
    var t = length2 == 0 ? 0.0 : (px * dx + py * dy) / length2;
    t = t.clamp(i == fromSegment ? fromT : 0.0, 1.0);
    final offset = math.sqrt(
      math.pow(px - t * dx, 2) + math.pow(py - t * dy, 2),
    );
    if (best == null || offset < best.offset) {
      final along = cumulative[i] + t * (cumulative[i + 1] - cumulative[i]);
      best = _Projection(i, t, offset, along);
    }
  }
  return best!;
}
