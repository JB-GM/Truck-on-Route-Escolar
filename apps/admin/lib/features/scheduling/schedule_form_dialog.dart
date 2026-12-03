import 'package:flutter/material.dart';

import 'demo_schedule.dart';

class ScheduleFormDialog extends StatefulWidget {
  const ScheduleFormDialog({
    super.key,
    required this.schedule,
    required this.date,
    this.service,
  });
  final DemoSchedule schedule;
  final String date;
  final DemoScheduledService? service;

  @override
  State<ScheduleFormDialog> createState() => _ScheduleFormDialogState();
}

class _ScheduleFormDialogState extends State<ScheduleFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _date = TextEditingController(
    text: widget.service?.date ?? widget.date,
  );
  String? _routeId, _truckId, _driverId, _error;

  @override
  void initState() {
    super.initState();
    final service = widget.service;
    _routeId = service?.route.id;
    if (widget.schedule.trucks.trucks.any(
      (t) => t.active && t.id == service?.truck.id,
    )) {
      _truckId = service!.truck.id;
    }
    if (widget.schedule.drivers.any(
      (d) => d.active && d.id == service?.driver.id,
    )) {
      _driverId = service!.driver.id;
    }
  }

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    try {
      final service = widget.schedule.save(
        id: widget.service?.id,
        date: _date.text,
        routeId: _routeId!,
        truckId: _truckId!,
        driverId: _driverId!,
      );
      Navigator.pop(context, service);
    } on StateError catch (error) {
      setState(() => _error = error.message.toString());
    } on FormatException catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.service == null ? 'Programar recorrido' : 'Editar programación',
    ),
    scrollable: true,
    content: SizedBox(
      width: 440,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Demostración: choferes ficticios y cambios solo en memoria. '
              'Crear una programación no inicia el recorrido.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('service-date'),
              controller: _date,
              decoration: const InputDecoration(
                labelText: 'Fecha del municipio (YYYY-MM-DD)',
              ),
              validator: (value) => parseServiceDate(value ?? '') == null
                  ? 'Escribe una fecha válida: YYYY-MM-DD.'
                  : null,
            ),
            const SizedBox(height: 16),
            if (widget.service case final service?)
              Text(
                'Ruta: ${service.route.name}\nSe conserva el trazado y los puntos copiados.',
              )
            else
              DropdownButtonFormField<String>(
                key: const Key('service-route'),
                initialValue: _routeId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Ruta disponible'),
                items: [
                  for (final route in widget.schedule.routes.routes.where(
                    (r) => r.active,
                  ))
                    DropdownMenuItem(
                      value: route.id,
                      child: Text(route.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => _routeId = value,
                validator: (value) =>
                    value == null ? 'Selecciona una ruta.' : null,
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('service-truck'),
              initialValue: _truckId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Camión activo'),
              items: [
                for (final truck in widget.schedule.trucks.trucks.where(
                  (t) => t.active,
                ))
                  DropdownMenuItem(
                    value: truck.id,
                    child: Text(
                      '${truck.label} · ${truck.plate}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => _truckId = value,
              validator: (value) =>
                  value == null ? 'Selecciona un camión.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('service-driver'),
              initialValue: _driverId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Chofer de demostración',
              ),
              items: [
                for (final driver in widget.schedule.drivers.where(
                  (d) => d.active,
                ))
                  DropdownMenuItem(
                    value: driver.id,
                    child: Text(driver.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => _driverId = value,
              validator: (value) =>
                  value == null ? 'Selecciona un chofer.' : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _save,
        child: Text(
          widget.service == null
              ? 'Crear programación'
              : 'Guardar programación',
        ),
      ),
    ],
  );
}
