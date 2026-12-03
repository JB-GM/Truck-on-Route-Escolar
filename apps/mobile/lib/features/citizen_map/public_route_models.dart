/// Modelos de lectura de la consulta pública (specs/02-contrato.md).
///
/// Solo contienen campos de operación: nunca driver_id, keycloak_id ni datos
/// del chofer. Si el JSON no tiene la forma acordada se lanza
/// [FormatException] para que la pantalla muestre un error claro.
library;

/// Estados de un recorrido. La consulta pública solo devuelve active/paused.
enum ServiceStatus {
  scheduled,
  active,
  paused,
  completed,
  cancelled;

  static ServiceStatus parse(Object? value) {
    for (final status in values) {
      if (status.name == value) return status;
    }
    throw FormatException('Estado de recorrido desconocido', value);
  }
}

/// Estado de atención de un punto del recorrido.
enum PointStatus {
  pending,
  attended,
  skipped;

  static PointStatus parse(Object? value) {
    for (final status in values) {
      if (status.name == value) return status;
    }
    throw FormatException('Estado de punto desconocido', value);
  }
}

/// Elemento de `GET /public/routes`.
class PublicRouteSummary {
  const PublicRouteSummary({
    required this.id,
    required this.name,
    required this.distanceMeters,
    required this.service,
  });

  factory PublicRouteSummary.fromJson(Object? json) {
    final map = _map(json, 'ruta');
    return PublicRouteSummary(
      id: _string(map, 'id'),
      name: _string(map, 'name'),
      distanceMeters: _nullableNumber(map, 'distance_m'),
      service: PublicServiceSummary.fromJson(map['service']),
    );
  }

  final String id;
  final String name;

  /// Distancia al trazado calculada por la API; null si no se envió GPS.
  final double? distanceMeters;
  final PublicServiceSummary service;
}

/// Lee la respuesta `{"items": [...]}` de `GET /public/routes`.
List<PublicRouteSummary> parsePublicRouteList(Object? json) {
  final items = _map(json, 'lista de rutas')['items'];
  if (items is! List) {
    throw const FormatException('Falta la lista "items"');
  }
  return List.unmodifiable(items.map(PublicRouteSummary.fromJson));
}

/// Servicio resumido dentro de la lista pública.
class PublicServiceSummary {
  const PublicServiceSummary({
    required this.id,
    required this.status,
    required this.truckLabel,
  });

  factory PublicServiceSummary.fromJson(Object? json) {
    final map = _map(json, 'servicio');
    return PublicServiceSummary(
      id: _string(map, 'id'),
      status: ServiceStatus.parse(map['status']),
      truckLabel: _string(map, 'truck_label'),
    );
  }

  final String id;
  final ServiceStatus status;
  final String truckLabel;
}

/// Respuesta de `GET /public/routes/{id}`.
class PublicRouteDetail {
  const PublicRouteDetail({
    required this.id,
    required this.name,
    required this.path,
    required this.points,
    required this.service,
  });

  factory PublicRouteDetail.fromJson(Object? json) {
    final map = _map(json, 'detalle de ruta');
    final points = map['points'];
    if (points is! List) {
      throw const FormatException('Falta la lista "points"');
    }
    final parsedPoints = points.map(ServicePoint.fromJson).toList()
      ..sort((a, b) => a.sequence.compareTo(b.sequence));
    return PublicRouteDetail(
      id: _string(map, 'id'),
      name: _string(map, 'name'),
      path: _path(map['path']),
      points: List.unmodifiable(parsedPoints),
      service: PublicServiceDetail.fromJson(map['service']),
    );
  }

  final String id;
  final String name;

  /// Pares `[longitude, latitude]` en orden de recorrido.
  final List<List<double>> path;

  /// Puntos del servicio ordenados por `sequence`.
  final List<ServicePoint> points;
  final PublicServiceDetail service;
}

/// Punto de recolección copiado en el servicio.
class ServicePoint {
  const ServicePoint({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.sequence,
    required this.status,
  });

  factory ServicePoint.fromJson(Object? json) {
    final map = _map(json, 'punto');
    final latitude = _number(map, 'latitude');
    final longitude = _number(map, 'longitude');
    _checkCoordinates(latitude, longitude);
    final sequence = map['sequence'];
    if (sequence is! int || sequence < 1) {
      throw FormatException('"sequence" debe ser entero desde 1', sequence);
    }
    final status = map['status'];
    return ServicePoint(
      id: _string(map, 'id'),
      name: _string(map, 'name'),
      latitude: latitude,
      longitude: longitude,
      sequence: sequence,
      status: status == null ? null : PointStatus.parse(status),
    );
  }

  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final int sequence;

  /// Atención del punto si la API la incluye; null si no se envía.
  final PointStatus? status;
}

/// Servicio activo o en pausa dentro del detalle público.
class PublicServiceDetail {
  const PublicServiceDetail({
    required this.id,
    required this.status,
    required this.truckLabel,
    required this.revision,
    required this.position,
    required this.stale,
    required this.etaByPoint,
  });

  factory PublicServiceDetail.fromJson(Object? json) {
    final map = _map(json, 'servicio');
    final revision = map['revision'];
    if (revision is! int || revision < 1) {
      throw FormatException('"revision" debe ser entero desde 1', revision);
    }
    final stale = map['stale'];
    if (stale is! bool) {
      throw FormatException('"stale" debe ser booleano', stale);
    }
    final eta = map['eta_by_point'];
    if (eta is! List) {
      throw const FormatException('Falta la lista "eta_by_point"');
    }
    return PublicServiceDetail(
      id: _string(map, 'id'),
      status: ServiceStatus.parse(map['status']),
      truckLabel: _string(map, 'truck_label'),
      revision: revision,
      position: map['position'] == null
          ? null
          : ServicePosition.fromJson(map['position']),
      stale: stale,
      etaByPoint: List.unmodifiable(eta.map(PointEta.fromJson)),
    );
  }

  final String id;
  final ServiceStatus status;
  final String truckLabel;
  final int revision;

  /// Última posición publicada; null si el camión aún no envía GPS.
  final ServicePosition? position;

  /// true si la posición tiene más de 120 s o no existe (calculado en API).
  final bool stale;
  final List<PointEta> etaByPoint;

  bool get isPaused => status == ServiceStatus.paused;

  /// Avance a dibujar: 0 sin posición, como indica el contrato.
  double get progress => position?.progress ?? 0;

  /// Minutos aproximados al punto, o null si la API no da ETA válida.
  int? etaMinutesFor(String pointId) {
    for (final eta in etaByPoint) {
      if (eta.pointId == pointId) return eta.etaMinutes;
    }
    return null;
  }
}

/// Última posición del camión en el recorrido.
class ServicePosition {
  const ServicePosition({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.progress,
  });

  factory ServicePosition.fromJson(Object? json) {
    final map = _map(json, 'posición');
    final latitude = _number(map, 'latitude');
    final longitude = _number(map, 'longitude');
    _checkCoordinates(latitude, longitude);
    final progress = _number(map, 'progress');
    if (progress < 0 || progress > 1) {
      throw FormatException('"progress" debe estar entre 0 y 1', progress);
    }
    final recordedAt = DateTime.tryParse(_string(map, 'recorded_at'));
    if (recordedAt == null) {
      throw FormatException('"recorded_at" no es ISO 8601', map['recorded_at']);
    }
    return ServicePosition(
      latitude: latitude,
      longitude: longitude,
      recordedAt: recordedAt.toUtc(),
      progress: progress,
    );
  }

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final double progress;
}

/// ETA aproximada de un punto calculada por la API.
class PointEta {
  const PointEta({required this.pointId, required this.etaMinutes});

  factory PointEta.fromJson(Object? json) {
    final map = _map(json, 'ETA');
    final minutes = map['eta_minutes'];
    if (minutes != null && (minutes is! num || minutes < 0)) {
      throw FormatException('"eta_minutes" inválido', minutes);
    }
    return PointEta(
      pointId: _string(map, 'point_id'),
      etaMinutes: (minutes as num?)?.ceil(),
    );
  }

  final String pointId;

  /// null en pausa, sin GPS, con datos antiguos o punto atendido/omitido.
  final int? etaMinutes;
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  if (json is Map) return json.cast<String, Object?>();
  throw FormatException('Se esperaba un objeto de $what', json);
}

String _string(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('"$key" debe ser texto no vacío', value);
}

double _number(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is num && value.isFinite) return value.toDouble();
  throw FormatException('"$key" debe ser numérico', value);
}

double? _nullableNumber(Map<String, Object?> map, String key) =>
    map[key] == null ? null : _number(map, key);

List<List<double>> _path(Object? json) {
  if (json is! List || json.length < 2) {
    throw const FormatException('"path" requiere al menos dos vértices');
  }
  return List.unmodifiable(
    json.map((vertex) {
      if (vertex is! List ||
          vertex.length != 2 ||
          vertex[0] is! num ||
          vertex[1] is! num) {
        throw FormatException(
          'Vértice inválido; se espera [longitude, latitude]',
          vertex,
        );
      }
      final longitude = (vertex[0] as num).toDouble();
      final latitude = (vertex[1] as num).toDouble();
      _checkCoordinates(latitude, longitude);
      return List<double>.unmodifiable([longitude, latitude]);
    }),
  );
}

void _checkCoordinates(double latitude, double longitude) {
  if (!latitude.isFinite ||
      !longitude.isFinite ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    throw FormatException('Coordenadas fuera de rango', [longitude, latitude]);
  }
}
