import 'dart:io';
import 'dart:convert';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:truck_on_route_api/app.dart';
import 'package:truck_on_route_api/src/core/auth.dart';
import 'package:truck_on_route_api/src/core/database.dart';
import 'package:truck_on_route_api/src/modules/communication/private_communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/private_communication_service.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_controller.dart';
import 'package:truck_on_route_api/src/modules/catalog/catalog_service.dart';
import 'package:truck_on_route_api/src/core/cors.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_controller.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_postgres_repository.dart';
import 'package:truck_on_route_api/src/modules/communication/communication_service.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_controller.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_repository.dart';
import 'package:truck_on_route_api/src/modules/identity/drivers_service.dart';
import 'package:truck_on_route_api/src/modules/identity/identity_controller.dart';
import 'package:truck_on_route_api/src/modules/identity/keycloak_admin_client.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_controller.dart';
import 'package:truck_on_route_api/src/modules/operations/operations_repository.dart';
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
      settings: ConnectionSettings(
        sslMode: (env['DB_SSL'] ?? 'disable') == 'require'
            ? SslMode.require
            : SslMode.disable,
        connectTimeout: const Duration(seconds: 3),
        queryTimeout: const Duration(seconds: 3),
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
    openApi: Map<String, dynamic>.from(
      jsonDecode(
        await File(env['OPENAPI_FILE'] ?? 'openapi.json').readAsString(),
      ) as Map,
    ),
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
    privateCommunication: identity == null
        ? null
        : PrivateCommunicationController(
            verifier: identity.verifier,
            service: PrivateCommunicationService(
              database,
              Directory(env['IMAGE_DIR'] ?? '/data/images'),
            ),
          ),
    catalog: identity == null
        ? null
        : CatalogController(
            verifier: identity.verifier,
            service: CatalogService(database),
          ),
    operations: _operations(env, withSession, database),
    drivers: _drivers(
      env,
      identity?.verifier,
      DriversRepository(database.write),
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

/// Recorridos del chofer (tarea 3): mismo criterio que [_identity], solo con
/// KEYCLOAK_ISSUER configurado; sin él siguen en 404.
OperationsController? _operations(
  Map<String, String> env,
  Future<T> Function<T>(Future<T> Function(Session) action) withSession,
  Database database,
) {
  final identity = _identity(env, withSession);
  if (identity == null) return null;
  return OperationsController(
    database: database,
    verifier: identity.verifier,
    loadDriver: identity.loadDriver,
    repository: OperationsRepository(
      withSession,
      timeZone: env['MUNICIPALITY_TZ'] ?? 'America/Mexico_City',
    ),
  );
}

/// Gestión de choferes solo con el cliente de servicio configurado.
///
/// El secreto llega por KEYCLOAK_SERVICE_CLIENT_SECRET desde el .env local;
/// nunca se escribe en logs ni se envía a Flutter.
DriversController? _drivers(
  Map<String, String> env,
  TokenVerifier? verifier,
  DriversStore store,
) {
  final secret = env['KEYCLOAK_SERVICE_CLIENT_SECRET'] ?? '';
  if (verifier == null || secret.isEmpty) {
    stdout.writeln(
      'Cliente de servicio Keycloak sin configurar: /drivers off.',
    );
    return null;
  }
  return DriversController(
    verifier: verifier,
    service: DriversService(
      store: store,
      identity: KeycloakAdminClient(
        baseUrl: Uri.parse(env['KEYCLOAK_ADMIN_URL'] ?? 'http://keycloak:8080'),
        realm: env['KEYCLOAK_REALM'] ?? 'truck',
        clientId: env['KEYCLOAK_SERVICE_CLIENT_ID'] ?? 'truck-api-service',
        clientSecret: secret,
      ),
      log: stderr.writeln,
    ),
  );
}
