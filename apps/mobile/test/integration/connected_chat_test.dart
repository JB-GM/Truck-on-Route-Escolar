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
}
