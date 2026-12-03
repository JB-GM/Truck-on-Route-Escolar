import 'package:flutter/material.dart';

import '../../catalog/trucks/demo_truck_catalog.dart';
import '../../catalog/trucks/truck.dart';
import '../../catalog/trucks/truck_form_dialog.dart';
import 'preview_widgets.dart';

/// Catálogo ficticio compartido por el shell; no llama a la API.
class DashboardTrucksPage extends StatefulWidget {
  const DashboardTrucksPage({super.key, required this.catalog});
  final DemoTruckCatalog catalog;

  @override
  State<DashboardTrucksPage> createState() => _DashboardTrucksPageState();
}

class _DashboardTrucksPageState extends State<DashboardTrucksPage> {
  String _search = '';
  bool? _active;

  Future<void> _edit([Truck? truck]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TruckFormDialog(catalog: widget.catalog, truck: truck),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Cambio guardado solo en esta demostración. Se pierde al recargar.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.catalog,
    builder: (context, _) {
      final trucks = widget.catalog.trucks;
      final visible = trucks
          .where(
            (truck) =>
                (_active == null || truck.active == _active) &&
                '${truck.label} ${truck.plate}'.toLowerCase().contains(_search),
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            'Camiones',
            '${trucks.length} registrados · ${trucks.where((t) => t.active).length} activos',
            action: PreviewAction('Registrar camión', onPressed: () => _edit()),
          ),
          const PreviewCard(
            child: Text(
              'Demostración con datos ficticios. Los cambios se conservan al navegar '
              'y se pierden al recargar. No se envían a la API ni modifican '
              'la programación o el resumen de ejemplo.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) =>
                setState(() => _search = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              labelText: 'Buscar por nombre o matrícula',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in <(String, bool?)>[
                ('Todos', null),
                ('Activos', true),
                ('Inactivos', false),
              ])
                ChoiceChip(
                  label: Text(option.$1),
                  selected: _active == option.$2,
                  onSelected: (_) => setState(() => _active = option.$2),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            PreviewCard(
              child: Text(
                trucks.isEmpty
                    ? 'Aún no hay camiones. Registra el primero para comenzar.'
                    : 'No hay camiones que coincidan con la búsqueda y el filtro.',
              ),
            ),
          for (final truck in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PreviewCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      color: AdminColors.green,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            truck.label,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(truck.plate),
                          const SizedBox(height: 8),
                          StatusTag(
                            truck.active ? 'Activo' : 'Inactivo',
                            tone: truck.active
                                ? TagTone.green
                                : TagTone.neutral,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar ${truck.label}',
                      onPressed: () => _edit(truck),
                      icon: const Icon(Icons.edit_outlined),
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
