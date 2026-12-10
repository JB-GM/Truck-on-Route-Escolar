import 'package:flutter/material.dart';

import 'contact_screen.dart';
import 'notices_screen.dart';

class CitizenMapScreen extends StatelessWidget {
  const CitizenMapScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mapa ciudadano')),
    body: Column(
      children: [
        Expanded(
          child: Container(
            color: Colors.green.shade100,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_shipping, size: 64, color: Colors.green),
                  SizedBox(height: 12),
                  Text(
                    'Camión en recorrido activo',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Colonia Centro → Zona Norte',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const NoticesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.campaign_outlined),
                    label: const Text('Avisos'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ContactScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.contact_phone_outlined),
                    label: const Text('Contacto'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
