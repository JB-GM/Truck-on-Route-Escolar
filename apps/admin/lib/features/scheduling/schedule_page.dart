import 'package:flutter/material.dart';

import '../dashboard/preview/preview_widgets.dart';
import 'demo_schedule.dart';
import 'schedule_form_dialog.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, required this.schedule});
  final DemoSchedule schedule;
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  final _filterForm = GlobalKey<FormState>();
  String get _date => widget.schedule.selectedDate;
  late final _dateField = TextEditingController(text: _date);
  @override
  void dispose() {
    _dateField.dispose();
    super.dispose();
  }

  void _message(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _edit([DemoScheduledService? service]) async {
    final saved = await showDialog<DemoScheduledService>(
      context: context,
      builder: (_) => ScheduleFormDialog(
        schedule: widget.schedule,
        date: _date,
        service: service,
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      widget.schedule.selectDate(saved.date);
      _dateField.text = _date;
    });
    _message(
      'Programación guardada solo en esta demostración. Se pierde al recargar.',
    );
  }

  Future<void> _cancel(DemoScheduledService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar recorrido?'),
        content: Text(
          '${service.route.name} · ${service.date}\n'
          'Se liberará la asignación solo en esta demostración. No se enviarán avisos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar cancelación'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      widget.schedule.cancel(service.id);
      _message('Recorrido cancelado solo en esta demostración.');
    } on StateError catch (error) {
      _message(error.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      widget.schedule,
      widget.schedule.routes,
      widget.schedule.trucks,
    ]),
    builder: (context, _) {
      final missing = <String>[
        if (!widget.schedule.routes.routes.any((r) => r.active))
          'rutas disponibles',
        if (!widget.schedule.trucks.trucks.any((t) => t.active))
          'camiones activos',
        if (!widget.schedule.drivers.any((d) => d.active)) 'choferes activos',
      ];
      final services = widget.schedule.onDate(_date);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            'Programación de recorridos',
            'Un recorrido por ruta, camión y chofer en cada jornada.',
            action: FilledButton.icon(
              onPressed: missing.isEmpty ? () => _edit() : null,
              icon: const Icon(Icons.add),
              label: const Text('Programar recorrido'),
            ),
          ),
          const PreviewCard(
            child: Text(
              'Demostración en memoria · Choferes ficticios. '
              'Los cambios se conservan al navegar y se pierden al recargar. '
              'No se envían al servidor. Resumen y monitoreo siguen mostrando ejemplos independientes.',
            ),
          ),
          const SizedBox(height: 16),
          if (missing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Faltan ${missing.join(', ')}. Crea o activa recursos en Rutas y Camiones; '
                'los choferes se integrarán desde el módulo de identidad.',
              ),
            ),
          Form(
            key: _filterForm,
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 270,
                  child: TextFormField(
                    key: const Key('schedule-date-filter'),
                    controller: _dateField,
                    decoration: const InputDecoration(
                      labelText: 'Jornada (YYYY-MM-DD)',
                    ),
                    validator: (value) => parseServiceDate(value ?? '') == null
                        ? 'Escribe una fecha válida.'
                        : null,
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    if (_filterForm.currentState!.validate()) {
                      widget.schedule.selectDate(_dateField.text);
                    }
                  },
                  child: const Text('Consultar jornada'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${services.length} recorridos para $_date',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          if (services.isEmpty)
            const PreviewCard(
              child: Text('No hay recorridos programados para esta fecha.'),
            ),
          for (final service in services)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PreviewCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      service.route.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: StatusTag(
                        service.status.label,
                        tone: service.status == DemoServiceStatus.cancelled
                            ? TagTone.neutral
                            : TagTone.blue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Camión: ${service.truck.label} · ${service.truck.plate}\nChofer: ${service.driver.name}',
                    ),
                    Text(
                      '${service.route.points.length} puntos copiados · Ubicación pendiente de integrar',
                    ),
                    if (service.status == DemoServiceStatus.scheduled)
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => _edit(service),
                            child: const Text('Editar programación'),
                          ),
                          TextButton(
                            onPressed: () => _cancel(service),
                            child: const Text('Cancelar recorrido'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
