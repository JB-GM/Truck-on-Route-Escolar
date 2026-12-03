import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/chat/chat_controller.dart';
import 'package:truck_on_route_admin/features/chat/chat_message.dart';
import 'package:truck_on_route_admin/features/chat/demo_chat.dart';

ChatMessage message(String id, int minute) => ChatMessage(
  id: id,
  serviceId: 's1',
  senderId: 'admin',
  text: 'Mensaje $id',
  createdAt: DateTime.utc(2026, 12, 3, 14, minute),
);

void main() {
  test('ordena del más antiguo al más reciente y evita duplicados', () async {
    final controller = ChatController(
      load: () async => [message('b', 2), message('a', 1), message('b', 2)],
      send: (_) async => throw UnimplementedError(),
      serviceStatus: 'active',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    await controller.refresh();
    expect(controller.messages.map((m) => m.id), ['a', 'b']);
  });

  test('conserva solo los últimos 100 mensajes', () async {
    final controller = ChatController(
      load: () async => [for (var i = 0; i < 120; i++) message('m$i', i % 60)],
      send: (_) async => throw UnimplementedError(),
      serviceStatus: 'active',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    expect(controller.messages.length, maxVisibleMessages);
  });

  test('agrega el mensaje solo cuando el servidor lo confirma', () async {
    final backend = DemoAdminChatBackend(includeExamples: false);
    final controller = ChatController(
      load: backend.load,
      send: backend.send,
      serviceStatus: 'active',
    );
    addTearDown(controller.dispose);

    backend.failNextSend = true;
    expect(await controller.sendText('Hola'), isFalse);
    expect(controller.sendState, ChatSendState.failed);
    expect(controller.messages, isEmpty);

    expect(await controller.sendText('  Hola  '), isTrue);
    expect(controller.sendState, ChatSendState.idle);
    expect(controller.messages.single.text, 'Hola');
  });

  test('rechaza texto vacío y envíos en servicios cerrados', () async {
    var sends = 0;
    final controller = ChatController(
      load: () async => [],
      send: (text) async {
        sends++;
        return message('x', 0);
      },
      serviceStatus: 'active',
    );
    addTearDown(controller.dispose);

    expect(await controller.sendText('   '), isFalse);
    expect(controller.validationError, isNotNull);

    controller.updateServiceStatus('completed');
    expect(controller.canSend, isFalse);
    expect(await controller.sendText('Hola'), isFalse);
    expect(sends, 0);
  });

  test('un error al cargar conserva los mensajes anteriores', () async {
    var fail = false;
    final controller = ChatController(
      load: () async {
        if (fail) throw Exception('sin conexión');
        return [message('a', 1)];
      },
      send: (_) async => throw UnimplementedError(),
      serviceStatus: 'paused',
    );
    addTearDown(controller.dispose);
    await controller.refresh();
    fail = true;
    await controller.refresh();
    expect(controller.loadFailed, isTrue);
    expect(controller.messages.single.id, 'a');
  });
}
