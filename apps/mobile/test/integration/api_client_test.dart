import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:truck_on_route_mobile/core/api_client.dart';

void main() {
  test('envía bearer y JSON y conserva el error HTTP', () async {
    var expired = 0;
    final api = ApiClient(
      baseUrl: 'http://api.test',
      token: () async => 'test-session',
      onExpired: () => expired++,
      client: MockClient((r) async {
        expect(r.url.path, '/api/v1/contact');
        expect(r.headers['authorization'], 'Bearer test-session');
        expect(jsonDecode(r.body), {'phone': '5555555555'});
        return http.Response(
          jsonEncode({
            'error': {'message': 'Sesión vencida'},
          }),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    await expectLater(
      api.request('PATCH', '/contact', {'phone': '5555555555'}),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 401)
            .having((e) => e.message, 'message', 'Sesión vencida'),
      ),
    );
    expect(expired, 1);
    api.close();
  });
  test('multipart e imagen usan autenticación; sin URL pública', () async {
    final api = ApiClient(
      baseUrl: 'http://api.test',
      token: () async => 'test-session',
      client: MockClient((r) async {
        expect(r.headers['authorization'], 'Bearer test-session');
        if (r.method == 'POST') {
          expect(r.url.path, '/api/v1/services/service/messages');
          expect(r.headers['content-type'], startsWith('multipart/form-data'));
          expect(r.body, contains('name="text"'));
          expect(r.body, contains('name="image"'));
          return http.Response('{"id":"message"}', 201);
        }
        expect(r.url.path, '/api/v1/images/message');
        return http.Response.bytes([1, 2, 3], 200);
      }),
    );
    expect(
      (await api.message(
        'service',
        text: 'Aviso',
        image: Uint8List.fromList([1, 2]),
        filename: 'test.png',
      ))['id'],
      'message',
    );
    expect(await api.image('message'), [1, 2, 3]);
    api.close();
  });
}
