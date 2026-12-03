import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/drivers/drivers_api.dart';

import 'fake_drivers_backend.dart';

void main() {
  late FakeDriversBackend backend;

  setUp(() => backend = FakeDriversBackend());

  test('list envía Bearer y lee items', () async {
    final drivers = await backend.api().list();
    expect(drivers.single.name, 'Ana Chofer');
    expect(
      backend.requests.single.headers['authorization'],
      'Bearer token-admin',
    );
  });

  test('create envía solo username, name y phone', () async {
    final created = await backend.api().create(
      username: 'nuevo.chofer',
      name: 'José Nuevo',
      phone: '7760000002',
    );
    expect(created.driver.name, 'José Nuevo');
    expect(created.temporaryPassword, backend.temporaryPassword);
    final sent = jsonDecode(backend.requests.single.body) as Map;
    expect(sent.keys, {'username', 'name', 'phone'});
  });

  test('409 se traduce a un mensaje claro', () async {
    backend.conflict = true;
    await expectLater(
      backend.api().create(username: 'ana', name: 'Ana', phone: '1'),
      throwsA(
        isA<DriversApiException>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.message, 'message', contains('ya existe')),
      ),
    );
  });

  test('update envía solo los campos indicados', () async {
    final updated = await backend.api().update(
      '00000000-0000-4000-8000-000000000001',
      active: false,
    );
    expect(updated.active, isFalse);
    expect(jsonDecode(backend.requests.single.body), {'active': false});
  });

  test('sin token no llama a la API', () async {
    await expectLater(
      backend.api(token: null).list(),
      throwsA(isA<DriversApiException>().having((e) => e.status, 's', 401)),
    );
    expect(backend.requests, isEmpty);
  });
}
