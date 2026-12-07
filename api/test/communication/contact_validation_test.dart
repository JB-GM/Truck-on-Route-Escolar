import 'dart:io';

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/core/database.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_validation.dart';
import 'package:truck_on_route_api/src/modules/communication/private_communication_service.dart';

void main() {
  // La validación del contacto ocurre antes de abrir la base; si una prueba
  // llegara a la base, fallaría con este StateError.
  final service = PrivateCommunicationService(
    Database(<T>(action) => throw StateError('no debe llegar a la base')),
    Directory.systemTemp,
  );
  const admin = AuthUser(subject: 'admin', roles: {roleAdmin});

  Future<CatalogError> rejected(Map<String, dynamic> data) async {
    try {
      await service.contact(admin, data);
    } on CatalogError catch (error) {
      return error;
    }
    fail('se esperaba un rechazo 400');
  }

  test('teléfono inválido nombra el campo en español', () async {
    final error = await rejected({'phone': 'llamar al municipio'});
    expect(error.status, 400);
    expect(error.code, 'validation_error');
    expect(error.message, 'Número de teléfono inválido.');
  });

  test('WhatsApp inválido nombra el campo como se ve en pantalla', () async {
    final error = await rejected({'whatsapp': 'https://wa.me/525500000000'});
    expect(error.status, 400);
    expect(error.message, 'Número de WhatsApp inválido.');
  });

  test('WhatsApp sin lada internacional también se rechaza', () async {
    final error = await rejected({'whatsapp': '1234567'});
    expect(error.message, 'Número de WhatsApp inválido.');
  });
}
