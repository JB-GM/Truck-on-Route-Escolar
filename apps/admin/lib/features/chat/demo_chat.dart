import 'chat_message.dart';

// Datos de ejemplo para desarrollar el chat del administrador sin la API
// (issue #6). No son mensajes reales; se reemplazan por
// GET/POST /services/{id}/messages cuando exista el JWT (#3).

const demoAdminId = 'ejemplo-admin';
const demoDriverId = 'ejemplo-chofer';
const demoServiceId = 'ejemplo-servicio';

/// Servidor ficticio en memoria del lado del administrador. Solo agrega un
/// mensaje cuando "confirma" el envío, igual que la API real con 201.
class DemoAdminChatBackend {
  DemoAdminChatBackend({bool includeExamples = true}) {
    if (includeExamples) {
      _messages.addAll([
        ChatMessage(
          id: 'ejemplo-mensaje-a',
          serviceId: demoServiceId,
          senderId: demoDriverId,
          text: 'Ejemplo: calle cerrada cerca del mercado.',
          createdAt: DateTime.utc(2026, 12, 3, 15, 15),
        ),
        ChatMessage(
          id: 'ejemplo-mensaje-b',
          serviceId: demoServiceId,
          senderId: demoDriverId,
          imageId: 'ejemplo-mensaje-b',
          createdAt: DateTime.utc(2026, 12, 3, 15, 16),
        ),
        ChatMessage(
          id: 'ejemplo-mensaje-c',
          serviceId: demoServiceId,
          senderId: demoAdminId,
          text: 'Ejemplo: gracias, revisamos el tramo.',
          createdAt: DateTime.utc(2026, 12, 3, 15, 18),
        ),
      ]);
    }
  }

  final List<ChatMessage> _messages = [];
  int _next = 1;

  /// Hace fallar el siguiente envío para probar el estado de error.
  bool failNextSend = false;

  Future<List<ChatMessage>> load() async => List.unmodifiable(_messages);

  Future<ChatMessage> send(String text) async {
    if (failNextSend) {
      failNextSend = false;
      throw Exception('Envío de ejemplo fallido');
    }
    final message = ChatMessage(
      id: 'ejemplo-mensaje-${_next++}',
      serviceId: demoServiceId,
      senderId: demoAdminId,
      text: text,
      createdAt: DateTime.now().toUtc(),
    );
    _messages.add(message);
    return message;
  }
}
