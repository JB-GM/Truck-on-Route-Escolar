import 'service_rules.dart';

/// Última posición guardada de un servicio (`Position` del contrato).
class PositionRecord {
  const PositionRecord({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.progress,
  });

  final double latitude;
  final double longitude;
  final DateTime recordedAt;

  /// Avance de 0 a 1 calculado por el servidor.
  final double progress;

  Map<String, Object?> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'recorded_at': recordedAt.toUtc().toIso8601String(),
    'progress': progress,
  };
}

/// Punto copiado en el servicio, con id propio (no el del catálogo).
class ServicePointRecord {
  const ServicePointRecord({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.sequence,
    required this.status,
    this.reason,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final int sequence;
  final PointStatus status;
  final String? reason;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'sequence': sequence,
    'status': status.name,
    'reason': reason,
  };
}

/// Servicio (recorrido) con su trazado, puntos y última posición.
class ServiceRecord {
  const ServiceRecord({
    required this.id,
    required this.routeId,
    this.routeName,
    this.truckLabel,
    required this.truckId,
    required this.driverId,
    required this.serviceDate,
    required this.status,
    required this.revision,
    required this.path,
    required this.points,
    this.position,
  });

  final String id;
  final String routeId;
  final String? routeName, truckLabel;
  final String truckId;
  final String driverId;

  /// Fecha local del municipio, YYYY-MM-DD.
  final String serviceDate;
  final ServiceStatus status;
  final int revision;

  /// Pares `[longitude, latitude]` en orden de recorrido.
  final List<List<double>> path;
  final List<ServicePointRecord> points;
  final PositionRecord? position;

  ServicePointRecord? point(String pointId) {
    for (final point in points) {
      if (point.id == pointId) return point;
    }
    return null;
  }

  /// Objeto `Service` de specs/02-contrato.md.
  Map<String, Object?> toJson() => {
    'id': id,
    'route_id': routeId,
    if (routeName != null) 'route_name': routeName,
    if (truckLabel != null) 'truck_label': truckLabel,
    'truck_id': truckId,
    'driver_id': driverId,
    'service_date': serviceDate,
    'status': status.name,
    'revision': revision,
    'path': path,
    'points': [for (final point in points) point.toJson()],
    'position': position?.toJson(),
  };
}
