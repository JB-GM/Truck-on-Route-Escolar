import 'package:flutter/material.dart';

import 'features/auth/admin_auth_gate.dart';
import 'features/auth/admin_session.dart';
import 'features/dashboard/live/live_admin_dashboard.dart';
import 'features/catalog/catalog_demo_shell.dart';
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

  Widget _panel(BuildContext context) => demoAdmin
      ? const AdminDashboardPreview()
      : demoCatalog
      ? const CatalogDemoShell()
      : LiveAdminDashboard(session: AdminSessionScope.of(context));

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
            builder: (context, identity, onSignOut, _) => AdminSessionFrame(
              identity: identity,
              onSignOut: onSignOut,
              child: _panel(context),
            ),
          )
        : demoAdmin || demoCatalog
        ? _panel(context)
        : const AdminAccessScreen(
            message:
                'Configura KEYCLOAK_ISSUER para entrar a la administración.',
          ),
  );
}
