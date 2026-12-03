import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:truck_on_route_admin/features/catalog/catalog_demo_shell.dart';
import 'package:truck_on_route_admin/features/catalog/routes/admin_route.dart';
import 'package:truck_on_route_admin/features/catalog/routes/demo_route_catalog.dart';
import 'package:truck_on_route_admin/features/catalog/routes/route_catalog_screen.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester, DemoRouteCatalog catalog) async {
    tester.view.physicalSize = const Size(1360, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: RouteCatalogScreen(catalog: catalog, loadMapTiles: false),
      ),
    );
    if (catalog.routes.isEmpty) {
      await tester.tap(find.text('Nueva ruta'));
    } else {
      await tester.tap(find.byTooltip('Editar ruta Centro'));
    }
    await tester.pumpAndSettle();
  }

  Future<void> coordinates(
    WidgetTester tester,
    String latitude,
    String longitude,
  ) async {
    final lat = find.byKey(const Key('vertex-latitude'));
    await reveal(tester, lat);
    await tester.enterText(lat, latitude);
    await tester.enterText(
      find.byKey(const Key('vertex-longitude')),
      longitude,
    );
    await tester.pumpAndSettle();
    final add = find.text('Agregar vértice');
    await reveal(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
  }

  Future<void> collectionPoint(
    WidgetTester tester,
    int vertex,
    String name,
  ) async {
    final pointButton = find.byTooltip('Punto en vértice $vertex');
    if (pointButton.evaluate().isEmpty) {
      final expand = find.text('Ver vértices y añadir puntos');
      await reveal(tester, expand);
      await tester.tap(expand);
      await tester.pumpAndSettle();
    }
    await reveal(tester, pointButton);
    await tester.tap(pointButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('point-name')), name);
    await tester.tap(find.text('Guardar punto'));
    await tester.pumpAndSettle();
  }

  DemoRouteCatalog savedRoute() => DemoRouteCatalog()
    ..save(
      name: 'Centro',
      path: const [LatLng(19.4326, -99.1332), LatLng(19.4336, -99.1322)],
      points: const [CollectionPoint(name: 'Mercado', vertexIndex: 1)],
      active: true,
    );

  testWidgets(
    'crea ruta con coordenadas y puntos ordenados sin pedir teselas',
    (tester) async {
      final catalog = DemoRouteCatalog();
      addTearDown(catalog.dispose);
      await openEditor(tester, catalog);
      await tester.enterText(
        find.byKey(const Key('route-name')),
        'Ruta Centro',
      );
      await coordinates(tester, '19,4326', '-99.1332');
      await coordinates(tester, '19.4336', '-99.1322');
      await collectionPoint(tester, 2, 'Mercado');
      await collectionPoint(tester, 1, 'Parque');
      await tester.tap(find.text('Guardar ruta'));
      await tester.pumpAndSettle();
      expect(find.text('Ruta Centro'), findsOneWidget);
      expect(catalog.routes.single.path.length, 2);
      expect(catalog.routes.single.points.map((point) => point.name), [
        'Parque',
        'Mercado',
      ]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'clics en mapa dibujan y modo puntos abre el nombre sobre un vértice',
    (tester) async {
      final catalog = DemoRouteCatalog();
      addTearDown(catalog.dispose);
      await openEditor(tester, catalog);
      final map = find.byKey(const Key('route-map'));
      await reveal(tester, map);
      final center = tester.getCenter(map);
      await tester.tapAt(center + const Offset(-70, 0));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tapAt(center + const Offset(70, 0));
      await tester.pumpAndSettle();
      expect(find.text('2 vértices · 0 puntos de recolección'), findsOneWidget);
      final mode = find.widgetWithText(ChoiceChip, 'Puntos de recolección');
      await reveal(tester, mode);
      await tester.tap(mode);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(mode).selected, true);
      await reveal(tester, map);
      await tester.tapAt(tester.getCenter(map) + const Offset(-70, 0));
      // El mapa espera el plazo de doble toque antes de emitir un toque simple.
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('point-name')), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    },
  );

  testWidgets('coordenadas inválidas y ruta incompleta no se guardan', (
    tester,
  ) async {
    final catalog = DemoRouteCatalog();
    addTearDown(catalog.dispose);
    await openEditor(tester, catalog);
    await tester.tap(find.text('Guardar ruta'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un nombre.'), findsOneWidget);
    expect(
      find.text('Dibuja al menos dos vértices distintos.'),
      findsOneWidget,
    );
    await coordinates(tester, '91', '181');
    expect(find.text('Usa un número entre -90.0 y 90.0.'), findsOneWidget);
    expect(find.text('Usa un número entre -180.0 y 180.0.'), findsOneWidget);
    expect(catalog.routes, isEmpty);
  });

  testWidgets('cancelar edición no cambia ruta ni puntos guardados', (
    tester,
  ) async {
    final catalog = savedRoute();
    addTearDown(catalog.dispose);
    final original = catalog.routes.single;
    await openEditor(tester, catalog);
    await tester.enterText(
      find.byKey(const Key('route-name')),
      'Cambios sin guardar',
    );
    await coordinates(tester, '19.4346', '-99.1312');
    await collectionPoint(tester, 2, 'Otro nombre');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(identical(catalog.routes.single, original), true);
    expect(catalog.routes.single.path.length, 2);
    expect(catalog.routes.single.points.single.name, 'Mercado');
  });

  testWidgets('deshacer vértice elimina su punto solo en borrador', (
    tester,
  ) async {
    final catalog = savedRoute();
    addTearDown(catalog.dispose);
    await openEditor(tester, catalog);
    final undo = find.text('Deshacer vértice');
    await reveal(tester, undo);
    await tester.tap(undo);
    await tester.pumpAndSettle();
    expect(find.text('1 vértices · 0 puntos de recolección'), findsOneWidget);
    await tester.tap(find.text('Guardar ruta'));
    await tester.pumpAndSettle();
    expect(
      find.text('Dibuja al menos dos vértices distintos.'),
      findsOneWidget,
    );
    expect(catalog.routes.single.path.length, 2);
    expect(catalog.routes.single.points.length, 1);
  });

  testWidgets('edición guarda nombre y disponibilidad conservando ids', (
    tester,
  ) async {
    final catalog = savedRoute();
    addTearDown(catalog.dispose);
    final id = catalog.routes.single.id;
    final pointId = catalog.routes.single.points.single.id;
    await openEditor(tester, catalog);
    await tester.enterText(
      find.byKey(const Key('route-name')),
      'Ruta renombrada',
    );
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.text('Guardar ruta'));
    await tester.pumpAndSettle();
    expect(find.text('¿Desactivar ruta?'), findsOneWidget);
    await tester.tap(find.text('Volver al editor'));
    await tester.pumpAndSettle();
    expect(catalog.routes.single.name, 'Centro');
    expect(catalog.routes.single.active, true);
    await tester.tap(find.text('Guardar ruta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    expect(catalog.routes.single.name, 'Ruta renombrada');
    expect(catalog.routes.single.active, false);
    expect(catalog.routes.single.id, id);
    expect(catalog.routes.single.points.single.id, pointId);
  });

  testWidgets('editor a 360 px no desborda controles', (tester) async {
    final catalog = DemoRouteCatalog();
    addTearDown(catalog.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: RouteCatalogScreen(catalog: catalog, loadMapTiles: false),
      ),
    );
    await tester.tap(find.text('Nueva ruta'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('vertex-latitude')));
    await tester.pumpAndSettle();
    expect(find.text('Guardar ruta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cambiar sección conserva camión editado', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CatalogDemoShell(loadMapTiles: false)),
    );
    await tester.tap(find.byTooltip('Editar Unidad de ejemplo 01'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Unidad renombrada',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Rutas'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay rutas guardadas.'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Camiones'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unidad renombrada'), findsOneWidget);
  });
}
