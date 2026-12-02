import 'package:flutter/material.dart';

import 'features/catalog/catalog_demo_shell.dart';
import 'features/dashboard/preview/admin_dashboard_preview.dart';
import 'features/dashboard/preview/preview_widgets.dart';

void main() => runApp(const TruckAdminApp());

class TruckAdminApp extends StatelessWidget {
  const TruckAdminApp({
    super.key,
    this.demoCatalog = const bool.fromEnvironment('DEMO_CATALOG'),
    this.demoAdmin = const bool.fromEnvironment('DEMO_ADMIN'),
  });

  final bool demoCatalog;
  final bool demoAdmin;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route · Administración',
    theme: demoAdmin
        ? adminPreviewTheme()
        : ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    home: demoAdmin
        ? const AdminDashboardPreview()
        : demoCatalog
        ? const CatalogDemoShell()
        : Scaffold(
            appBar: AppBar(
              title: const Text('Truck on Route · Administración'),
            ),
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
          ),
  );
}
