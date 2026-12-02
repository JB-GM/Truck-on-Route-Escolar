import 'package:flutter/material.dart';

import 'demo_truck_catalog.dart';
import 'truck.dart';

class TruckFormDialog extends StatefulWidget {
  const TruckFormDialog({super.key, required this.catalog, this.truck});

  final DemoTruckCatalog catalog;
  final Truck? truck;

  @override
  State<TruckFormDialog> createState() => _TruckFormDialogState();
}

class _TruckFormDialogState extends State<TruckFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _plate;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.truck?.label);
    _plate = TextEditingController(text: widget.truck?.plate);
    _active = widget.truck?.active ?? true;
  }

  @override
  void dispose() {
    _label.dispose();
    _plate.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    widget.catalog.save(
      id: widget.truck?.id,
      label: _label.text,
      plate: _plate.text,
      active: _active,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.truck == null ? 'Registrar camión' : 'Editar camión'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _label,
              autofocus: true,
              maxLength: 60,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre del camión',
                hintText: 'Ejemplo: Unidad 03',
                border: OutlineInputBorder(),
              ),
              validator: widget.catalog.validateLabel,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _plate,
              maxLength: 20,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: const InputDecoration(
                labelText: 'Matrícula',
                hintText: 'Ejemplo: ABC-123',
                helperText: 'Se guardará en mayúsculas.',
                border: OutlineInputBorder(),
              ),
              validator: (value) => widget.catalog.validatePlate(
                value,
                excludingId: widget.truck?.id,
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Camión activo'),
              subtitle: const Text(
                'Los inactivos no estarán disponibles para asignar.',
              ),
              value: _active,
              onChanged: (value) => setState(() => _active = value),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar')),
    ],
  );
}
