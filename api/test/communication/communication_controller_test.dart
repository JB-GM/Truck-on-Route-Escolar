import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_models.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_repository.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';

const routeA = '11111111-1111-4111-8111-111111111111';
const routeB = '22222222-2222-4222-8222-222222222222';

/// Repositorio en memoria para pruebas; no se usa en producción.
class MemoryRepository implements CommunicationRepository {
  MunicipalityContact? contact;
  List<Notice> notices = [];
  bool fail = false;
  String? lastRouteId;
  int? lastLimit;

  @override
  Future<MunicipalityContact?> findContact() async {
    if (fail) throw StateError('secret: conexión rechazada');
    return contact;
  }

  @override
  Future<List<Notice>> listNotices({
    String? routeId,
    required int limit,
  }) async {
    if (fail) throw StateError('secret: conexión rechazada');
    lastRouteId = routeId;
    lastLimit = limit;
    return [
      for (final notice in notices)
        if (routeId == null || notice.routeId == routeId) notice,
    ];
  }
}

Notice notice(String id, String routeId, int minute) => Notice(
  id: id,
  routeId: routeId,
  message: 'Aviso $id',
  createdAt: DateTime.utc(2026, 12, 3, 14, minute),
);

void main() {
  late MemoryRepository repository;
  late CommunicationController controller;

  setUp(() {
    repository = MemoryRepository();
    controller = CommunicationController(CommunicationService(repository));
  });

  Future<Response?> get(String path, [String method = 'GET']) =>
      controller.handle(Request(method, Uri.parse('http://localhost$path')));

  Future<Map<String, Object?>> body(Response? response) async =>
      jsonDecode(await response!.readAsString()) as Map<String, Object?>;

  group('GET /api/v1/public/contact', () {
    test('sin configurar devuelve 200 con campos null', () async {
      final response = await get('/api/v1/public/contact');
      expect(response!.statusCode, 200);
      expect(response.headers['content-type'], contains('application/json'));
      expect(await body(response), {
        'name': null,
        'email': null,
        'phone': null,
        'whatsapp': null,
      });
    });

    test('devuelve el contacto configurado', () async {
      repository.contact = const MunicipalityContact(
        name: 'Municipio',
        email: 'contacto@example.com',
        phone: '5500000000',
        whatsapp: '+525500000000',
      );
      final json = await body(await get('/api/v1/public/contact'));
      expect(json['email'], 'contacto@example.com');
      expect(json['whatsapp'], '+525500000000');
    });
  });

  group('GET /api/v1/public/notices', () {
    test(
      'lista del más reciente al más antiguo con formato del contrato',
      () async {
        repository.notices = [notice('a', routeA, 1), notice('b', routeB, 5)];
        final response = await get('/api/v1/public/notices');
        expect(response!.statusCode, 200);
        final items = (await body(response))['items']! as List<Object?>;
        expect([for (final item in items) (item! as Map)['id']], ['b', 'a']);
        expect(items.first, {
          'id': 'b',
          'route_id': routeB,
          'message': 'Aviso b',
          'created_at': '2026-12-03T14:05:00.000Z',
        });
        expect(repository.lastLimit, maxPublicNotices);
      },
    );

    test('filtra por route_id y acepta UUID en mayúsculas', () async {
      repository.notices = [notice('a', routeA, 1), notice('b', routeB, 5)];
      final items =
          (await body(
                await get(
                  '/api/v1/public/notices?route_id=${routeA.toUpperCase()}',
                ),
              ))['items']!
              as List<Object?>;
      expect(repository.lastRouteId, routeA);
      expect(items.length, 1);
    });

    test('nunca devuelve más de 100 avisos', () async {
      repository.notices = [
        for (var i = 0; i < 130; i++) notice('n$i', routeA, i % 60),
      ];
      final items =
          (await body(await get('/api/v1/public/notices')))['items']!
              as List<Object?>;
      expect(items.length, maxPublicNotices);
    });

    test('route_id inválido responde 400 validation_error', () async {
      final response = await get('/api/v1/public/notices?route_id=abc');
      expect(response!.statusCode, 400);
      expect((await body(response))['error'], {
        'code': 'validation_error',
        'message': 'route_id debe ser un UUID.',
      });
    });
  });

  test('si falla la base responde 503 sin exponer detalles', () async {
    repository.fail = true;
    for (final path in ['/api/v1/public/contact', '/api/v1/public/notices']) {
      final response = await get(path);
      expect(response!.statusCode, 503, reason: path);
      final text = await response.readAsString();
      expect(text, contains('dependency_unavailable'));
      expect(text, isNot(contains('secret')));
    }
  });

  test('no atiende otros métodos ni rutas ajenas', () async {
    expect(await get('/api/v1/public/contact', 'PATCH'), isNull);
    expect(await get('/api/v1/public/notices', 'POST'), isNull);
    expect(await get('/api/v1/public/routes'), isNull);
    expect(await get('/api/v1/contact'), isNull);
  });
}
