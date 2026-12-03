/// Reglas del recorrido del chofer (spec 30 y specs/02-contrato.md).
///
/// Solo contiene lógica pura: no lee la base de datos ni publica endpoints.
/// Los endpoints de recorridos la usarán cuando existan el middleware JWT
/// (tarea 2) y las tablas de servicios (migración 021).
library;

/// Estados de un servicio, con los valores exactos del contrato.
enum ServiceStatus {
  scheduled,
  active,
  paused,
  completed,
  cancelled;

  /// Convierte el texto guardado o recibido en un estado.
  static ServiceStatus parse(String value) => ServiceStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () =>
        throw ArgumentError.value(value, 'value', 'Estado desconocido'),
  );
}

/// Acciones del chofer: POST /services/{id}/start|pause|resume|complete.
enum ServiceAction { start, pause, resume, complete }

/// Estado de atención de un punto del servicio.
enum PointStatus { pending, attended, skipped }

/// Error de regla de negocio con el código HTTP y el cuerpo del contrato.
class ServiceRuleException implements Exception {
  const ServiceRuleException(this.statusCode, this.code, this.message);

  const ServiceRuleException.validation(String message)
    : this(400, 'validation_error', message);

  const ServiceRuleException.conflict(String message)
    : this(409, 'conflict', message);

  final int statusCode;
  final String code;

  /// Descripción en español para el cliente.
  final String message;

  Map<String, Object> toJson() => {
    'error': {'code': code, 'message': message},
  };

  @override
  String toString() => 'ServiceRuleException($statusCode, $code): $message';
}

/// Resultado de aplicar una acción.
class TransitionResult {
  const TransitionResult(this.status, {required this.changed});

  final ServiceStatus status;

  /// `false` si la acción ya estaba aplicada: se devuelve el estado actual
  /// sin repetir efectos (por ejemplo, sin duplicar avisos).
  final bool changed;
}

/// Diferencia máxima permitida hacia el futuro en `recorded_at`.
const Duration maxFutureSkew = Duration(minutes: 2);

/// Aplica una acción del chofer sobre el estado actual.
///
/// Transiciones válidas: scheduled → active, active ↔ paused,
/// active/paused → completed. Repetir una acción ya aplicada no cambia nada.
/// Cualquier otra transición es un conflicto (409).
TransitionResult applyAction(
  ServiceStatus current,
  ServiceAction action, {
  String? reason,
}) {
  switch (action) {
    case ServiceAction.start:
      if (current == ServiceStatus.scheduled) {
        return const TransitionResult(ServiceStatus.active, changed: true);
      }
      if (current == ServiceStatus.active) {
        return TransitionResult(current, changed: false);
      }
    case ServiceAction.pause:
      validateReason(reason);
      if (current == ServiceStatus.active) {
        return const TransitionResult(ServiceStatus.paused, changed: true);
      }
      if (current == ServiceStatus.paused) {
        return TransitionResult(current, changed: false);
      }
    case ServiceAction.resume:
      if (current == ServiceStatus.paused) {
        return const TransitionResult(ServiceStatus.active, changed: true);
      }
      if (current == ServiceStatus.active) {
        return TransitionResult(current, changed: false);
      }
    case ServiceAction.complete:
      if (current == ServiceStatus.active || current == ServiceStatus.paused) {
        return const TransitionResult(ServiceStatus.completed, changed: true);
      }
      if (current == ServiceStatus.completed) {
        return TransitionResult(current, changed: false);
      }
  }
  throw ServiceRuleException.conflict(
    'No se puede ${_actionLabel(action)} un recorrido '
    '${_statusLabel(current)}',
  );
}

/// Valida una posición recibida en PUT /services/{id}/position.
///
/// - Solo se aceptan posiciones con el recorrido activo (409). Así no se
///   guarda el traslado a la descarga durante la pausa.
/// - Coordenadas fuera de rango o `recorded_at` a más de 2 minutos en el
///   futuro son inválidas (400).
/// - Una posición anterior o igual a la última guardada es un conflicto (409).
void validatePosition({
  required ServiceStatus status,
  required double latitude,
  required double longitude,
  required DateTime recordedAt,
  required DateTime now,
  DateTime? lastRecordedAt,
}) {
  if (status != ServiceStatus.active) {
    throw const ServiceRuleException.conflict(
      'Solo se aceptan posiciones con el recorrido en curso',
    );
  }
  if (!latitude.isFinite ||
      !longitude.isFinite ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    throw const ServiceRuleException.validation('Coordenadas inválidas');
  }
  if (recordedAt.isAfter(now.add(maxFutureSkew))) {
    throw const ServiceRuleException.validation(
      'La hora de la posición está en el futuro',
    );
  }
  if (lastRecordedAt != null && !recordedAt.isAfter(lastRecordedAt)) {
    throw const ServiceRuleException.conflict(
      'La posición es anterior o igual a la última guardada',
    );
  }
}

/// Valida PATCH /services/{id}/points/{point_id}.
///
/// Devuelve el motivo normalizado: obligatorio (1–300) si el punto se omite y
/// `null` si se atendió.
String? validatePointUpdate(PointStatus status, String? reason) {
  switch (status) {
    case PointStatus.pending:
      throw const ServiceRuleException.validation(
        'El estado debe ser attended o skipped',
      );
    case PointStatus.attended:
      if (reason != null) {
        throw const ServiceRuleException.validation(
          'Un punto atendido no lleva motivo',
        );
      }
      return null;
    case PointStatus.skipped:
      return validateReason(reason);
  }
}

/// Motivo obligatorio de 1 a 300 caracteres. Devuelve el texto sin espacios
/// sobrantes.
String validateReason(String? reason) {
  final text = reason?.trim() ?? '';
  if (text.isEmpty || text.length > 300) {
    throw const ServiceRuleException.validation(
      'El motivo es obligatorio y debe tener de 1 a 300 caracteres',
    );
  }
  return text;
}

String _actionLabel(ServiceAction action) => switch (action) {
  ServiceAction.start => 'iniciar',
  ServiceAction.pause => 'pausar',
  ServiceAction.resume => 'reanudar',
  ServiceAction.complete => 'finalizar',
};

String _statusLabel(ServiceStatus status) => switch (status) {
  ServiceStatus.scheduled => 'programado',
  ServiceStatus.active => 'en curso',
  ServiceStatus.paused => 'en pausa',
  ServiceStatus.completed => 'finalizado',
  ServiceStatus.cancelled => 'cancelado',
};
