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
    debugShowCheckedModeBanner: false,
    home: const _HomeScreen(),
  );
}

class _HomeScreen extends StatelessWidget {
  const _HomeScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primary, Color.lerp(primary, Colors.black, 0.25)!],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
                child: Column(
                  children: [
                    Icon(
                      Icons.local_shipping_rounded,
                      size: 72,
                      color: onPrimary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Truck on Route',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: onPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sistema de recolección municipal',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              children: [
                _ActionCard(
                  icon: Icons.map_rounded,
                  title: 'Consulta ciudadana',
                  subtitle: 'Sin cuenta. Rutas activas y mapa del camión.',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CitizenMapScreen(
                        locate: currentCitizenLocation,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _ActionCard(
                  icon: Icons.local_shipping_rounded,
                  title: 'Acceso para choferes',
                  subtitle: 'Cuenta asignada por el administrador.',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LiveDriverScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
