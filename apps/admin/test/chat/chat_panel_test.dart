import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/chat/chat_controller.dart';
import 'package:truck_on_route_admin/features/chat/chat_panel.dart';
import 'package:truck_on_route_admin/features/chat/demo_chat.dart';

void main() {
  late DemoAdminChatBackend backend;
  late ChatController controller;

  void setUpChat({String status = 'active', bool examples = true}) {
    backend = DemoAdminChatBackend(includeExamples: examples);
    controller = ChatController(
      load: backend.load,
      send: backend.send,
      serviceStatus: status,
    );
    addTearDown(controller.dispose);
  }

  Future<void> show(WidgetTester tester, {ChatController? other}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatPanel(
            controller: other ?? controller,
            currentUserId: demoAdminId,
            isDemo: true,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('muestra mensajes del chofer y de administración', (
    tester,
  ) async {
    setUpChat();
    await show(tester);
    expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
    expect(find.text('Chofer'), findsNWidgets(2));
    expect(find.text('Administración'), findsOneWidget);
    expect(find.text('Imagen adjunta'), findsOneWidget);
  });

  testWidgets('envía, limpia el cuadro y conserva el borrador si falla', (
    tester,
  ) async {
    setUpChat(examples: false);
    await show(tester);
    await tester.enterText(find.byType(TextField), 'Toma la calle 5');
    await tester.tap(find.byTooltip('Enviar mensaje'));
    await tester.pump();
    expect(find.text('Toma la calle 5'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );

    backend.failNextSend = true;
    await tester.enterText(find.byType(TextField), 'Sin conexión');
    await tester.tap(find.byTooltip('Enviar mensaje'));
    await tester.pump();
    expect(find.textContaining('No se envió'), findsOneWidget);
    expect(controller.messages.length, 1);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Sin conexión',
    );
  });

  testWidgets('recorrido cancelado: se lee pero no se escribe', (tester) async {
    setUpChat(status: 'cancelled');
    await show(tester);
    expect(find.textContaining('El recorrido terminó'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('al cambiar de conversación detiene el refresco anterior', (
    tester,
  ) async {
    setUpChat();
    final second = ChatController(
      load: () async => [],
      send: backend.send,
      serviceStatus: 'active',
    );
    addTearDown(second.dispose);
    await show(tester);
    expect(controller.isAutoRefreshing, isTrue);
    await show(tester, other: second);
    expect(controller.isAutoRefreshing, isFalse);
    expect(second.isAutoRefreshing, isTrue);
    expect(find.text('Todavía no hay mensajes.'), findsOneWidget);
  });
}
