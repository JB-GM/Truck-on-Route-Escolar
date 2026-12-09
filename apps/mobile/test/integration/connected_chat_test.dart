import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/core/api_client.dart';
import 'package:truck_on_route_mobile/features/chat/connected_chat.dart';

void main() {
  testWidgets('fallo de envío conserva texto y reintento confirma entrega', (
    t,
  ) async {
    var fail = true, posts = 0;
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((r) async {
        if (r.method == 'POST') {
          posts++;
          return http.Response(
            fail ? '{"error":{"message":"Sin conexión"}}' : '{"id":"ok"}',
            fail ? 503 : 201,
          );
        }
        return http.Response('{"items":[]}', 200);
      }),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ConnectedChat(
          api: api,
          serviceId: 'service',
          userId: 'driver',
          status: 'active',
        ),
      ),
    );
    await t.pumpAndSettle();
    final field = find.byType(TextField);
    await t.enterText(field, 'Incidente en ruta');
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pumpAndSettle();
    expect(find.textContaining('No se envió.'), findsOneWidget);
    expect(t.widget<TextField>(field).controller!.text, 'Incidente en ruta');
    fail = false;
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pumpAndSettle();
    expect(posts, 2);
    expect(t.widget<TextField>(field).controller!.text, isEmpty);
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  // C1 · regresión: la respuesta del envío tarda y la persona sigue escribiendo.
  Future<(ApiClient, List<Completer<http.Response>>)> slowChat(
    WidgetTester t,
  ) async {
    final pending = <Completer<http.Response>>[];
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((r) {
        if (r.method == 'POST') {
          final response = Completer<http.Response>();
          pending.add(response);
          return response.future;
        }
        return Future.value(http.Response('{"items":[]}', 200));
      }),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ConnectedChat(
          api: api,
          serviceId: 'service',
          userId: 'driver',
          status: 'active',
        ),
      ),
    );
    await t.pumpAndSettle();
    return (api, pending);
  }

  testWidgets('C1: texto agregado durante un envío lento no se pierde', (
    t,
  ) async {
    final (api, pending) = await slowChat(t);
    final field = find.byType(TextField);
    await t.enterText(field, 'Mensaje A');
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pump();
    expect(pending, hasLength(1));
    await t.enterText(field, 'Mensaje A y luego B');
    pending.single.complete(http.Response('{"id":"a"}', 201));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).controller!.text, 'y luego B');
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  testWidgets('C1: texto reemplazado durante un envío lento se conserva', (
    t,
  ) async {
    final (api, pending) = await slowChat(t);
    final field = find.byType(TextField);
    await t.enterText(field, 'Mensaje A');
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pump();
    await t.enterText(field, 'Mensaje B');
    pending.single.complete(http.Response('{"id":"a"}', 201));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).controller!.text, 'Mensaje B');
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  testWidgets('C1: si el envío lento falla se conserva todo lo escrito', (
    t,
  ) async {
    final (api, pending) = await slowChat(t);
    final field = find.byType(TextField);
    await t.enterText(field, 'Mensaje A');
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pump();
    await t.enterText(field, 'Mensaje A y luego B');
    pending.single.complete(
      http.Response('{"error":{"message":"Sin conexión"}}', 503),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('No se envió.'), findsOneWidget);
    expect(t.widget<TextField>(field).controller!.text, 'Mensaje A y luego B');
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  test('C1: draftAfterSend solo quita lo que se envió', () {
    expect(draftAfterSend('Hola', 'Hola'), '');
    expect(draftAfterSend('Hola y más', 'Hola'), 'y más');
    expect(draftAfterSend('Otro texto', 'Hola'), 'Otro texto');
    expect(draftAfterSend('', 'Hola'), '');
    // Envío de solo imagen: lo escrito mientras tanto se conserva.
    expect(draftAfterSend('Pie de foto', ''), 'Pie de foto');
  });

  // Hallazgo C2 · el error sin respuesta del servidor no debe mostrar la
  // excepción técnica (URL, id del recorrido) a la persona.
  testWidgets('sin respuesta del servidor el envío muestra un texto claro', (
    t,
  ) async {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((r) async {
        if (r.method == 'POST') {
          throw http.ClientException(
            'Connection closed before full header was received',
            r.url,
          );
        }
        return http.Response('{"items":[]}', 200);
      }),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ConnectedChat(
          api: api,
          serviceId: 'service-secreto',
          userId: 'driver',
          status: 'active',
        ),
      ),
    );
    await t.pumpAndSettle();
    final field = find.byType(TextField);
    await t.enterText(field, 'Mensaje sin red');
    await t.tap(find.byTooltip('Enviar mensaje'));
    await t.pumpAndSettle();
    expect(
      find.text(
        'No se envió. Sin conexión con el servidor. '
        'Revisa la red y vuelve a intentarlo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('ClientException'), findsNothing);
    expect(find.textContaining('service-secreto'), findsNothing);
    expect(find.textContaining('http://'), findsNothing);
    expect(t.widget<TextField>(field).controller!.text, 'Mensaje sin red');
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  testWidgets('sin respuesta al cargar mensajes muestra un texto claro', (
    t,
  ) async {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      client: MockClient(
        (r) async => throw http.ClientException('Connection refused', r.url),
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: ConnectedChat(
          api: api,
          serviceId: 'service-secreto',
          userId: 'driver',
          status: 'active',
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.text(
        'Sin conexión con el servidor. Revisa la red y vuelve a intentarlo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('http://'), findsNothing);
    await t.pumpWidget(const SizedBox());
    api.close();
  });

  test(
    'chatErrorText conserva el mensaje del servidor y oculta el técnico',
    () {
      expect(
        chatErrorText(
          const ApiError(413, 'La imagen debe pesar como máximo 5 MB.'),
        ),
        'La imagen debe pesar como máximo 5 MB.',
      );
      expect(
        chatErrorText(TimeoutException('20 s')),
        'Sin conexión con el servidor. Revisa la red y vuelve a intentarlo.',
      );
      expect(
        chatErrorText(http.ClientException('x', Uri.parse('http://api.test'))),
        'Sin conexión con el servidor. Revisa la red y vuelve a intentarlo.',
      );
    },
  );
}
