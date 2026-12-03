import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/src/core/cors.dart';

void main() {
  const webOrigin = 'http://localhost:4200';
  final handler = const Pipeline()
      .addMiddleware(cors(webOrigin))
      .addHandler((_) => Response.ok('ok'));

  Request request(String method, {String? origin}) => Request(
    method,
    Uri.parse('http://localhost/api/v1/me'),
    headers: {if (origin != null) 'origin': origin},
  );

  test('preflight de WEB_ORIGIN responde 204 con cabeceras CORS', () async {
    final response = await handler(request('OPTIONS', origin: webOrigin));
    expect(response.statusCode, 204);
    expect(response.headers['access-control-allow-origin'], webOrigin);
    expect(
      response.headers['access-control-allow-headers'],
      contains('authorization'),
    );
  });

  test('petición de WEB_ORIGIN incluye allow-origin', () async {
    final response = await handler(request('GET', origin: webOrigin));
    expect(response.statusCode, 200);
    expect(response.headers['access-control-allow-origin'], webOrigin);
  });

  test('otro origen no recibe cabeceras CORS', () async {
    for (final method in ['GET', 'OPTIONS']) {
      final response = await handler(
        request(method, origin: 'http://malicioso.example'),
      );
      expect(response.headers['access-control-allow-origin'], isNull);
    }
  });

  test('sin WEB_ORIGIN configurado no se permite ningún origen', () async {
    final closed = const Pipeline()
        .addMiddleware(cors(null))
        .addHandler((_) => Response.ok('ok'));
    final response = await closed(request('GET', origin: webOrigin));
    expect(response.headers['access-control-allow-origin'], isNull);
  });
}
