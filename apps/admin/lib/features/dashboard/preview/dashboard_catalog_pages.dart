import 'package:flutter/material.dart';

import 'preview_data.dart';
import 'preview_map.dart';
import 'preview_widgets.dart';

class DashboardCatalogPage extends StatefulWidget {
  const DashboardCatalogPage({
    super.key,
    required this.section,
    required this.loadTiles,
  });
  final DashboardSection section;
  final bool loadTiles;

  @override
  State<DashboardCatalogPage> createState() => _DashboardCatalogPageState();
}

class _DashboardCatalogPageState extends State<DashboardCatalogPage> {
  String _search = '';
  PreviewTrip _selected = previewTrips.first;

  void _form([PreviewTrip? trip]) {
    final number = trip == null ? 0 : previewTrips.indexOf(trip) + 1;
    final fields = switch (widget.section) {
      DashboardSection.routes => [
        ('Nombre de la ruta', trip?.route ?? ''),
        ('Disponibilidad', 'Disponible'),
      ],
      DashboardSection.trucks => [
        ('Nombre del camión', trip?.truck ?? ''),
        ('Matrícula', trip == null ? '' : 'DEMO-00$number'),
        ('Estado', 'Activo'),
      ],
      _ => [
        ('Usuario del chofer', trip == null ? '' : 'chofer0$number'),
        ('Nombre completo', trip?.driver ?? ''),
        ('Teléfono', trip == null ? '' : '+52 000 000 0000'),
      ],
    };
    previewForm(
      context,
      trip == null
          ? _addLabel
          : 'Ficha de ${widget.section.label.toLowerCase()}',
      fields,
    );
  }

  String get _addLabel => switch (widget.section) {
    DashboardSection.routes => 'Nueva ruta',
    DashboardSection.trucks => 'Registrar camión',
    _ => 'Crear perfil',
  };

  @override
  Widget build(BuildContext context) {
    final trips = previewTrips
        .where(
          (trip) => '${trip.route} ${trip.truck} ${trip.driver}'
              .toLowerCase()
              .contains(_search),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeading(widget.section.label, switch (widget.section) {
          DashboardSection.routes =>
            'Organiza los trazados fijos y sus puntos de recolección.',
          DashboardSection.trucks =>
            'Consulta las unidades y su asignación operativa.',
          _ => 'Perfiles de choferes y asignaciones de la jornada.',
        }, action: PreviewAction(_addLabel, onPressed: () => _form())),
        Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: SizedBox(
            width: 380,
            child: TextField(
              onChanged: (value) =>
                  setState(() => _search = value.trim().toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Buscar en ${widget.section.label.toLowerCase()}',
              ),
            ),
          ),
        ),
        if (trips.isEmpty)
          const PreviewCard(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('No hay coincidencias en los datos de ejemplo.'),
            ),
          )
        else if (widget.section == DashboardSection.routes)
          TwoColumns(
            firstFlex: 1,
            first: Column(
              children: [
                for (final trip in trips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selected = trip),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selected == trip
                                  ? AdminColors.green
                                  : AdminColors.line,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AdminColors.mint,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.route_outlined,
                                  color: AdminColors.green,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      trip.route,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '${trip.code} · 4 puntos de recolección',
                                      style: const TextStyle(
                                        color: AdminColors.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const StatusTag('Disponible'),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: AdminColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            second: PreviewCard(
              title: _selected.route,
              subtitle: 'Vista previa del trazado · Datos de ejemplo',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PreviewMap(
                    trip: _selected,
                    loadTiles: widget.loadTiles,
                    height: 300,
                  ),
                  const MapLegend(),
                  const SizedBox(height: 20),
                  const Text(
                    'Puntos de recolección',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  for (final (index, point) in [
                    'Parque de la colonia',
                    'Mercado municipal',
                    'Centro comunitario',
                    'Fin del recorrido',
                  ].indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: AdminColors.mint,
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              point,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  PreviewAction(
                    'Editar ruta',
                    icon: Icons.edit_outlined,
                    outlined: true,
                    onPressed: () => _form(_selected),
                  ),
                ],
              ),
            ),
          )
        else
          PreviewCard(
            padding: 8,
            child: PreviewTable(
              columns: widget.section == DashboardSection.trucks
                  ? const [
                      'Unidad',
                      'Matrícula',
                      'Chofer',
                      'Ruta asignada',
                      'Estado',
                      'Ficha',
                    ]
                  : const [
                      'Chofer',
                      'Usuario',
                      'Unidad',
                      'Ruta asignada',
                      'Estado',
                      'Ficha',
                    ],
              rows: [
                for (final trip in trips)
                  [
                    if (widget.section == DashboardSection.trucks)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_shipping_outlined,
                            size: 20,
                            color: AdminColors.green,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            trip.truck,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: AdminColors.mint,
                            child: Text(
                              previewInitials(trip.driver),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AdminColors.green,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            trip.driver,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    Text(
                      widget.section == DashboardSection.trucks
                          ? 'DEMO-00${previewTrips.indexOf(trip) + 1}'
                          : 'chofer0${previewTrips.indexOf(trip) + 1}',
                    ),
                    Text(
                      widget.section == DashboardSection.trucks
                          ? trip.driver
                          : trip.truck,
                    ),
                    Text(trip.route),
                    StatusTag(
                      widget.section == DashboardSection.drivers
                          ? 'Activo'
                          : trip.status,
                      tone: widget.section == DashboardSection.drivers
                          ? TagTone.green
                          : tripTone(trip.status),
                    ),
                    IconButton(
                      tooltip: 'Ver ficha ${trip.code}',
                      onPressed: () => _form(trip),
                      icon: const Icon(Icons.open_in_new, size: 18),
                    ),
                  ],
              ],
            ),
          ),
      ],
    );
  }
}
