import 'package:flutter/material.dart';

import 'features/citizen_map/citizen_location.dart';
import 'features/driver/live_driver_screen.dart';
import 'features/citizen_map/citizen_map_screen.dart';

void main() => runApp(const TruckMobileApp());

class TruckMobileApp extends StatelessWidget {
  const TruckMobileApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1B6E3C),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    ),
    home: const _HomeScreen(),
  );
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Truck on Route'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        children: [
          Icon(
            Icons.local_shipping_rounded,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Truck on Route',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Sistema de recolección municipal',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 40),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const CitizenMapScreen(locate: currentCitizenLocation),
                ),
              ),
              child: const ListTile(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                leading: Icon(Icons.map_outlined),
                title: Text('Consulta ciudadana'),
                subtitle: Text(
                  'Sin cuenta. Rutas en recorrido y mapa del camión.',
                ),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const LiveDriverScreen(),
                ),
              ),
              child: const ListTile(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                leading: Icon(Icons.local_shipping_outlined),
                title: Text('Acceso para choferes'),
                subtitle: Text('Cuenta asignada por el administrador.'),
                trailing: Icon(Icons.chevron_right),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
