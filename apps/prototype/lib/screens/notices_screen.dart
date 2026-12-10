import 'package:flutter/material.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  static const _notices = [
    (
      title: 'Cambio de horario en Zona Norte',
      date: '09 dic 2026  08:00',
      body: 'El recorrido de la Zona Norte se adelanta 1 hora este jueves.',
    ),
    (
      title: 'Suspensión por día festivo',
      date: '08 dic 2026  14:30',
      body: 'No habrá servicio el 12 de diciembre por día festivo oficial.',
    ),
    (
      title: 'Nuevo punto de recolección',
      date: '05 dic 2026  09:15',
      body: 'Se agrega la calle Morelos #45 al recorrido del sector 3.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Avisos del servicio'),
      actions: [
        IconButton(
          tooltip: 'Actualizar',
          icon: const Icon(Icons.refresh),
          onPressed: () {},
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final notice in _notices)
          ListTile(
            leading: const Icon(Icons.campaign_outlined),
            title: Text(notice.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notice.body),
                const SizedBox(height: 2),
                Text(
                  notice.date,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
            isThreeLine: true,
          ),
        const SizedBox(height: 16),
        Text(
          'Se actualiza cada minuto mientras esta pantalla está abierta.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}
