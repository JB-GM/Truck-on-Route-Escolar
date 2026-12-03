import 'package:image/image.dart' as img;
import 'package:truck_on_route_api/src/modules/communication/private_communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/private_communication_service.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_postgres_repository.dart';

import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/core/database.dart';
import 'package:truck_on_route_api/src/core/migrations.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_controller.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_service.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_controller.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_repository.dart';

import 'catalog_auth_test.dart' show verifier, adminToken, driverToken;

import 'package:truck_on_route_api/src/modules/operations/operations_controller.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_repository.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_repository.dart';

import '../support/tokens.dart' show testNow, signedToken, claims;

Map<String, dynamic> routeBody(String name) => {
  'name': name,
  'path': [
    [-99, 19],
    [-99.001, 19.001],
  ],
  'points': [
    {'name': 'Parque', 'latitude': 19, 'longitude': -99, 'sequence': 1},
    {
      'name': 'Mercado',
      'latitude': 19.001,
      'longitude': -99.001,
      'sequence': 2,
    },
  ],
};
const driver1 = '00000000-0000-4000-8000-000000001101';
const driver2 = '00000000-0000-4000-8000-000000001102';

void main() {
  final env = Platform.environment;
  final schema = 'catalog_http_it_${DateTime.now().microsecondsSinceEpoch}';
  late Connection control;
  late String today;
  late Database database;
  late Handler handler;
  late Directory imageDir;
  late Map<String, dynamic> t1, t2, r1, r2;
  Future<Connection> connect() async {
    final c = await Connection.open(
      Endpoint(
        host: env['TEST_DB_HOST']!,
        port: int.parse(env['TEST_DB_PORT'] ?? '5432'),
        database: env['TEST_DB_NAME'] ?? 'truck',
        username: env['TEST_DB_USER'] ?? 'truck',
        password: env['TEST_DB_PASSWORD'] ?? env['POSTGRES_PASSWORD'],
      ),
      settings: const ConnectionSettings(sslMode: SslMode.disable),
    );
    await c.execute('SET search_path TO $schema');
    return c;
  }

  Future<T> withConnection<T>(Future<T> Function(Connection) action) async {
    final c = await connect();
    try {
      return await action(c);
    } finally {
      await c.close();
    }
  }

  Future<Map<String, dynamic>> call(
    String method,
    String path, {
    Object? body,
    int status = 200,
    String? token,
  }) async {
    final response = await handler(
      Request(
        method,
        Uri.parse('http://localhost/api/v1$path'),
        headers: {
          'authorization': 'Bearer ${token ?? adminToken}',
          if (body != null) 'content-type': 'application/json',
        },
        body: body == null ? null : jsonEncode(body),
      ),
    );
    final raw = await response.readAsString();
    expect(response.statusCode, status, reason: raw);
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Map<String, dynamic> assignment({
    String? route,
    String? truck,
    String driver = driver1,
    String? date,
  }) => {
    'route_id': route ?? r1['id'],
    'truck_id': truck ?? t1['id'],
    'driver_id': driver,
    'service_date': date ?? today,
  };

  group(
    'catálogo protegido con PostgreSQL real',
    () {
      setUpAll(() async {
        control = await connect();
        today =
            (await control.execute(
                  "SELECT (now() AT TIME ZONE 'America/Mexico_City')::date::text",
                )).first[0]
                as String;
        await control.execute('CREATE SCHEMA $schema');
        await applyMigrations(
          control,
          discoverMigrations(Directory('migrations')),
        );
        database = Database(withConnection);
        imageDir = Directory.systemTemp.createTempSync('truck-images-test-');
        final publicRepo = PublicRoutesRepository(database.read);
        handler = createHandler(
          checkDatabase: () async => true,
          operations: OperationsController(
            verifier: verifier,
            database: database,
            loadDriver: DriversRepository(database.read).findByKeycloakId,
            repository: OperationsRepository(database.read),
            clock: () => testNow,
          ),
          communication: CommunicationController(
            CommunicationService(
              PostgresCommunicationRepository(database.read),
            ),
          ),
          privateCommunication: PrivateCommunicationController(
            verifier: verifier,
            service: PrivateCommunicationService(database, imageDir),
          ),
          catalog: CatalogController(
            verifier: verifier,
            service: CatalogService(database),
          ),
          publicRoutes: PublicRoutesController(
            loadServices: publicRepo.loadActiveServices,
            loadServiceByRoute: publicRepo.loadActiveServiceByRoute,
          ),
        );
      });
      tearDownAll(() async {
        await control.execute('DROP SCHEMA IF EXISTS $schema CASCADE');
        await control.close();
        if (imageDir.absolute.path.startsWith(
          Directory.systemTemp.absolute.path + Platform.pathSeparator,
        )) {
          await imageDir.delete(recursive: true);
        }
      });
      setUp(() async {
        await control.execute('TRUNCATE drivers,trucks,routes CASCADE');
        for (final file in imageDir.listSync().whereType<File>()) {
          await file.delete();
        }
        for (final id in [driver1, driver2]) {
          await control.execute(
            Sql.named(
              "INSERT INTO drivers (id,keycloak_id,name,phone) VALUES (@id::uuid,@sub,'Ficticio','0000000000')",
            ),
            parameters: {
              'id': id,
              'sub': id == driver1 ? 'sub-chofer-1' : 'sub-chofer-2',
            },
          );
        }
        t1 = await call(
          'POST',
          '/trucks',
          body: {'label': 'Unidad 1', 'plate': ' uno '},
          status: 201,
        );
        t2 = await call(
          'POST',
          '/trucks',
          body: {'label': 'Unidad 2', 'plate': 'DOS'},
          status: 201,
        );
        r1 = await call(
          'POST',
          '/routes',
          body: routeBody('Ruta 1'),
          status: 201,
        );
        r2 = await call(
          'POST',
          '/routes',
          body: routeBody('Ruta 2'),
          status: 201,
        );
      });

      test(
        'camiones persisten, normalizan, detectan duplicado y desactivan',
        () async {
          expect(t1['plate'], 'UNO');
          await call(
            'POST',
            '/trucks',
            body: {'label': 'Otro', 'plate': 'uno'},
            status: 409,
          );
          final updated = await call(
            'PATCH',
            '/trucks/${t1['id']}',
            body: {'label': 'Actualizada', 'active': false},
          );
          expect(updated['active'], false);
          expect(updated['id'], t1['id']);
          final list = await call('GET', '/trucks');
          expect(list['items'], hasLength(2));
          await call(
            'PATCH',
            '/trucks/00000000-0000-4000-8000-000000000099',
            body: {'label': 'X'},
            status: 404,
          );
          await call('POST', '/services', body: assignment(), status: 409);
        },
      );
      test('puntos conservan IDs al reordenar y rechazan IDs ajenos', () async {
        final points = r1['points'] as List;
        final swapped = [
          {...points[1] as Map, 'sequence': 1},
          {...points[0] as Map, 'sequence': 2},
        ];
        final updated = await call(
          'PATCH',
          '/routes/${r1['id']}',
          body: {'points': swapped},
        );
        expect(updated['points'][0]['id'], points[1]['id']);
        await call(
          'PATCH',
          '/routes/${r1['id']}',
          body: {'points': r2['points']},
          status: 400,
        );
        final detail = await call('GET', '/routes/${r1['id']}');
        expect(detail['points'][0]['id'], points[1]['id']);
      });
      test(
        'trazado, secuencias y distancia inválidos no crean rutas',
        () async {
          for (final bad in [
            {
              ...routeBody('Inválida'),
              'path': [
                [0, 0],
              ],
            },
            {
              ...routeBody('Inválida'),
              'path': [
                [0, 0],
                [1, 1],
              ],
            },
            {...routeBody('Inválida'), 'points': []},
            {
              ...routeBody('Inválida'),
              'points': [
                {...r1['points'][0] as Map, 'sequence': 4},
              ],
            },
          ]) {
            await call('POST', '/routes', body: bad, status: 400);
          }
          expect((await call('GET', '/routes'))['items'], hasLength(2));
        },
      );
      test(
        'recorrido copia puntos e IDs propios, persiste al editar catálogo',
        () async {
          final s = await call(
            'POST',
            '/services',
            body: assignment(),
            status: 201,
          );
          expect(s['status'], 'scheduled');
          expect(s['position'], isNull);
          expect(s['points'][0]['id'], isNot(r1['points'][0]['id']));
          await call(
            'PATCH',
            '/routes/${r1['id']}',
            body: {
              'name': 'Modificada',
              'points': [
                {
                  ...r1['points'][0] as Map,
                  'name': 'Nuevo punto',
                  'sequence': 1,
                },
              ],
            },
          );
          final stored = (await call(
            'GET',
            '/services?date=$today',
          ))['items'].single;
          expect(stored['id'], s['id']);
          expect(stored['points'], hasLength(2));
          expect(stored['points'][0]['name'], 'Parque');
          await call('GET', '/services?date=2026-02-30', status: 400);
        },
      );
      test(
        'conflictos separados y dos altas concurrentes dan 409 sin duplicar',
        () async {
          Future<Response> send() async => handler(
            Request(
              'POST',
              Uri.parse('http://localhost/api/v1/services'),
              headers: {
                'authorization': 'Bearer $adminToken',
                'content-type': 'application/json',
              },
              body: jsonEncode(assignment()),
            ),
          );
          final outcomes = await Future.wait([send(), send()]);
          expect(outcomes.map((r) => r.statusCode).toList()..sort(), [
            201,
            409,
          ]);
          for (final res in outcomes) {
            await res.readAsString();
          }
          await call(
            'POST',
            '/services',
            body: assignment(truck: t2['id'], driver: driver2),
            status: 409,
          );
          await call(
            'POST',
            '/services',
            body: assignment(route: r2['id'], driver: driver2),
            status: 409,
          );
          await call(
            'POST',
            '/services',
            body: assignment(route: r2['id'], truck: t2['id']),
            status: 409,
          );
          expect(
            (await call('GET', '/services?date=$today'))['items'],
            hasLength(1),
          );
        },
      );
      test(
        'edición ignora reserva propia, cambia fecha y no edita active',
        () async {
          final s = await call(
            'POST',
            '/services',
            body: assignment(),
            status: 201,
          );
          final updated = await call(
            'PATCH',
            '/services/${s['id']}',
            body: {
              'truck_id': t2['id'],
              'driver_id': driver2,
              'service_date': '2026-12-04',
            },
          );
          expect(updated['id'], s['id']);
          expect(updated['truck_id'], t2['id']);
          expect(updated['service_date'], '2026-12-04');
          await control.execute("UPDATE services SET status='active'");
          await call(
            'PATCH',
            '/services/${s['id']}',
            body: {'service_date': '2026-12-05'},
            status: 409,
          );
          await call(
            'POST',
            '/services',
            body: assignment(truck: t2['id'], date: '2026-12-05'),
            status: 409,
          );
        },
      );
      test('cancelación libera reserva, oculta consulta pública y avisa una sola vez', () async {
        final s = await call(
          'POST',
          '/services',
          body: assignment(),
          status: 201,
        );
        await control.execute("UPDATE services SET status='active'");
        expect((await call('GET', '/public/routes'))['items'], hasLength(1));
        final result = await call(
          'PATCH',
          '/services/${s['id']}',
          body: {'status': 'cancelled'},
        );
        expect(result['status'], 'cancelled');
        expect((await call('GET', '/public/routes'))['items'], isEmpty);
        await call(
          'PATCH',
          '/services/${s['id']}',
          body: {'status': 'cancelled'},
          status: 409,
        );
        expect(
          (await control.execute('SELECT count(*) FROM notices')).single[0],
          1,
        );
        await call('POST', '/services', body: assignment(), status: 201);
      });
      test(
        'programación alimenta asignación, inicio, GPS, pausa y cancelación',
        () async {
          final assigned = await call(
            'POST',
            '/services',
            body: assignment(),
            status: 201,
          );
          final id = assigned['id'];
          final mine = await call(
            'GET',
            '/driver/assignment',
            token: driverToken,
          );
          expect(mine['id'], id);
          expect(mine['points'][0]['id'], assigned['points'][0]['id']);
          final started = await call(
            'POST',
            '/services/$id/start',
            body: {},
            token: driverToken,
          );
          expect(started['status'], 'active');
          await call(
            'PUT',
            '/services/$id/position',
            body: {
              'latitude': 19.0,
              'longitude': -99.0,
              'recorded_at': testNow.toIso8601String(),
            },
            token: driverToken,
          );
          await call(
            'POST',
            '/services/$id/pause',
            body: {'reason': 'Incidente ficticio'},
          );
          await call(
            'PUT',
            '/services/$id/position',
            body: {
              'latitude': 19.0,
              'longitude': -99.0,
              'recorded_at': testNow
                  .add(const Duration(seconds: 1))
                  .toIso8601String(),
            },
            token: driverToken,
            status: 409,
          );
          await call('PATCH', '/services/$id', body: {'status': 'cancelled'});
          await call(
            'POST',
            '/services/$id/resume',
            body: {},
            token: driverToken,
            status: 409,
          );
        },
      );
      test(
        'reasignar y arrancar concurrentemente no autoriza al chofer anterior',
        () async {
          final assigned = await call(
            'POST',
            '/services',
            body: assignment(),
            status: 201,
          );
          final id = assigned['id'];
          Future<Response> send(
            String method,
            String suffix,
            String token,
            Object body,
          ) async => handler(
            Request(
              method,
              Uri.parse('http://localhost/api/v1/services/$id$suffix'),
              headers: {
                'authorization': 'Bearer $token',
                'content-type': 'application/json',
              },
              body: jsonEncode(body),
            ),
          );
          final results = await Future.wait([
            send('PATCH', '', adminToken, {'driver_id': driver2}),
            send('POST', '/start', driverToken, {}),
          ]);
          final codes = results.map((response) => response.statusCode).toList();
          for (final response in results) {
            await response.readAsString();
          }
          expect(
            codes.where((code) => code == 200).length,
            1,
            reason: codes.toString(),
          );
          expect(codes[0] == 200 ? codes[1] == 403 : codes[0] == 409, true);
        },
      );
      test('contacto y avisos se guardan y consultan públicamente', () async {
        await call(
          'PATCH',
          '/contact',
          body: {
            'name': 'Municipio de prueba',
            'email': 'demo@example.invalid',
            'phone': '0000000000',
            'whatsapp': '+520000000000',
          },
        );
        expect(
          (await call('GET', '/public/contact'))['name'],
          'Municipio de prueba',
        );
        await call('PATCH', '/contact', body: {'email': null});
        expect((await call('GET', '/public/contact'))['email'], isNull);
        await call(
          'PATCH',
          '/contact',
          body: {'email': 'incorrecto'},
          status: 400,
        );
        await call(
          'PATCH',
          '/contact',
          body: {'phone': '000'},
          token: driverToken,
          status: 403,
        );
        await call(
          'POST',
          '/notices',
          body: {'route_id': r1['id'], 'message': 'Aviso público de prueba'},
          status: 201,
        );
        expect((await call('GET', '/public/notices'))['items'], hasLength(1));
      });
      test(
        'desvío HTTP conserva atendidos y revisa solo recorrido pausado',
        () async {
          for (final invalidContact in [
            {'phone': 'texto'},
            {'whatsapp': '1234567'},
          ]) {
            await call('PATCH', '/contact', body: invalidContact, status: 400);
          }
          final assigned = await call(
            'POST',
            '/services',
            body: assignment(),
            status: 201,
          );
          final id = assigned['id'];
          await call(
            'PATCH',
            '/services/$id',
            body: {'remaining_path': r1['path']},
            status: 409,
          );
          await call(
            'POST',
            '/services/$id/start',
            body: {},
            token: driverToken,
          );
          await call(
            'PATCH',
            '/services/$id/points/${assigned['points'][0]['id']}',
            body: {'status': 'attended'},
            token: driverToken,
          );
          await call(
            'POST',
            '/services/$id/pause',
            body: {'reason': 'Incidente'},
          );
          final updated = await call(
            'PATCH',
            '/services/$id',
            body: {'remaining_path': r1['path']},
          );
          expect(updated['revision'], 2);
          expect(updated['points'][0]['status'], 'attended');
          expect(
            (await call('GET', '/routes/${r1['id']}'))['path'],
            r1['path'],
          );
          await call(
            'PATCH',
            '/services/$id',
            body: {
              'remaining_path': [
                [0, 0],
                [.01, .01],
              ],
            },
            status: 400,
          );
        },
      );
      test('chat texto e imagen: permisos, límite, formato, persistencia y cierre', () async {
        final assigned = await call(
          'POST',
          '/services',
          body: assignment(),
          status: 201,
        );
        final id = assigned['id'];
        Future<Response> upload({
          List<int>? image,
          String? text,
          String? token,
        }) async {
          const boundary = 'school-test-boundary';
          final bytes = <int>[];
          if (text != null) {
            bytes.addAll(
              utf8.encode(
                '--$boundary\r\nContent-Disposition: form-data; name="text"\r\n\r\n$text\r\n',
              ),
            );
          }
          if (image != null) {
            bytes.addAll(
              utf8.encode(
                '--$boundary\r\nContent-Disposition: form-data; name="image"; filename="sample.png"\r\nContent-Type: image/png\r\n\r\n',
              ),
            );
            bytes.addAll(image);
            bytes.addAll(utf8.encode('\r\n'));
          }
          bytes.addAll(utf8.encode('--$boundary--\r\n'));
          return handler(
            Request(
              'POST',
              Uri.parse('http://localhost/api/v1/services/$id/messages'),
              headers: {
                if (token != 'anonymous')
                  'authorization': 'Bearer ${token ?? adminToken}',
                'content-type': 'multipart/form-data; boundary=$boundary',
              },
              body: Stream.value(bytes),
            ),
          );
        }

        final png = img.encodePng(img.Image(width: 2, height: 2));
        final sent = await upload(
          image: png,
          text: 'Mensaje con imagen',
          token: driverToken,
        );
        final raw = await sent.readAsString();
        expect(sent.statusCode, 201, reason: raw);
        final message = jsonDecode(raw);
        expect(message['image_id'], message['id']);
        expect(message['sender_id'], 'sub-chofer-1');
        final imageResponse = await handler(
          Request(
            'GET',
            Uri.parse('http://localhost/api/v1/images/${message['id']}'),
            headers: {'authorization': 'Bearer $adminToken'},
          ),
        );
        expect(imageResponse.statusCode, 200);
        expect(
          await imageResponse.read().expand((chunk) => chunk).toList(),
          png,
        );
        final other = signedToken(claims(sub: 'sub-chofer-2'));
        for (final token in <String?>[null, other]) {
          for (final path in [
            '/images/${message['id']}',
            '/services/$id/messages',
          ]) {
            final response = await handler(
              Request(
                'GET',
                Uri.parse('http://localhost/api/v1$path'),
                headers: {if (token != null) 'authorization': 'Bearer $token'},
              ),
            );
            expect(response.statusCode, token == null ? 401 : 403);
            await response.readAsString();
          }
        }
        final forbidden = await upload(text: 'Ajeno', token: other);
        expect(forbidden.statusCode, 403);
        await forbidden.readAsString();
        final anonymous = await upload(
          text: 'No autorizado',
          token: 'anonymous',
        );
        expect(anonymous.statusCode, 401);
        await anonymous.readAsString();
        await control.execute(
          "UPDATE drivers SET active=false WHERE keycloak_id='sub-chofer-1'",
        );
        final disabled = await upload(
          text: 'No autorizado',
          token: driverToken,
        );
        expect(disabled.statusCode, 403);
        await disabled.readAsString();
        await control.execute('UPDATE drivers SET active=true');
        for (final sample in [
          ([1, 2, 3], 415),
          (List<int>.filled(5 * 1024 * 1024 + 1, 0), 413),
        ]) {
          final response = await upload(image: sample.$1);
          expect(response.statusCode, sample.$2);
          await response.readAsString();
        }
        final records = await call('GET', '/services/$id/messages');
        expect(records['items'], hasLength(1));
        expect(imageDir.listSync(), hasLength(1));
        await call('PATCH', '/services/$id', body: {'status': 'cancelled'});
        final closed = await upload(text: 'Ya no');
        expect(closed.statusCode, 409);
        await closed.readAsString();
        expect(
          (await call(
            'GET',
            '/services/$id/messages',
            token: driverToken,
          ))['items'],
          hasLength(1),
        );
      });
      test('Database.write revierte cambios y libera bloqueo tras error', () async {
        await expectLater(
          database.write((tx) async {
            await tx.execute(
              "INSERT INTO trucks(label,plate) VALUES ('Rollback','ROLLBACK')",
            );
            throw StateError('Fallo ficticio');
          }),
          throwsStateError,
        );
        expect(
          (await control.execute(
            "SELECT count(*) FROM trucks WHERE plate='ROLLBACK'",
          )).single[0],
          0,
        );
        await call(
          'POST',
          '/trucks',
          body: {'label': 'Después', 'plate': 'ROLLBACK'},
          status: 201,
        );
      });
    },
    skip: env['TEST_DB_HOST'] == null
        ? 'Sin TEST_DB_HOST: integración omitida'
        : false,
  );
}
