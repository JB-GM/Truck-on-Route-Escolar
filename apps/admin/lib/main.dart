import 'package:flutter/material.dart';

import 'features/catalog/trucks/truck_catalog_screen.dart';

void main() => runApp(const TruckAdminApp());

class TruckAdminApp extends StatelessWidget {
  const TruckAdminApp({
    super.key,
    this.demoCatalog = const bool.fromEnvironment('DEMO_CATALOG'),
  });

  final bool demoCatalog;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route · Administración',
    theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    home: demoCatalog
        ? const TruckCatalogScreen()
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
