import 'dart:math' as math;

import '../eta/eta_calculator.dart';

/// Lógica pura de la consulta pública (spec 40, specs/02-contrato.md):
/// validar parámetros, filtrar y ordenar rutas, y construir el JSON público.
///
/// No accede a la base de datos. El repositorio que lea servicios active/paused
/// se añadirá cuando existan las tablas de catálogo (tarea 1) y posiciones
/// (tarea 3). Este archivo decide **qué** se publica: nunca driver_id,
/// keycloak_id, teléfono del chofer ni motivo de punto omitido.

const double _earthRadiusMeters = 6371008.8;

/// Error de validación que el controlador traducirá a 400 validation_error.
class PublicRoutesValidationError implements Exception {
  const PublicRoutesValidationError(this.message);

  /// Mensaje en español, sin datos internos.
  final String message;

  @override
  String toString() => 'PublicRoutesValidationError: $message';
}

/// Parámetros de `GET /public/routes?search=&latitude=&longitude=`.
class PublicRoutesQuery {
  const PublicRoutesQuery({this.search, this.latitude, this.longitude});

  /// Lee los parámetros de la URL. Lanza [PublicRoutesValidationError] si las
  /// coordenadas no vienen juntas, no son numéricas o están fuera de rango.
  factory PublicRoutesQuery.parse(Map<String, String> parameters) {
    final search = parameters['search']?.trim();
    final rawLatitude = parameters['latitude']?.trim();
    final rawLongitude = parameters['longitude']?.trim();
    final hasLatitude = rawLatitude != null && rawLatitude.isNotEmpty;
    final hasLongitude = rawLongitude != null && rawLongitude.isNotEmpty;
    if (hasLatitude != hasLongitude) {
      throw const PublicRoutesValidationError(
        'latitude y longitude deben enviarse juntas',
      );
    }
    double? latitude;
    double? longitude;
    if (hasLatitude) {
      latitude = double.tryParse(rawLatitude);
      longitude = double.tryParse(rawLongitude!);
      if (latitude == null ||
          longitude == null ||
          !latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        throw const PublicRoutesValidationError('Coordenadas inválidas');
      }
    }
    if (search != null && search.length > 100) {
      throw const PublicRoutesValidationError(
        'search admite hasta 100 caracteres',
      );
    }
    return PublicRoutesQuery(
      search: search == null || search.isEmpty ? null : search,
      latitude: latitude,
      longitude: longitude,
    );
  }

  final String? search;
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;
}

/// Punto copiado en el servicio, tal como lo leerá el repositorio.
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

  /// `pending`, `attended` o `skipped`.
  final String status;

  /// Motivo interno de omisión; **no** se publica.
  final String? reason;
}

/// Última posición guardada del servicio.
class ServicePositionRecord {
  const ServicePositionRecord({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.progress,
  });

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final double progress;
}

/// Servicio con su ruta, tal como lo devolverá el repositorio.
///
/// Incluye campos privados (p. ej. [driverId]) porque existen en la tabla
/// `services`; el presentador se encarga de no publicarlos.
class PublicServiceRecord {
  const PublicServiceRecord({
    required this.routeId,
    required this.routeName,
    required this.serviceId,
    required this.status,
    required this.truckLabel,
    required this.revision,
    required this.path,
    required this.points,
    required this.position,
    this.driverId,
  });

  final String routeId;
  final String routeName;
  final String serviceId;

  /// scheduled, active, paused, completed o cancelled.
  final String status;
  final String truckLabel;
  final int revision;

  /// Pares `[longitude, latitude]` copiados en el servicio.
  final List<List<double>> path;
  final List<ServicePointRecord> points;
  final ServicePositionRecord? position;

  /// Privado: nunca aparece en la respuesta pública.
  final String? driverId;

  bool get isPublic => status == 'active' || status == 'paused';
}

/// Construye `{"items": [...]}` para `GET /public/routes`.
///
/// Solo rutas con servicio active/paused. Filtra por nombre sin distinguir
/// mayúsculas. Con coordenadas calcula `distance_m` al trazado y ordena por
/// distancia; sin coordenadas, `distance_m` es null y ordena por nombre.
Map<String, Object?> buildPublicRouteList(
  Iterable<PublicServiceRecord> services,
  PublicRoutesQuery query,
) {
  final search = query.search?.toLowerCase();
  final items = <({PublicServiceRecord service, double? distance})>[
    for (final service in services)
      if (service.isPublic &&
          (search == null || service.routeName.toLowerCase().contains(search)))
        (
          service: service,
          distance: query.hasLocation
              ? distanceToPathMeters(
                  service.path,
                  query.latitude!,
                  query.longitude!,
                )
              : null,
        ),
  ];
  int byName(
    ({PublicServiceRecord service, double? distance}) a,
    ({PublicServiceRecord service, double? distance}) b,
  ) => a.service.routeName.toLowerCase().compareTo(
    b.service.routeName.toLowerCase(),
  );
  items.sort(
    query.hasLocation
        ? (a, b) {
            final byDistance = a.distance!.compareTo(b.distance!);
            return byDistance != 0 ? byDistance : byName(a, b);
          }
        : byName,
  );
  return {
    'items': [
      for (final item in items)
        {
          'id': item.service.routeId,
          'name': item.service.routeName,
          'distance_m': item.distance == null
              ? null
              : (item.distance! * 10).roundToDouble() / 10,
          'service': {
            'id': item.service.serviceId,
            'status': item.service.status,
            'truck_label': item.service.truckLabel,
          },
        },
    ],
  };
}

/// Construye el cuerpo de `GET /public/routes/{id}`.
///
/// Devuelve null si el servicio no está active/paused (el controlador
/// responderá 404). `stale` y `eta_by_point` usan el módulo de ETA (tarea 5).
Map<String, Object?>? buildPublicRouteDetail(
  PublicServiceRecord service,
  DateTime now,
) {
  if (!service.isPublic) return null;
  final points = [...service.points]
    ..sort((a, b) => a.sequence.compareTo(b.sequence));
  final position = service.position;
  final etaPosition = position == null
      ? null
      : EtaPosition(
          progress: position.progress,
          recordedAt: position.recordedAt,
        );
  final eta = calculateEtaByPoint(
    path: service.path,
    points: [
      for (final point in points)
        EtaPoint(
          id: point.id,
          latitude: point.latitude,
          longitude: point.longitude,
          sequence: point.sequence,
          status: point.status,
        ),
    ],
    serviceStatus: service.status,
    position: etaPosition,
    now: now,
  );
  return {
    'id': service.routeId,
    'name': service.routeName,
    'path': [
      for (final vertex in service.path) [vertex[0], vertex[1]],
    ],
    'points': [
      for (final point in points)
        {
          'id': point.id,
          'name': point.name,
          'latitude': point.latitude,
          'longitude': point.longitude,
          'sequence': point.sequence,
          'status': point.status,
        },
    ],
    'service': {
      'id': service.serviceId,
      'status': service.status,
      'truck_label': service.truckLabel,
      'revision': service.revision,
      'position': position == null
          ? null
          : {
              'latitude': position.latitude,
              'longitude': position.longitude,
              'recorded_at': position.recordedAt.toUtc().toIso8601String(),
              'progress': position.progress,
            },
      'stale': isStale(etaPosition, now),
      'eta_by_point': [for (final item in eta) item.toJson()],
    },
  };
}

/// Distancia mínima en metros desde un punto al trazado `[longitude,
/// latitude]`, con aproximación plana local por segmento (como el módulo ETA).
double distanceToPathMeters(
  List<List<double>> path,
  double latitude,
  double longitude,
) {
  if (path.isEmpty) {
    throw ArgumentError.value(path, 'path', 'El trazado está vacío');
  }
  if (path.length == 1) {
    return haversineMeters(path.first, [longitude, latitude]);
  }
  var best = double.infinity;
  for (var i = 0; i < path.length - 1; i++) {
    final a = path[i];
    final b = path[i + 1];
    final k = math.cos(a[1] * math.pi / 180);
    final dx = (b[0] - a[0]) * k;
    final dy = b[1] - a[1];
    final px = (longitude - a[0]) * k;
    final py = latitude - a[1];
    final length2 = dx * dx + dy * dy;
    final t = length2 == 0
        ? 0.0
        : ((px * dx + py * dy) / length2).clamp(0.0, 1.0);
    final offsetDegrees = math.sqrt(
      math.pow(px - t * dx, 2) + math.pow(py - t * dy, 2),
    );
    best = math.min(best, offsetDegrees * math.pi / 180 * _earthRadiusMeters);
  }
  return best;
}
