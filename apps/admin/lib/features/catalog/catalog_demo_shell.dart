import 'package:flutter/material.dart';

import 'routes/route_catalog_screen.dart';
import 'trucks/truck_catalog_screen.dart';

class CatalogDemoShell extends StatefulWidget {
  const CatalogDemoShell({super.key, this.loadMapTiles = true});

  final bool loadMapTiles;

  @override
  State<CatalogDemoShell> createState() => _CatalogDemoShellState();
}

class _CatalogDemoShellState extends State<CatalogDemoShell> {
  int _selected = 0;
  bool _routesOpened = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _selected,
      children: [
        const TruckCatalogScreen(),
        if (_routesOpened)
          RouteCatalogScreen(loadMapTiles: widget.loadMapTiles)
        else
          const SizedBox.shrink(),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selected,
      onDestinationSelected: (index) => setState(() {
        _selected = index;
        if (index == 1) _routesOpened = true;
      }),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.local_shipping_outlined),
          label: 'Camiones',
        ),
        NavigationDestination(icon: Icon(Icons.route_outlined), label: 'Rutas'),
      ],
    ),
  );
}
