import 'dart:io';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:truck_on_route_api/app.dart';

Future<void> main() async {
  final env = Platform.environment;
  final handler = createHandler(
    checkDatabase: () async {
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
        await connection.execute('SELECT 1');
        return true;
      } finally {
        await connection.close();
      }
    },
  );
  final server = await io.serve(
    handler,
    InternetAddress.anyIPv4,
    int.parse(env['PORT'] ?? '8080'),
  );
  stdout.writeln('API escuchando en puerto ${server.port}');
}
