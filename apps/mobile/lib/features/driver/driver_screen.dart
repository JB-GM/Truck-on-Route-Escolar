import 'package:flutter/material.dart';

import 'driver_controller.dart';
import 'driver_models.dart';

/// Pantalla del chofer: asignación del día, acciones del recorrido y puntos.
class DriverScreen extends StatelessWidget {
  const DriverScreen({super.key, required this.controller});

  final DriverController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final assignment = controller.assignment;
        return Scaffold(
          appBar: AppBar(title: const Text('Mi recorrido')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (controller.isSampleData) const _SampleDataBanner(),
                if (assignment == null)
                  const ListTile(
                    leading: Icon(Icons.event_busy),
                    title: Text('No tienes un recorrido asignado hoy'),
                  )
                else ...[
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text('Recorrido del ${assignment.serviceDate}'),
                      subtitle: Text('Estado: ${assignment.status.label}'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Actions(controller: controller, status: assignment.status),
                  const SizedBox(height: 16),
                  Text(
                    'Puntos de recolección',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final point in assignment.points)
                    _PointTile(point: point, controller: controller),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SampleDataBanner extends StatelessWidget {
  const _SampleDataBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.tertiaryContainer,
      child: ListTile(
        leading: Icon(
          Icons.science_outlined,
          color: colors.onTertiaryContainer,
        ),
        title: Text(
          'Datos de ejemplo: esta pantalla aún no está conectada a la API. '
          'Las acciones no se envían.',
          style: TextStyle(color: colors.onTertiaryContainer),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.controller, required this.status});

  final DriverController controller;
  final ServiceStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == ServiceStatus.completed ||
        status == ServiceStatus.cancelled) {
      return Text('Recorrido ${status.label.toLowerCase()}.');
    }
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        if (controller.canStart)
          FilledButton.icon(
            onPressed: controller.start,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Iniciar recorrido'),
          ),
        if (controller.canPause)
          FilledButton.tonalIcon(
            onPressed: () async {
              final reason = await _askReason(
                context,
                title: 'Motivo de la pausa',
                confirmLabel: 'Confirmar pausa',
              );
              if (reason != null) controller.pause(reason);
            },
            icon: const Icon(Icons.pause),
            label: const Text('Pausar'),
          ),
        if (controller.canResume)
          FilledButton.icon(
            onPressed: controller.resume,
            icon: const Icon(Icons.play_arrow),
            label: const Text('Reanudar'),
          ),
        if (controller.canComplete)
          OutlinedButton.icon(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('¿Finalizar el recorrido?'),
                  content: const Text(
                    'Se dejará de publicar la ubicación del camión.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Finalizar recorrido'),
                    ),
                  ],
                ),
              );
              if (confirmed ?? false) controller.complete();
            },
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Finalizar'),
          ),
      ],
    );
  }
}

class _PointTile extends StatelessWidget {
  const _PointTile({required this.point, required this.controller});

  final ServicePoint point;
  final DriverController controller;

  @override
  Widget build(BuildContext context) {
    final reason = point.reason;
    final editable =
        controller.canMarkPoints && point.status == PointStatus.pending;
    return ListTile(
      leading: CircleAvatar(child: Text('${point.sequence}')),
      title: Text(point.name),
      subtitle: Text(
        reason == null ? point.status.label : '${point.status.label}: $reason',
      ),
      trailing: editable
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('attend-${point.id}'),
                  tooltip: 'Marcar atendido',
                  onPressed: () =>
                      controller.markPoint(point.id, PointStatus.attended),
                  icon: const Icon(Icons.check_circle_outline),
                ),
                IconButton(
                  key: Key('skip-${point.id}'),
                  tooltip: 'Marcar no atendido',
                  onPressed: () async {
                    final reason = await _askReason(
                      context,
                      title: 'Motivo de no atención',
                      confirmLabel: 'Confirmar',
                    );
                    if (reason != null) {
                      controller.markPoint(
                        point.id,
                        PointStatus.skipped,
                        reason: reason,
                      );
                    }
                  },
                  icon: const Icon(Icons.cancel_outlined),
                ),
              ],
            )
          : null,
    );
  }
}

Future<String?> _askReason(
  BuildContext context, {
  required String title,
  required String confirmLabel,
}) => showDialog<String>(
  context: context,
  builder: (context) => _ReasonDialog(title: title, confirmLabel: confirmLabel),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.title, required this.confirmLabel});

  final String title;
  final String confirmLabel;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _text,
          autofocus: true,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Motivo'),
          validator: validateReason,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_text.text.trim());
            }
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
