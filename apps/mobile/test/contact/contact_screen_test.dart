import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/contact/contact_screen.dart';
import 'package:truck_on_route_mobile/features/contact/demo_contact.dart';
import 'package:truck_on_route_mobile/features/contact/municipality_contact.dart';

void main() {
  late List<String> copied;

  setUp(() {
    copied = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> show(
    WidgetTester tester,
    MunicipalityContact contact, {
    bool isDemo = false,
  }) => tester.pumpWidget(
    MaterialApp(
      home: ContactScreen(contact: contact, isDemo: isDemo),
    ),
  );

  testWidgets('sin configurar muestra estado vacío', (tester) async {
    await show(tester, demoContactNotConfigured);
    expect(find.text('Contacto aún no configurado'), findsOneWidget);
    expect(find.text('Teléfono'), findsNothing);
  });

  testWidgets('muestra los tres medios y marca los datos de ejemplo', (
    tester,
  ) async {
    await show(tester, demoContact, isDemo: true);
    expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
    expect(find.text('Municipio de ejemplo'), findsOneWidget);
    expect(find.text('Teléfono'), findsOneWidget);
    expect(find.text('Correo'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Contacto aún no configurado'), findsNothing);
  });

  testWidgets('copiar correo conserva alternativa al enlace externo', (
    tester,
  ) async {
    await show(tester, demoContact);
    await tester.tap(find.byTooltip('Copiar Correo'));
    await tester.pump();
    expect(copied, ['contacto@example.com']);
    expect(find.text('Correo copiado'), findsOneWidget);
  });

  testWidgets('oculta medios inválidos y no ofrece formulario de reportes', (
    tester,
  ) async {
    await show(
      tester,
      const MunicipalityContact(
        email: 'contacto@example.com',
        whatsapp: 'https://wa.me/525500000000',
      ),
    );
    expect(find.text('Correo'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });
}
