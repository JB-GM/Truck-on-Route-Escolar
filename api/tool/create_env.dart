import 'dart:convert';
import 'dart:io';
import 'dart:math';

void main() {
  if (!File('pubspec.yaml').existsSync() ||
      !Directory('../infra').existsSync()) {
    stderr.writeln('Ejecutar desde api/: dart run tool/create_env.dart');
    exitCode = 1;
    return;
  }
  final target = File('../.env');
  if (target.existsSync()) {
    stdout.writeln('.env ya existe; se conserva.');
    return;
  }
  final random = Random.secure();
  String secret() =>
      base64UrlEncode(List.generate(30, (_) => random.nextInt(256)));
  target.writeAsStringSync('''POSTGRES_PASSWORD=${secret()}
KEYCLOAK_DB_PASSWORD=${secret()}
KEYCLOAK_ADMIN_PASSWORD=${secret()}
PGADMIN_PASSWORD=${secret()}
API_PORT=8090
KEYCLOAK_PORT=8091
PGADMIN_PORT=5090
WEB_ORIGIN=http://localhost:4200
''');
  stdout.writeln('.env creado con contraseñas locales. No subirlo a Git.');
}
