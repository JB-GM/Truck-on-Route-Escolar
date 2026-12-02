import 'package:flutter/material.dart';

import 'admin_route.dart';
import 'demo_route_catalog.dart';
import 'route_editor_screen.dart';

class RouteCatalogScreen extends StatefulWidget {
  const RouteCatalogScreen({super.key, this.catalog, this.loadMapTiles = true});

  final DemoRouteCatalog? catalog;
  final bool loadMapTiles;

  @override
  State<RouteCatalogScreen> createState() => _RouteCatalogScreenState();
}

class _RouteCatalogScreenState extends State<RouteCatalogScreen> {
  late final _catalog = widget.catalog ?? DemoRouteCatalog();

  @override
  void dispose() {
    if (widget.catalog == null) _catalog.dispose();
    super.dispose();
  }

  Future<void> _edit([AdminRoute? route]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RouteEditorScreen(
          catalog: _catalog,
          route: route,
          loadMapTiles: widget.loadMapTiles,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              route == null
                  ? 'Ruta guardada en demostración.'
                  : 'Ruta actualizada.',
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
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 24,
                runSpacing: 16,
                children: [
                  Text(
                    'Rutas',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  FilledButton.icon(
                    onPressed: () => _edit(),
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva ruta'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (_catalog.routes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Column(
                    children: [
                      Icon(Icons.route_outlined, size: 48),
                      SizedBox(height: 16),
                      Text('Aún no hay rutas guardadas.'),
                      Text(
                        'Dibuja una ruta y añade sus puntos de recolección.',
                      ),
                    ],
                  ),
                ),
              for (final route in _catalog.routes)
                Card(
                  child: ListTile(
                    title: Text(route.name),
                    subtitle: Text(
                      '${route.path.length} vértices · ${route.points.length} puntos\n'
                      '${route.active ? 'Disponible para programar' : 'Desactivada'}',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Editar ruta ${route.name}',
                      onPressed: () => _edit(route),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
