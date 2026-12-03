import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/chat/chat_controller.dart';
import 'package:truck_on_route_mobile/features/chat/chat_screen.dart';
import 'package:truck_on_route_mobile/features/chat/demo_chat.dart';

void main() {
  late DemoChatBackend backend;
  late ChatController controller;

  void setUpChat({String status = 'active', bool examples = true}) {
    backend = DemoChatBackend(includeExamples: examples);
    controller = ChatController(
      load: backend.load,
      send: backend.send,
      serviceStatus: status,
    );
    addTearDown(controller.dispose);
  }

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          controller: controller,
          currentUserId: demoDriverId,
          isDemo: true,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('muestra emisor, texto, imagen y marca de ejemplo', (
    tester,
  ) async {
    setUpChat();
    await show(tester);
    expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
    expect(find.text('Tú'), findsOneWidget);
    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Imagen adjunta'), findsOneWidget);
  });

  testWidgets('al enviar agrega el mensaje y limpia el cuadro', (tester) async {
    setUpChat(examples: false);
    await show(tester);
    expect(find.text('Todavía no hay mensajes.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Punto 2 atendido');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
    expect(find.text('Punto 2 atendido'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('si falla conserva el borrador y no lo muestra enviado', (
    tester,
  ) async {
    setUpChat(examples: false);
    await show(tester);
    backend.failNextSend = true;
    await tester.enterText(find.byType(TextField), 'Calle cerrada');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pump();
    expect(find.textContaining('No se envió'), findsOneWidget);
    expect(controller.messages, isEmpty);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Calle cerrada');
  });

  testWidgets('recorrido finalizado: se lee pero no se escribe', (
    tester,
  ) async {
    setUpChat(status: 'completed');
    await show(tester);
    expect(find.text('Tú'), findsOneWidget);
    expect(find.textContaining('El recorrido terminó'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('refresca cada 60 segundos y se detiene al cerrar', (
    tester,
  ) async {
    setUpChat(examples: false);
    var loads = 0;
    controller = ChatController(
      load: () async {
        loads++;
        return [];
      },
      send: backend.send,
      serviceStatus: 'active',
    );
    addTearDown(controller.dispose);
    await show(tester);
    expect(loads, 1);
    await tester.pump(const Duration(seconds: 60));
    await tester.pump();
    expect(loads, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 3));
    expect(loads, 2);
  });
}
