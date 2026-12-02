import 'package:flutter/material.dart';

import 'demo_route_catalog.dart';

class PointNameDialog extends StatefulWidget {
  const PointNameDialog({super.key, this.initialName});

  final String? initialName;

  @override
  State<PointNameDialog> createState() => _PointNameDialogState();
}

class _PointNameDialogState extends State<PointNameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _name.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Punto de recolección'),
    content: Form(
      key: _form,
      child: TextFormField(
        key: const Key('point-name'),
        controller: _name,
        autofocus: true,
        maxLength: 100,
        decoration: const InputDecoration(labelText: 'Nombre del punto'),
        validator: DemoRouteCatalog.validateName,
        onFieldSubmitted: (_) => _save(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _save, child: const Text('Guardar punto')),
    ],
  );
}
