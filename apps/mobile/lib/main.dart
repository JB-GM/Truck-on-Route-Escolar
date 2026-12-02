import 'package:flutter/material.dart';

void main() => runApp(const TruckMobileApp());

class TruckMobileApp extends StatelessWidget {
  const TruckMobileApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route',
    theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    home: Scaffold(
      appBar: AppBar(title: const Text('Truck on Route')),
      body: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Base inicial del proyecto'),
              SizedBox(height: 24),
              ListTile(
                leading: Icon(Icons.map_outlined),
                title: Text('Consulta ciudadana'),
                subtitle: Text(
                  'Sin cuenta. Mapa y rutas pendientes de integrar.',
                ),
              ),
              ListTile(
                leading: Icon(Icons.local_shipping_outlined),
                title: Text('Acceso para choferes'),
                subtitle: Text(
                  'Inicio de sesión y recorrido pendientes de integrar.',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
