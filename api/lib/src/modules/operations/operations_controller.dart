import 'dart:convert';

import 'package:postgres/postgres.dart';

import '../../core/database.dart';
import '../identity/drivers_repository.dart';

import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import '../identity/identity_controller.dart' show LoadDriverByKeycloakId;
import 'operations_models.dart';
import 'operations_repository.dart';
import 'route_progress.dart';
import 'service_rules.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);
final _actionRoute = RegExp(
  r'^api/v1/services/([^/]+)/(start|pause|resume|complete)$',
);
final _positionRoute = RegExp(r'^api/v1/services/([^/]+)/position$');
final _pointRoute = RegExp(r'^api/v1/services/([^/]+)/points/([^/]+)$');

/// Aviso público que se publica con cada cambio de estado.
const _notices = {
  ServiceStatus.active: 'El recorrido está en curso',
  ServiceStatus.paused: 'El recorrido está en pausa',
  ServiceStatus.completed: 'El recorrido terminó',
};

/// Recorridos del chofer (tarea 3, spec 30):
///
/// - `GET /api/v1/driver/assignment`
/// - `POST /api/v1/services/{id}/start|pause|resume|complete`
/// - `PUT /api/v1/services/{id}/position`
/// - `PATCH /api/v1/services/{id}/points/{point_id}`
///
/// [handle] devuelve null si la petición no le corresponde, para que el
/// router común siga buscando.
class OperationsController {
  OperationsController({
    required this.verifier,
    required this.loadDriver,
    required this.repository,
    this.database,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final TokenVerifier verifier;
  final LoadDriverByKeycloakId loadDriver;
  final OperationsRepository repository;
  final Database? database;
  final DateTime Function() _clock;

  Future<Response> _inWrite(
    Future<Response> Function(OperationsController) action,
  ) {
    final db = database;
    if (db == null) return action(this);
    return db.write((session) {
      Future<T> bound<T>(Future<T> Function(Session) callback) =>
          callback(session);
      return action(
        OperationsController(
          verifier: verifier,
          loadDriver: DriversRepository(bound).findByKeycloakId,
          repository: OperationsRepository(
            bound,
            timeZone: repository.timeZone,
          ),
          clock: _clock,
        ),
      );
    });
  }

  Future<Response?> handle(Request request) async {
    final path = request.url.path;
    final method = request.method;

    if (path == 'api/v1/driver/assignment' && method == 'GET') {
      return withUser(
        request,
        verifier,
        (user) => _safely(() => _assignment(user)),
        anyOf: const {roleDriver},
      );
    }

    final action = _actionRoute.firstMatch(path);
    if (action != null && method == 'POST') {
      return withUser(
        request,
        verifier,
        (user) => _safely(
          () => _inWrite(
            (controller) => controller._action(
              request,
              user,
              action.group(1)!,
              ServiceAction.values.byName(action.group(2)!),
            ),
          ),
        ),
        anyOf: const {roleDriver, roleAdmin},
      );
    }

    final position = _positionRoute.firstMatch(path);
    if (position != null && method == 'PUT') {
      return withUser(
        request,
        verifier,
        (user) => _safely(
          () => _inWrite(
            (controller) =>
                controller._position(request, user, position.group(1)!),
          ),
        ),
        anyOf: const {roleDriver},
      );
    }

    final point = _pointRoute.firstMatch(path);
    if (point != null && method == 'PATCH') {
      return withUser(
        request,
        verifier,
        (user) => _safely(
          () => _inWrite(
            (controller) => controller._point(
              request,
              user,
              point.group(1)!,
              point.group(2)!,
            ),
          ),
        ),
        anyOf: const {roleDriver},
      );
    }
    return null;
  }

  /// Solo la asignación del día del chofer autenticado; nunca ajenas.
  Future<Response> _assignment(AuthUser user) async {
    final driverId = await _activeDriverId(user);
    if (driverId == null) return forbidden();
    final service = await repository.findAssignment(driverId);
    return jsonResponse(200, service?.toJson());
  }

  /// start y complete: solo el chofer asignado. pause y resume: también el
  /// administrador, por un incidente.
  Future<Response> _action(
    Request request,
    AuthUser user,
    String serviceId,
    ServiceAction action,
  ) async {
    final service = await _findService(serviceId);
    if (service == null) return _notFound();

    final adminMayDoIt =
        action == ServiceAction.pause || action == ServiceAction.resume;
    if (!(adminMayDoIt && user.hasRole(roleAdmin)) &&
        !await _isAssignedDriver(user, service)) {
      return forbidden();
    }

    final body = await _readBody(
      request,
      allowed: action == ServiceAction.pause ? const {'reason'} : const {},
    );
    final reason = body['reason'];
    if (reason != null && reason is! String) {
      throw const ServiceRuleException.validation('El motivo debe ser texto');
    }

    final result = applyAction(
      service.status,
      action,
      reason: reason as String?,
    );
    if (result.changed) {
      await repository.transition(
        serviceId: service.id,
        from: service.status,
        to: result.status,
        notice: _notices[result.status]!,
      );
    }
    final updated = await repository.findService(service.id);
    if (updated == null) return _notFound();
    return jsonResponse(200, updated.toJson());
  }

  /// Guarda la última posición y calcula el avance en el servidor.
  Future<Response> _position(
    Request request,
    AuthUser user,
    String serviceId,
  ) async {
    final service = await _findService(serviceId);
    if (service == null) return _notFound();
    if (!await _isAssignedDriver(user, service)) return forbidden();

    final body = await _readBody(
      request,
      allowed: const {'latitude', 'longitude', 'recorded_at'},
    );
    final latitude = body['latitude'];
    final longitude = body['longitude'];
    final recordedAtText = body['recorded_at'];
    final recordedAt = recordedAtText is String
        ? DateTime.tryParse(recordedAtText)
        : null;
    if (latitude is! num || longitude is! num || recordedAt == null) {
      throw const ServiceRuleException.validation(
        'Se requieren latitude, longitude y recorded_at (ISO 8601)',
      );
    }

    final previous = service.position;
    validatePosition(
      status: service.status,
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      recordedAt: recordedAt,
      now: _clock(),
      lastRecordedAt: previous?.recordedAt,
    );

    final route = RouteProgress(service.path);
    final progress = route.update(
      previousProgress: previous?.progress ?? 0,
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      maxAdvanceMeters: previous == null
          ? route.totalMeters
          : RouteProgress.maxAdvanceFor(
              recordedAt.difference(previous.recordedAt),
            ),
    );
    final saved = PositionRecord(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      recordedAt: recordedAt.toUtc(),
      progress: progress.progress,
    );
    if (!await repository.savePosition(service.id, saved)) {
      throw const ServiceRuleException.conflict(
        'La posición es anterior a la guardada o el recorrido no está activo',
      );
    }
    return jsonResponse(200, saved.toJson());
  }

  /// Marca un punto del servicio como atendido o no atendido.
  Future<Response> _point(
    Request request,
    AuthUser user,
    String serviceId,
    String pointId,
  ) async {
    final service = await _findService(serviceId);
    if (service == null) return _notFound();
    if (!await _isAssignedDriver(user, service)) return forbidden();
    if (service.point(pointId) == null) return _notFound();
    if (service.status != ServiceStatus.active &&
        service.status != ServiceStatus.paused) {
      throw const ServiceRuleException.conflict(
        'Solo se marcan puntos con el recorrido en curso o en pausa',
      );
    }

    final body = await _readBody(request, allowed: const {'status', 'reason'});
    final statusText = body['status'];
    final reason = body['reason'];
    final status = switch (statusText) {
      'attended' => PointStatus.attended,
      'skipped' => PointStatus.skipped,
      _ => PointStatus.pending,
    };
    if (reason != null && reason is! String) {
      throw const ServiceRuleException.validation('El motivo debe ser texto');
    }
    final normalized = validatePointUpdate(status, reason as String?);

    final updated = await repository.updatePoint(
      serviceId: service.id,
      pointId: pointId,
      status: status,
      reason: normalized,
    );
    if (updated == null) return _notFound();
    return jsonResponse(200, updated.toJson());
  }

  Future<ServiceRecord?> _findService(String serviceId) async =>
      _uuid.hasMatch(serviceId) ? repository.findService(serviceId) : null;

  /// Id del perfil del chofer si existe y está activo.
  Future<String?> _activeDriverId(AuthUser user) async {
    if (!user.hasRole(roleDriver)) return null;
    final driver = await loadDriver(user.subject);
    return driver != null && driver.active ? driver.id : null;
  }

  Future<bool> _isAssignedDriver(AuthUser user, ServiceRecord service) async =>
      await _activeDriverId(user) == service.driverId;

  /// Cuerpo JSON como objeto; vacío equivale a `{}`. Campos fuera de
  /// [allowed] se rechazan con 400.
  Future<Map<String, Object?>> _readBody(
    Request request, {
    required Set<String> allowed,
  }) async {
    final text = await request.readAsString();
    if (text.trim().isEmpty) return const {};
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const ServiceRuleException.validation('JSON inválido');
    }
    if (decoded is! Map<String, Object?>) {
      throw const ServiceRuleException.validation('Se esperaba un objeto JSON');
    }
    final unknown = decoded.keys.where((key) => !allowed.contains(key));
    if (unknown.isNotEmpty) {
      throw ServiceRuleException.validation(
        'Campos no permitidos: ${unknown.join(', ')}',
      );
    }
    return decoded;
  }

  /// Convierte reglas de negocio en respuestas del contrato y fallos de la
  /// base en 503, sin exponer SQL ni datos de conexión.
  Future<Response> _safely(Future<Response> Function() action) async {
    try {
      return await action();
    } on ServiceRuleException catch (error) {
      return errorResponse(error.statusCode, error.code, error.message);
    } on Object {
      return errorResponse(
        503,
        'dependency_unavailable',
        'Servicio no disponible, intenta más tarde',
      );
    }
  }

  Response _notFound() =>
      errorResponse(404, 'not_found', 'Recorrido no encontrado');
}
