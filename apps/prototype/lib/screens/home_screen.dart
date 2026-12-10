import 'package:flutter/material.dart';

import 'citizen_map_screen.dart';
import 'driver_login_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Truck on Route')),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Consulta la recolección de tu municipio'),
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
                    builder: (_) => const CitizenMapScreen(),
                  ),
                ),
              ),
            ),
            Builder(
              builder: (context) => ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Acceso para choferes'),
                subtitle: const Text('Cuenta asignada por el administrador.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const DriverLoginScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
