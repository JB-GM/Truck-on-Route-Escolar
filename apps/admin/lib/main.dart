import 'package:flutter/material.dart';

import 'features/auth/admin_auth_gate.dart';
import 'features/auth/admin_session.dart';
import 'features/catalog/catalog_demo_shell.dart';
import 'features/drivers/drivers_api.dart';
import 'features/drivers/drivers_screen.dart';
import 'features/dashboard/preview/admin_dashboard_preview.dart';
import 'features/dashboard/preview/preview_widgets.dart';

void main() => runApp(const TruckAdminApp());

class TruckAdminApp extends StatelessWidget {
  const TruckAdminApp({
    super.key,
    this.demoCatalog = const bool.fromEnvironment('DEMO_CATALOG'),
    this.demoAdmin = const bool.fromEnvironment('DEMO_ADMIN'),
    this.requireLogin = const String.fromEnvironment('KEYCLOAK_ISSUER') != '',
  });

  final bool demoCatalog;
  final bool demoAdmin;

  /// Con KEYCLOAK_ISSUER el panel queda detrás del login de Keycloak
  /// (tarea 2, issue #3). Sin él se conservan los modos de demostración.
  final bool requireLogin;

  Widget _panel({Widget? driversPage}) => demoAdmin
      ? AdminDashboardPreview(driversPage: driversPage)
      : demoCatalog
      ? const CatalogDemoShell()
      : Scaffold(
          appBar: AppBar(title: const Text('Truck on Route · Administración')),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 64),
                  SizedBox(height: 16),
                  Text('Base inicial del panel web'),
                  SizedBox(height: 8),
                  Text(
                    'Acceso Keycloak, camiones, choferes y rutas pendientes de integrar.',
                  ),
                ],
              ),
            ),
          ),
        );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route · Administración',
    theme: demoAdmin
        ? adminPreviewTheme()
        : ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    // El retorno de Keycloak llega a /auth/callback; la app siempre parte
    // de la raíz y AdminSession procesa el código.
    initialRoute: requireLogin ? '/' : null,
    home: requireLogin
        ? AdminAuthGate(
            createSession: AdminSession.fromEnvironment,
            builder: (context, identity, onSignOut, accessToken) =>
                AdminSessionFrame(
                  identity: identity,
                  onSignOut: onSignOut,
                  child: _panel(
                    driversPage: DriversScreen(
                      api: DriversApi.fromEnvironment(accessToken),
                    ),
                  ),
                ),
          )
        : _panel(),
  );
}
