import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_controller.dart';

void main() {
  final controller = PublicRoutesController(
    loadServices: () async => [],
    loadServiceByRoute: (_) async => null,
  );

  Future<Response> get(Handler app, String path) =>
      Future.value(app(Request('GET', Uri.parse('http://localhost/$path'))));

  test('el router atiende la consulta pública', () async {
    final app = createHandler(
      checkDatabase: () async => true,
      publicRoutes: controller,
    );
    final response = await get(app, 'api/v1/public/routes');
    expect(response.statusCode, 200);
    expect(jsonDecode(await response.readAsString()), {'items': []});
    expect(
      (await get(
        app,
        'api/v1/public/routes/11111111-1111-4111-8111-111111111111',
      )).statusCode,
      404,
    );
  });

  test('health, ready y rutas privadas no cambian', () async {
    final app = createHandler(
      checkDatabase: () async => true,
      publicRoutes: controller,
    );
    expect((await get(app, 'health')).statusCode, 200);
    expect((await get(app, 'ready')).statusCode, 200);
    final private = await get(app, 'api/v1/drivers');
    expect(private.statusCode, 404);
  });

  test('sin controlador la consulta pública no existe', () async {
    final app = createHandler(checkDatabase: () async => true);
    expect((await get(app, 'api/v1/public/routes')).statusCode, 404);
  });
}
