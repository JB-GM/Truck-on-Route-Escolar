import 'dart:convert';
import 'dart:math' as math;

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/modules/identity/driver_profile.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_controller.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_models.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_repository.dart';
import 'package:truck_on_route_api/src/modules/operations/service_rules.dart';

import '../support/tokens.dart';

// Identificadores y coordenadas ficticios de prueba.
const _serviceId = '00000000-0000-4000-8000-000000000001';
const _pointA = '00000000-0000-4000-8000-0000000000a1';
const _pointB = '00000000-0000-4000-8000-0000000000b2';
const _driverId = '00000000-0000-4000-8000-0000000000d1';
const _otherDriverId = '00000000-0000-4000-8000-0000000000d2';
const _metersPerDegree = 6371008.8 * math.pi / 180;

List<double> _north(double meters) => [-99.1, 19.4 + meters / _metersPerDegree];

ServiceRecord _service(ServiceStatus status, {PositionRecord? position}) =>
    ServiceRecord(
      id: _serviceId,
      routeId: '00000000-0000-4000-8000-0000000000e1',
      truckId: '00000000-0000-4000-8000-0000000000f1',
      driverId: _driverId,
      serviceDate: '2026-12-03',
      status: status,
      revision: 1,
      path: [_north(0), _north(1000)],
      points: [
        ServicePointRecord(
          id: _pointA,
          name: 'Punto de prueba A',
          latitude: _north(300)[1],
          longitude: -99.1,
          sequence: 1,
          status: PointStatus.pending,
        ),
        ServicePointRecord(
          id: _pointB,
          name: 'Punto de prueba B',
          latitude: _north(800)[1],
          longitude: -99.1,
          sequence: 2,
          status: PointStatus.pending,
        ),
      ],
      position: position,
    );

/// Repositorio en memoria con un solo servicio.
class FakeRepository implements OperationsRepository {
  FakeRepository(this.service);

  ServiceRecord? service;
  final notices = <String>[];
  bool failing = false;

  @override
  String get timeZone => 'America/Mexico_City';

  void _check() {
    if (failing) throw StateError('SELECT secreto FROM services');
  }

  @override
  Future<ServiceRecord?> findAssignment(String driverId) async {
    _check();
    return service?.driverId == driverId ? service : null;
  }

  @override
  Future<ServiceRecord?> findService(String serviceId) async {
    _check();
    return service?.id == serviceId ? service : null;
  }

  @override
  Future<bool> transition({
    required String serviceId,
    required ServiceStatus from,
    required ServiceStatus to,
    required String notice,
  }) async {
    final current = service!;
    if (current.status != from) return false;
    service = _copy(current, status: to);
    notices.add(notice);
    return true;
  }

  @override
  Future<bool> savePosition(String serviceId, PositionRecord position) async {
    final current = service!;
    final last = current.position;
    if (current.status != ServiceStatus.active ||
        (last != null && !last.recordedAt.isBefore(position.recordedAt))) {
      return false;
    }
    service = _copy(current, position: position);
    return true;
  }

  @override
  Future<ServicePointRecord?> updatePoint({
    required String serviceId,
    required String pointId,
    required PointStatus status,
    String? reason,
  }) async {
    final current = service!;
    final old = current.point(pointId);
    if (old == null) return null;
    final updated = ServicePointRecord(
      id: old.id,
      name: old.name,
      latitude: old.latitude,
      longitude: old.longitude,
      sequence: old.sequence,
      status: status,
      reason: reason,
    );
    service = _copy(
      current,
      points: [for (final p in current.points) p.id == pointId ? updated : p],
    );
    return updated;
  }

  ServiceRecord _copy(
    ServiceRecord s, {
    ServiceStatus? status,
    PositionRecord? position,
    List<ServicePointRecord>? points,
  }) => ServiceRecord(
    id: s.id,
    routeId: s.routeId,
    truckId: s.truckId,
    driverId: s.driverId,
    serviceDate: s.serviceDate,
    status: status ?? s.status,
    revision: s.revision,
    path: s.path,
    points: points ?? s.points,
    position: position ?? s.position,
  );
}

void main() {
  final verifier = JwtVerifier(
    issuer: testIssuer,
    audience: testAudience,
    keyStore: testKeyStore(),
    clock: () => testNow,
  );
  final driverToken = signedToken(claims(sub: 'sub-chofer-1'));
  final otherDriverToken = signedToken(claims(sub: 'sub-chofer-2'));
  final adminToken = signedToken(
    claims(sub: 'sub-admin', roles: ['administrador']),
  );

  late FakeRepository repository;
  late OperationsController controller;

  void setUpWith(ServiceRecord? service) {
    repository = FakeRepository(service);
    controller = OperationsController(
      verifier: verifier,
      repository: repository,
      clock: () => testNow,
      loadDriver: (sub) async => switch (sub) {
        'sub-chofer-1' => const DriverProfile(
          id: _driverId,
          keycloakId: 'sub-chofer-1',
          username: 'chofer.prueba1',
          name: 'Chofer de prueba',
          phone: '0000000000',
          active: true,
        ),
        'sub-chofer-2' => const DriverProfile(
          id: _otherDriverId,
          keycloakId: 'sub-chofer-2',
          username: 'chofer.prueba2',
          name: 'Otro chofer de prueba',
          phone: '0000000000',
          active: true,
        ),
        _ => null,
      },
    );
  }

  Future<Response> send(
    String method,
    String path, {
    String? token,
    Object? body,
  }) async => (await controller.handle(
    Request(
      method,
      Uri.parse('http://localhost/api/v1/$path'),
      headers: {if (token != null) 'authorization': 'Bearer $token'},
      body: body == null ? null : jsonEncode(body),
    ),
  ))!;

  Future<Object?> json(Response response) async =>
      jsonDecode(await response.readAsString());

  Map<String, Object?> position(
    double meters, {
    Duration after = Duration.zero,
  }) => {
    'latitude': _north(meters)[1],
    'longitude': -99.1,
    'recorded_at': testNow.add(after).toIso8601String(),
  };

  setUp(() => setUpWith(_service(ServiceStatus.scheduled)));

  test('ignora rutas que no le corresponden', () async {
    final other = Request('GET', Uri.parse('http://localhost/api/v1/me'));
    expect(await controller.handle(other), isNull);
    final wrongMethod = Request(
      'GET',
      Uri.parse('http://localhost/api/v1/services/$_serviceId/start'),
    );
    expect(await controller.handle(wrongMethod), isNull);
  });

  group('asignación', () {
    test('sin token 401 y administrador 403', () async {
      expect((await send('GET', 'driver/assignment')).statusCode, 401);
      expect(
        (await send('GET', 'driver/assignment', token: adminToken)).statusCode,
        403,
      );
    });

    test('el chofer ve solo su recorrido del día', () async {
      final response = await send(
        'GET',
        'driver/assignment',
        token: driverToken,
      );
      expect(response.statusCode, 200);
      final body = await json(response) as Map;
      expect(body['id'], _serviceId);
      expect(body['status'], 'scheduled');
      expect((body['points'] as List).length, 2);

      final other = await send(
        'GET',
        'driver/assignment',
        token: otherDriverToken,
      );
      expect(other.statusCode, 200);
      expect(await json(other), isNull);
    });

    test('chofer sin perfil recibe 403', () async {
      final token = signedToken(claims(sub: 'sub-desconocido'));
      expect(
        (await send('GET', 'driver/assignment', token: token)).statusCode,
        403,
      );
    });
  });

  group('acciones', () {
    test('el chofer asignado inicia y publica un aviso', () async {
      final response = await send(
        'POST',
        'services/$_serviceId/start',
        token: driverToken,
        body: {},
      );
      expect(response.statusCode, 200);
      expect((await json(response) as Map)['status'], 'active');
      expect(repository.notices, ['El recorrido está en curso']);
    });

    test('repetir iniciar no duplica el aviso', () async {
      await send('POST', 'services/$_serviceId/start', token: driverToken);
      final again = await send(
        'POST',
        'services/$_serviceId/start',
        token: driverToken,
      );
      expect(again.statusCode, 200);
      expect(repository.notices, hasLength(1));
    });

    test('otro chofer recibe 403 en un servicio ajeno', () async {
      final response = await send(
        'POST',
        'services/$_serviceId/start',
        token: otherDriverToken,
      );
      expect(response.statusCode, 403);
      expect(repository.service!.status, ServiceStatus.scheduled);
    });

    test('el administrador puede pausar pero no iniciar', () async {
      expect(
        (await send(
          'POST',
          'services/$_serviceId/start',
          token: adminToken,
        )).statusCode,
        403,
      );
      setUpWith(_service(ServiceStatus.active));
      final pause = await send(
        'POST',
        'services/$_serviceId/pause',
        token: adminToken,
        body: {'reason': 'Incidente en la calle'},
      );
      expect(pause.statusCode, 200);
      expect(repository.service!.status, ServiceStatus.paused);
    });

    test('transición no permitida responde 409', () async {
      final response = await send(
        'POST',
        'services/$_serviceId/complete',
        token: driverToken,
      );
      expect(response.statusCode, 409);
      expect(
        ((await json(response) as Map)['error'] as Map)['code'],
        'conflict',
      );
    });

    test('pausar sin motivo o con campos extra responde 400', () async {
      setUpWith(_service(ServiceStatus.active));
      expect(
        (await send(
          'POST',
          'services/$_serviceId/pause',
          token: driverToken,
        )).statusCode,
        400,
      );
      expect(
        (await send(
          'POST',
          'services/$_serviceId/pause',
          token: driverToken,
          body: {'reason': 'Descarga', 'status': 'active'},
        )).statusCode,
        400,
      );
    });

    test('recorrido inexistente o id inválido responde 404', () async {
      expect(
        (await send(
          'POST',
          'services/00000000-0000-4000-8000-000000000099/start',
          token: driverToken,
        )).statusCode,
        404,
      );
      expect(
        (await send(
          'POST',
          'services/no-es-uuid/start',
          token: driverToken,
        )).statusCode,
        404,
      );
    });
  });

  group('posición', () {
    test('guarda la posición y calcula el avance', () async {
      setUpWith(_service(ServiceStatus.active));
      final response = await send(
        'PUT',
        'services/$_serviceId/position',
        token: driverToken,
        body: position(500),
      );
      expect(response.statusCode, 200);
      final body = await json(response) as Map;
      expect(body['progress'] as num, closeTo(0.5, 0.01));
      expect(repository.service!.position, isNotNull);
    });

    test('durante la pausa se rechaza con 409', () async {
      setUpWith(_service(ServiceStatus.paused));
      final response = await send(
        'PUT',
        'services/$_serviceId/position',
        token: driverToken,
        body: position(500),
      );
      expect(response.statusCode, 409);
      expect(repository.service!.position, isNull);
    });

    test('posición vieja, futura o incorrecta se rechaza', () async {
      setUpWith(
        _service(
          ServiceStatus.active,
          position: PositionRecord(
            latitude: _north(400)[1],
            longitude: -99.1,
            recordedAt: testNow,
            progress: 0.4,
          ),
        ),
      );
      Future<int> put(Object body) async => (await send(
        'PUT',
        'services/$_serviceId/position',
        token: driverToken,
        body: body,
      )).statusCode;

      expect(await put(position(450)), 409);
      expect(await put(position(450, after: const Duration(minutes: 5))), 400);
      expect(await put({...position(450), 'latitude': 95}), 400);
      expect(await put({...position(450), 'speed': 10}), 400);
      expect(await put(position(450, after: const Duration(minutes: 1))), 200);
    });

    test('otro chofer no puede enviar posición', () async {
      setUpWith(_service(ServiceStatus.active));
      final response = await send(
        'PUT',
        'services/$_serviceId/position',
        token: otherDriverToken,
        body: position(500),
      );
      expect(response.statusCode, 403);
    });
  });

  group('puntos', () {
    test('omitido requiere motivo y atendido no', () async {
      setUpWith(_service(ServiceStatus.active));
      final skippedWithoutReason = await send(
        'PATCH',
        'services/$_serviceId/points/$_pointB',
        token: driverToken,
        body: {'status': 'skipped'},
      );
      expect(skippedWithoutReason.statusCode, 400);

      final attended = await send(
        'PATCH',
        'services/$_serviceId/points/$_pointA',
        token: driverToken,
        body: {'status': 'attended'},
      );
      expect(attended.statusCode, 200);
      expect((await json(attended) as Map)['status'], 'attended');

      final skipped = await send(
        'PATCH',
        'services/$_serviceId/points/$_pointB',
        token: driverToken,
        body: {'status': 'skipped', 'reason': 'Calle cerrada'},
      );
      expect(skipped.statusCode, 200);
      expect((await json(skipped) as Map)['reason'], 'Calle cerrada');
    });

    test('punto inexistente responde 404', () async {
      setUpWith(_service(ServiceStatus.active));
      final response = await send(
        'PATCH',
        'services/$_serviceId/points/00000000-0000-4000-8000-000000000999',
        token: driverToken,
        body: {'status': 'attended'},
      );
      expect(response.statusCode, 404);
    });
  });

  test('un fallo de la base responde 503 sin exponer detalles', () async {
    repository.failing = true;
    final response = await send('GET', 'driver/assignment', token: driverToken);
    expect(response.statusCode, 503);
    expect(await response.readAsString(), isNot(contains('secreto')));
  });
}
