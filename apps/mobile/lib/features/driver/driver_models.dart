/// Estados de un recorrido según specs/02-contrato.md.
enum ServiceStatus {
  scheduled('Programado'),
  active('En curso'),
  paused('En pausa'),
  completed('Finalizado'),
  cancelled('Cancelado');

  const ServiceStatus(this.label);

  /// Texto para la interfaz.
  final String label;
}

/// Estado de atención de un punto del servicio.
enum PointStatus {
  pending('Pendiente'),
  attended('Atendido'),
  skipped('No atendido');

  const PointStatus(this.label);

  /// Texto para la interfaz.
  final String label;
}

/// Punto de recolección copiado en el servicio (id propio del servicio).
class ServicePoint {
  const ServicePoint({
    required this.id,
    required this.name,
    required this.sequence,
    this.status = PointStatus.pending,
    this.reason,
  });

  final String id;
  final String name;
  final int sequence;
  final PointStatus status;

  /// Motivo obligatorio solo cuando el punto no se atendió.
  final String? reason;

  ServicePoint withStatus(PointStatus status, {String? reason}) => ServicePoint(
    id: id,
    name: name,
    sequence: sequence,
    status: status,
    reason: reason,
  );
}

/// Asignación del día del chofer (GET /driver/assignment).
class DriverAssignment {
  const DriverAssignment({
    required this.serviceId,
    required this.serviceDate,
    required this.status,
    required this.points,
  });

  final String serviceId;

  /// Fecha del servicio en formato YYYY-MM-DD.
  final String serviceDate;
  final ServiceStatus status;
  final List<ServicePoint> points;

  DriverAssignment copyWith({
    ServiceStatus? status,
    List<ServicePoint>? points,
  }) => DriverAssignment(
    serviceId: serviceId,
    serviceDate: serviceDate,
    status: status ?? this.status,
    points: points ?? this.points,
  );
}
