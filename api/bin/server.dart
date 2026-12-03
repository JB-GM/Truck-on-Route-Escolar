import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/core/database.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_controller.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_service.dart';
import 'package:truck_on_route_api/src/core/cors.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_postgres_repository.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_repository.dart';
import 'package:truck_on_route_api/src/modules/identity/identity_controller.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_controller.dart';
import 'package:truck_on_route_api/src/modules/public_routes/public_routes_repository.dart';

Future<void> main() async {
  final env = Platform.environment;

  Future<T> withConnection<T>(Future<T> Function(Connection) action) async {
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

  Future<T> withSession<T>(Future<T> Function(Session) action) =>
      withConnection(action);
  final identity = _identity(env, withSession);
  final database = Database(withConnection);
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
    identity: identity,
    catalog: identity == null
        ? null
        : CatalogController(
            verifier: identity.verifier,
            service: CatalogService(database),
          ),
  );
  final server = await io.serve(
    const Pipeline().addMiddleware(cors(env['WEB_ORIGIN'])).addHandler(handler),
    InternetAddress.anyIPv4,
    int.parse(env['PORT'] ?? '8080'),
  );
  stdout.writeln('API escuchando en puerto ${server.port}');
}

/// Endpoints privados solo con KEYCLOAK_ISSUER; sin él siguen en 404.
///
/// KEYCLOAK_ISSUER es el `iss` exacto de los tokens. KEYCLOAK_JWKS_URL
/// permite leer las claves por la red interna de compose.
IdentityController? _identity(
  Map<String, String> env,
  Future<T> Function<T>(Future<T> Function(Session) action) withSession,
) {
  final issuer = env['KEYCLOAK_ISSUER'] ?? '';
  if (issuer.isEmpty) {
    stdout.writeln('KEYCLOAK_ISSUER no configurado: endpoints privados off.');
    return null;
  }
  final jwksUrl = env['KEYCLOAK_JWKS_URL'] ?? '';
  return IdentityController(
    verifier: JwtVerifier.fromJwksUrl(
      issuer: issuer,
      audience: 'truck-api',
      jwksUrl: Uri.parse(
        jwksUrl.isNotEmpty ? jwksUrl : '$issuer/protocol/openid-connect/certs',
      ),
    ),
    loadDriver: DriversRepository(withSession).findByKeycloakId,
  );
}
