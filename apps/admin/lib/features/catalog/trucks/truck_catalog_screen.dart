import 'package:flutter/material.dart';

import 'demo_truck_catalog.dart';
import 'truck.dart';
import 'truck_form_dialog.dart';

class TruckCatalogScreen extends StatefulWidget {
  const TruckCatalogScreen({super.key, this.catalog});

  final DemoTruckCatalog? catalog;

  @override
  State<TruckCatalogScreen> createState() => _TruckCatalogScreenState();
}

class _TruckCatalogScreenState extends State<TruckCatalogScreen> {
  late final DemoTruckCatalog _catalog;

  @override
  void initState() {
    super.initState();
    _catalog = widget.catalog ?? DemoTruckCatalog();
  }

  @override
  void dispose() {
    if (widget.catalog == null) _catalog.dispose();
    super.dispose();
  }

  Future<void> _edit([Truck? truck]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => TruckFormDialog(catalog: _catalog, truck: truck),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              truck == null ? 'Camión registrado.' : 'Camión actualizado.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Truck on Route · Administración')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1160),
        child: ListenableBuilder(
          listenable: _catalog,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Demostración con datos ficticios. Los cambios se pierden al recargar.',
                ),
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final heading = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Camiones',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_catalog.trucks.length} registrados · '
                        '${_catalog.trucks.where((truck) => truck.active).length} activos',
                      ),
                    ],
                  );
                  final add = FilledButton.icon(
                    onPressed: () => _edit(),
                    icon: const Icon(Icons.add),
                    label: const Text('Registrar camión'),
                  );
                  if (constraints.maxWidth < 560) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [heading, const SizedBox(height: 16), add],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: heading),
                      add,
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              if (_catalog.trucks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      Icon(Icons.local_shipping_outlined, size: 48),
                      SizedBox(height: 16),
                      Text('Aún no hay camiones.'),
                      Text('Registra el primero para comenzar.'),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: DataTable(
                          columnSpacing: 24,
                          columns: const [
                            DataColumn(label: Text('Camión')),
                            DataColumn(label: Text('Matrícula')),
                            DataColumn(label: Text('Estado')),
                            DataColumn(label: Text('Acciones')),
                          ],
                          rows: _catalog.trucks
                              .map(
                                (truck) => DataRow(
                                  cells: [
                                    DataCell(
                                      SizedBox(
                                        width: 260,
                                        child: Text(
                                          truck.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 160,
                                        child: Text(
                                          truck.plate,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(_status(truck)),
                                    DataCell(_editButton(truck)),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      );
                    }
                    return Column(
                      children: _catalog.trucks
                          .map(
                            (truck) => Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            truck.label,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(truck.plate),
                                          const SizedBox(height: 8),
                                          _status(truck),
                                        ],
                                      ),
                                    ),
                                    _editButton(truck),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _editButton(Truck truck) => IconButton(
    tooltip: 'Editar ${truck.label}',
    onPressed: () => _edit(truck),
    icon: const Icon(Icons.edit_outlined),
  );

  Widget _status(Truck truck) => Chip(
    avatar: Icon(
      truck.active ? Icons.check_circle_outline : Icons.pause_circle_outline,
      size: 18,
    ),
    label: Text(truck.active ? 'Activo' : 'Inactivo'),
  );
}
