import 'package:flutter/material.dart';

class DriverRouteScreen extends StatefulWidget {
  const DriverRouteScreen({super.key});

  @override
  State<DriverRouteScreen> createState() => _DriverRouteScreenState();
}

class _DriverRouteScreenState extends State<DriverRouteScreen> {
  static const _points = [
    (seq: 1, name: 'Calle Morelos #12', status: 'Atendido'),
    (seq: 2, name: 'Av. Hidalgo #45', status: 'Atendido'),
    (seq: 3, name: 'Calle Juárez #8', status: 'Pendiente'),
    (seq: 4, name: 'Blvd. Reforma #100', status: 'Pendiente'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mi recorrido')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_shipping_outlined),
              title: const Text('Recorrido del 09/12/2026'),
              subtitle: const Text('Estado: En progreso'),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _showDialog(context, 'Pausar recorrido',
                    '¿Deseas pausar el recorrido activo?'),
                icon: const Icon(Icons.pause),
                label: const Text('Pausar'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showDialog(context, 'Finalizar recorrido',
                    'Se dejará de publicar la ubicación del camión.'),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Finalizar'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Puntos de recolección',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final point in _points)
            ListTile(
              leading: CircleAvatar(child: Text('${point.seq}')),
              title: Text(point.name),
              subtitle: Text(point.status),
              trailing: point.status == 'Pendiente'
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Marcar atendido',
                          icon: const Icon(Icons.check_circle_outline),
                          onPressed: () {},
                        ),
                        IconButton(
                          tooltip: 'Marcar no atendido',
                          icon: const Icon(Icons.cancel_outlined),
                          onPressed: () {},
                        ),
                      ],
                    )
                  : const Icon(Icons.check_circle, color: Colors.green),
            ),
        ],
      ),
    ),
  );

  Future<void> _showDialog(
    BuildContext context,
    String title,
    String content,
  ) => showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Confirmar'),
        ),
      ],
    ),
  );
}
