import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_models.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_repository.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';

class EmptyRepository implements CommunicationRepository {
  @override
  Future<MunicipalityContact?> findContact() async => null;

  @override
  Future<List<Notice>> listNotices({
    String? routeId,
    required int limit,
  }) async => [];
}

void main() {
  Future<Response> get(Handler app, String path, [String method = 'GET']) =>
      Future.value(app(Request(method, Uri.parse('http://localhost/$path'))));

  final app = createHandler(
    checkDatabase: () async => true,
    communication: CommunicationController(
      CommunicationService(EmptyRepository()),
    ),
  );

  test('el router atiende contacto y avisos públicos', () async {
    final contact = await get(app, 'api/v1/public/contact');
    expect(contact.statusCode, 200);
    expect(jsonDecode(await contact.readAsString())['email'], isNull);
    final notices = await get(app, 'api/v1/public/notices');
    expect(notices.statusCode, 200);
    expect(jsonDecode(await notices.readAsString()), {'items': []});
  });

  test('las operaciones privadas siguen sin existir', () async {
    expect((await get(app, 'api/v1/contact', 'PATCH')).statusCode, 404);
    expect((await get(app, 'api/v1/notices', 'POST')).statusCode, 404);
    expect((await get(app, 'api/v1/public/contact', 'PATCH')).statusCode, 404);
  });

  test('sin controlador las rutas de comunicación no existen', () async {
    final bare = createHandler(checkDatabase: () async => true);
    expect((await get(bare, 'api/v1/public/contact')).statusCode, 404);
  });
}
