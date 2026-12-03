import 'package:flutter/material.dart';

import '../../catalog/routes/admin_route.dart';
import '../../catalog/routes/demo_route_catalog.dart';
import '../../catalog/routes/route_editor_screen.dart';
import 'preview_widgets.dart';

class DashboardRoutesPage extends StatefulWidget {
  const DashboardRoutesPage({
    super.key,
    required this.catalog,
    required this.loadMapTiles,
  });
  final DemoRouteCatalog catalog;
  final bool loadMapTiles;

  @override
  State<DashboardRoutesPage> createState() => _DashboardRoutesPageState();
}

class _DashboardRoutesPageState extends State<DashboardRoutesPage> {
  String _search = '';
  bool? _active;

  Future<void> _edit([AdminRoute? route]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RouteEditorScreen(
          catalog: widget.catalog,
          route: route,
          loadMapTiles: widget.loadMapTiles,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Ruta guardada solo en esta demostración. Se pierde al recargar.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.catalog,
    builder: (context, _) {
      final routes = widget.catalog.routes;
      final visible = routes
          .where(
            (route) =>
                (_active == null || route.active == _active) &&
                route.name.toLowerCase().contains(_search),
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeading(
            'Rutas',
            '${routes.length} guardadas en demostración',
            action: PreviewAction('Nueva ruta', onPressed: () => _edit()),
          ),
          const PreviewCard(
            child: Text(
              'Demostración en memoria: los cambios se conservan al navegar y se '
              'pierden al recargar. No se envían a la API ni modifican recorridos '
              'programados o el resumen de ejemplo.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (value) =>
                setState(() => _search = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              labelText: 'Buscar ruta por nombre',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in <(String, bool?)>[
                ('Todas', null),
                ('Disponibles', true),
                ('Desactivadas', false),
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
                routes.isEmpty
                    ? 'Aún no hay rutas. Dibuja la primera y añade sus puntos de recolección.'
                    : 'No hay rutas que coincidan con la búsqueda y el filtro.',
              ),
            ),
          for (final route in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PreviewCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.route_outlined,
                          color: AdminColors.green,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            route.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Editar ruta ${route.name}',
                          onPressed: () => _edit(route),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                      ],
                    ),
                    Text(
                      '${route.path.length} vértices · ${route.points.length} puntos de recolección',
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: StatusTag(
                        route.active ? 'Disponible' : 'Desactivada',
                        tone: route.active ? TagTone.green : TagTone.neutral,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final (index, point) in route.points.indexed)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text('${index + 1}. ${point.name}'),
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
