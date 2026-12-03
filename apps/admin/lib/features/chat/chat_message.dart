// Misma lógica que apps/mobile/lib/features/chat/chat_message.dart: las dos
// apps son paquetes separados. Mantener ambos archivos iguales.

/// Mensaje privado de un servicio según specs/02-contrato.md
/// (`GET/POST /services/{id}/messages`).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.serviceId,
    required this.senderId,
    required this.createdAt,
    this.text,
    this.imageId,
  });

  factory ChatMessage.fromJson(Map<String, Object?> json) => ChatMessage(
    id: json['id']! as String,
    serviceId: json['service_id']! as String,
    senderId: json['sender_id']! as String,
    text: json['text'] as String?,
    imageId: json['image_id'] as String?,
    createdAt: DateTime.parse(json['created_at']! as String).toUtc(),
  );

  final String id;
  final String serviceId;

  /// `sub` OIDC de quien envió; lo asigna el servidor, nunca el cliente.
  final String senderId;
  final String? text;

  /// Igual al id del mensaje cuando trae imagen (GET /images/{id}).
  final String? imageId;
  final DateTime createdAt;

  bool get hasImage => imageId != null;

  /// Lee la respuesta de lista `{"items": [...]}`.
  static List<ChatMessage> listFromJson(Map<String, Object?> json) => [
    for (final item in json['items']! as List<Object?>)
      ChatMessage.fromJson(item! as Map<String, Object?>),
  ];
}

/// Máximo de caracteres de `text` según el contrato.
const maxMessageLength = 2000;

/// Error para mostrar, o null si el mensaje se puede enviar. Un texto solo con
/// espacios no cuenta como contenido.
String? validateMessageText(String? value, {bool hasImage = false}) {
  final text = value?.trim() ?? '';
  if (text.isEmpty && !hasImage) return 'Escribe un mensaje.';
  if (text.length > maxMessageLength) {
    return 'Usa un máximo de $maxMessageLength caracteres.';
  }
  return null;
}

/// Los participantes pueden leer el chat siempre, pero no se aceptan mensajes
/// nuevos en servicios `completed` o `cancelled`.
bool chatAcceptsMessages(String serviceStatus) =>
    serviceStatus != 'completed' && serviceStatus != 'cancelled';
