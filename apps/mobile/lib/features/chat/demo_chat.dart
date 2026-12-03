import 'chat_message.dart';

// Datos de ejemplo para desarrollar el chat sin la API (issue #6).
// No son mensajes reales; se reemplazan por GET/POST /services/{id}/messages.

const demoDriverId = 'ejemplo-chofer';
const demoAdminId = 'ejemplo-admin';

/// Mismo id que la asignación de ejemplo de la pantalla del chofer.
const demoServiceId = 'ejemplo-servicio';

/// Servidor ficticio en memoria. Solo agrega un mensaje cuando "confirma" el
/// envío, igual que la API real con 201.
class DemoChatBackend {
  DemoChatBackend({bool includeExamples = true}) {
    if (includeExamples) {
      _messages.addAll([
        ChatMessage(
          id: 'ejemplo-mensaje-a',
          serviceId: demoServiceId,
          senderId: demoAdminId,
          text: 'Ejemplo: buen día, avisa si hay algún incidente.',
          createdAt: DateTime.utc(2026, 12, 3, 13),
        ),
        ChatMessage(
          id: 'ejemplo-mensaje-b',
          serviceId: demoServiceId,
          senderId: demoDriverId,
          text: 'Ejemplo: calle cerrada en el punto 2.',
          imageId: 'ejemplo-mensaje-b',
          createdAt: DateTime.utc(2026, 12, 3, 13, 5),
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
      senderId: demoDriverId,
      text: text,
      createdAt: DateTime.now().toUtc(),
    );
    _messages.add(message);
    return message;
  }
}
