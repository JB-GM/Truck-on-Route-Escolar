import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/chat/chat_message.dart';

void main() {
  test('lee la lista del contrato con texto, imagen o ambos', () {
    final messages = ChatMessage.listFromJson({
      'items': [
        {
          'id': 'm1',
          'service_id': 's1',
          'sender_id': 'admin',
          'text': 'Hola',
          'image_id': null,
          'created_at': '2026-12-03T14:00:00Z',
        },
        {
          'id': 'm2',
          'service_id': 's1',
          'sender_id': 'chofer',
          'text': null,
          'image_id': 'm2',
          'created_at': '2026-12-03T14:01:00Z',
        },
      ],
    });
    expect(messages.first.text, 'Hola');
    expect(messages.first.hasImage, isFalse);
    expect(messages.last.text, isNull);
    expect(messages.last.imageId, 'm2');
    expect(messages.last.createdAt, DateTime.utc(2026, 12, 3, 14, 1));
  });

  test('exige contenido y respeta el máximo de 2000 caracteres', () {
    expect(validateMessageText(null), isNotNull);
    expect(validateMessageText('   '), isNotNull);
    expect(validateMessageText('', hasImage: true), isNull);
    expect(validateMessageText('Listo'), isNull);
    expect(validateMessageText('x' * 2000), isNull);
    expect(validateMessageText('x' * 2001), isNotNull);
  });

  test('no acepta mensajes nuevos en servicios finalizados o cancelados', () {
    for (final status in ['scheduled', 'active', 'paused']) {
      expect(chatAcceptsMessages(status), isTrue, reason: status);
    }
    for (final status in ['completed', 'cancelled']) {
      expect(chatAcceptsMessages(status), isFalse, reason: status);
    }
  });
}
