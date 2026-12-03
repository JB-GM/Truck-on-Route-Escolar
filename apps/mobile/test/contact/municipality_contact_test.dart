import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/contact/demo_contact.dart';
import 'package:truck_on_route_mobile/features/contact/municipality_contact.dart';

void main() {
  test('sin configuración todos los campos son null', () {
    final contact = MunicipalityContact.fromJson({
      'name': null,
      'email': null,
      'phone': null,
      'whatsapp': null,
    });
    expect(contact.isConfigured, isFalse);
    expect(contact.phoneUri, isNull);
    expect(contact.emailUri, isNull);
    expect(contact.whatsappUri, isNull);
  });

  test('textos vacíos o con espacios cuentan como no configurados', () {
    final contact = MunicipalityContact.fromJson({
      'name': '  Municipio  ',
      'email': ' ',
      'phone': '',
      'whatsapp': null,
    });
    expect(contact.name, 'Municipio');
    expect(contact.email, isNull);
    expect(contact.isConfigured, isFalse);
  });

  test('construye enlaces de teléfono, correo y WhatsApp', () {
    expect(demoContact.isConfigured, isTrue);
    expect(demoContact.phoneUri.toString(), 'tel:+525500000000');
    expect(demoContact.emailUri.toString(), 'mailto:contacto@example.com');
    expect(demoContact.whatsappUri.toString(), 'https://wa.me/525500000000');
  });

  test(
    'rechaza valores que no son teléfono, correo o número internacional',
    () {
      expect(phoneUriFor('llamar al municipio'), isNull);
      expect(phoneUriFor('123'), isNull);
      expect(emailUriFor('contacto-sin-arroba'), isNull);
      expect(emailUriFor('a b@example.com'), isNull);
      expect(whatsappUriFor('https://wa.me/525500000000'), isNull);
      expect(whatsappUriFor('5500000'), isNull);
    },
  );

  test('el contacto de ejemplo sin configurar no muestra medios', () {
    expect(demoContactNotConfigured.isConfigured, isFalse);
  });
}
