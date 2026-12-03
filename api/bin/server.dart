import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_postgres_repository.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_controller.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_repository.dart';

Future<void> main() async {
  final env = Platform.environment;

  Future<T> withSession<T>(Future<T> Function(Session) action) async {
    final connection = await Connection.open(
      Endpoint(
        host: env['DB_HOST'] ?? 'localhost',
        database: env['DB_NAME'] ?? 'truck',
        username: env['DB_USER'] ?? 'truck',
        password: env['DB_PASSWORD'],
      ),
      settings: const ConnectionSettings(
        sslMode: SslMode.disable,
        connectTimeout: Duration(seconds: 3),
        queryTimeout: Duration(seconds: 3),
      ),
    );
    try {
      return await action(connection);
    } finally {
      await connection.close();
    }
  }

  final publicRoutesRepository = PublicRoutesRepository(withSession);
  final handler = createHandler(
    checkDatabase: () => withSession((session) async {
      await session.execute('SELECT 1');
      return true;
    }),
    publicRoutes: PublicRoutesController(
      loadServices: publicRoutesRepository.loadActiveServices,
      loadServiceByRoute: publicRoutesRepository.loadActiveServiceByRoute,
    ),
    communication: CommunicationController(
      CommunicationService(PostgresCommunicationRepository(withSession)),
    ),
  );
  final server = await io.serve(
    handler,
    InternetAddress.anyIPv4,
    int.parse(env['PORT'] ?? '8080'),
  );
  stdout.writeln('API escuchando en puerto ${server.port}');
}
