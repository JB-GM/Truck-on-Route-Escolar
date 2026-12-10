import 'dart:math';

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_service.dart';

import '../support/fake_drivers.dart';

void main() {
  late FakeIdentityProvider identity;
  late FakeDriversStore store;
  late List<String> logs;
  late DriversService service;

  setUp(() {
    identity = FakeIdentityProvider();
    store = FakeDriversStore();
    logs = [];
    service = DriversService(store: store, identity: identity, log: logs.add);
  });

  Map<String, Object?> valid() => {
    'username': 'chofer.uno',
    'name': '  Chofer Uno ',
    'phone': '7760000000',
  };

  group('generateTemporaryPassword', () {
    test('tiene al menos 16 caracteres y cambia cada vez', () {
      final first = generateTemporaryPassword();
      expect(first.length, greaterThanOrEqualTo(16));
      expect(generateTemporaryPassword(), isNot(first));
    });

    test('usa solo el alfabeto permitido', () {
      final password = generateTemporaryPassword(
        random: Random(1),
        length: 200,
      );
      expect(password, matches(RegExp(r'^[A-Za-z0-9\-_.!@#%]+$')));
    });
  });

  group('create', () {
    test('crea cuenta y perfil y devuelve la contraseña temporal', () async {
      final created = await service.create(valid());
      expect(created.driver.name, 'Chofer Uno');
      expect(created.driver.active, isTrue);
      expect(created.driver.keycloakId, 'kc-1');
      expect(created.temporaryPassword.length, greaterThanOrEqualTo(16));
      expect(identity.lastPassword, created.temporaryPassword);
      expect(identity.accounts['kc-1']!['username'], 'chofer.uno');
    });

    test('rechaza campos faltantes, extra o inválidos', () async {
      final cases = <Map<String, Object?>>[
        {'name': 'A', 'phone': '1'},
        {...valid(), 'password': 'x'},
        {...valid(), 'role': 'administrador'},
        {...valid(), 'username': 'ab'},
        {...valid(), 'username': 'con espacio'},
        {...valid(), 'name': '   '},
        {...valid(), 'phone': 123},
      ];
      for (final body in cases) {
        await expectLater(
          service.create(body),
          throwsA(isA<DriverValidationException>()),
          reason: '$body',
        );
      }
      expect(identity.accounts, isEmpty);
    });

    test('username existente produce conflicto', () async {
      identity.conflict = true;
      await expectLater(
        service.create(valid()),
        throwsA(isA<DriverConflictException>()),
      );
      expect(store.rows, isEmpty);
    });

    test('si falla el perfil revierte la cuenta de Keycloak', () async {
      store.failInsert = true;
      await expectLater(
        service.create(valid()),
        throwsA(isA<DriverDependencyException>()),
      );
      expect(identity.deleted, ['kc-1']);
      expect(identity.accounts, isEmpty);
    });

    test('si la reversión falla lo registra sin la contraseña', () async {
      store.failInsert = true;
      identity.failDelete = true;
      await expectLater(
        service.create(valid()),
        throwsA(isA<DriverDependencyException>()),
      );
      expect(logs.last, contains('kc-1'));
      for (final line in logs) {
        expect(line, isNot(contains(identity.lastPassword!)));
      }
    });

    test('Keycloak caído produce error de dependencia', () async {
      identity.failCreate = true;
      await expectLater(
        service.create(valid()),
        throwsA(isA<DriverDependencyException>()),
      );
    });
  });

  group('update', () {
    late String id;

    setUp(() async => id = (await service.create(valid())).driver.id);

    test('desactiva perfil y cuenta', () async {
      final updated = await service.update(id, {'active': false});
      expect(updated.active, isFalse);
      expect(identity.accounts['kc-1']!['enabled'], isFalse);
    });

    test('el nombre se sincroniza con Keycloak; el teléfono no', () async {
      final updated = await service.update(id, {
        'name': 'Nuevo',
        'phone': '111',
      });
      expect(updated.name, 'Nuevo');
      expect(updated.phone, '111');
      expect(identity.accounts['kc-1']!['name'], 'Nuevo');
    });

    test(
      'rechaza cuerpo vacío, campos desconocidos y tipos inválidos',
      () async {
        for (final body in <Map<String, Object?>>[
          {},
          {'secret': 'hack'},
          {'active': 'no'},
          {'name': ''},
          {'username': 'x'},
          {'username': 'inv@lid!'},
        ]) {
          await expectLater(
            service.update(id, body),
            throwsA(isA<DriverValidationException>()),
            reason: '$body',
          );
        }
      },
    );

    test('id inexistente o no UUID responde no encontrado', () async {
      await expectLater(
        service.update('00000000-0000-4000-8000-999999999999', {'phone': '1'}),
        throwsA(isA<DriverNotFoundException>()),
      );
      await expectLater(
        service.update('no-uuid', {'phone': '1'}),
        throwsA(isA<DriverNotFoundException>()),
      );
    });

    test('si Keycloak falla no cambia el perfil', () async {
      identity.failUpdate = true;
      await expectLater(
        service.update(id, {'active': false}),
        throwsA(isA<DriverDependencyException>()),
      );
      expect(store.rows[id]!.active, isTrue);
    });

    test('si falla el perfil revierte el cambio en Keycloak', () async {
      store.failUpdate = true;
      await expectLater(
        service.update(id, {'active': false}),
        throwsA(isA<DriverDependencyException>()),
      );
      expect(identity.accounts['kc-1']!['enabled'], isTrue);
    });
  });
}
