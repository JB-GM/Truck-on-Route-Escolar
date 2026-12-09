import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/chat/chat_controller.dart';
import 'package:truck_on_route_mobile/features/chat/chat_message.dart';
import 'package:truck_on_route_mobile/features/chat/chat_screen.dart';
import 'package:truck_on_route_mobile/features/chat/demo_chat.dart';

// C1 (issue #6): el texto escrito mientras un envío está en curso no debe
// perderse cuando el servidor confirma ese envío anterior.
// Prueba de regresión: sin el snapshot previo al await, _draft.clear() borraría
// el nuevo texto en lugar del texto que se envió.

ChatController _controller(ChatSender send) =>
    ChatController(load: () async => [], send: send, serviceStatus: 'active');

Future<void> _show(WidgetTester t, ChatController controller) async {
  await t.pumpWidget(
    MaterialApp(
      home: ChatScreen(
        controller: controller,
        currentUserId: demoDriverId,
        isDemo: false,
      ),
    ),
  );
  await t.pump();
}

void main() {
  testWidgets('C1: el envío exitoso limpia solo el texto que se envió', (
    t,
  ) async {
    final sendCompleter = Completer<ChatMessage>();
    final controller = _controller((_) => sendCompleter.future);
    addTearDown(controller.dispose);
    await _show(t, controller);

    // 1. Escribir 'A' y enviar.
    await t.enterText(find.byType(TextField), 'A');
    await t.tap(find.byTooltip('Enviar'));
    await t.pump(); // el envío queda pendiente

    expect(controller.sendState, ChatSendState.sending);

    // 2. Mientras el envío está en curso, el usuario escribe 'B'.
    await t.enterText(find.byType(TextField), 'B');
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'B');

    // 3. El servidor confirma el envío de 'A'.
    sendCompleter.complete(
      ChatMessage(
        id: 'm1',
        serviceId: 'svc',
        senderId: demoDriverId,
        text: 'A',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await t.pumpAndSettle();

    // 4. El draft conserva 'B'; 'A' aparece como mensaje enviado.
    final field = t.widget<TextField>(find.byType(TextField));
    expect(
      field.controller!.text,
      'B',
      reason: 'El texto escrito durante el envío no debe borrarse.',
    );
    expect(find.text('A'), findsOneWidget);
    expect(controller.sendState, ChatSendState.idle);
  });

  testWidgets('C1 control: sin texto nuevo, el envío exitoso limpia el draft', (
    t,
  ) async {
    final sendCompleter = Completer<ChatMessage>();
    final controller = _controller((_) => sendCompleter.future);
    addTearDown(controller.dispose);
    await _show(t, controller);

    await t.enterText(find.byType(TextField), 'A');
    await t.tap(find.byTooltip('Enviar'));
    await t.pump();

    // Sin escribir texto nuevo, el draft sigue siendo 'A'.
    sendCompleter.complete(
      ChatMessage(
        id: 'm1',
        serviceId: 'svc',
        senderId: demoDriverId,
        text: 'A',
        createdAt: DateTime.now().toUtc(),
      ),
    );
    await t.pumpAndSettle();

    final field = t.widget<TextField>(find.byType(TextField));
    expect(
      field.controller!.text,
      isEmpty,
      reason: 'Sin texto nuevo, el draft debe quedar vacío tras confirmar.',
    );
  });
}
