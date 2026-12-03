import 'package:flutter/material.dart';

import 'features/citizen_map/citizen_location.dart';
import 'features/citizen_map/citizen_map_screen.dart';

void main() => runApp(const TruckMobileApp());

class TruckMobileApp extends StatelessWidget {
  const TruckMobileApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route',
    theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
    home: Scaffold(
      appBar: AppBar(title: const Text('Truck on Route')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Base inicial del proyecto'),
              const SizedBox(height: 24),
              Builder(
                builder: (context) => ListTile(
                  leading: const Icon(Icons.map_outlined),
                  title: const Text('Consulta ciudadana'),
                  subtitle: const Text(
                    'Sin cuenta. Rutas en recorrido y mapa del camión.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CitizenMapScreen(
                        locate: currentCitizenLocation,
                      ),
                    ),
                  ),
                ),
              ),
              const ListTile(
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
