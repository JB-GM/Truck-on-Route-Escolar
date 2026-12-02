import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:truck_on_route_admin/features/catalog/routes/admin_route.dart';
import 'package:truck_on_route_admin/features/catalog/routes/demo_route_catalog.dart';

void main() {
  const path = [
    LatLng(19.4326, -99.1332),
    LatLng(19.4336, -99.1322),
    LatLng(19.4346, -99.1312),
  ];

  test('ordena los puntos según trazado y conserva ids al editar', () {
    final catalog = DemoRouteCatalog();
    addTearDown(catalog.dispose);
    catalog.save(
      name: ' Centro ',
      path: path,
      points: const [
        CollectionPoint(name: 'Mercado', vertexIndex: 2),
        CollectionPoint(name: 'Parque', vertexIndex: 0),
      ],
      active: true,
    );
    final route = catalog.routes.single;
    expect(route.name, 'Centro');
    expect(route.points.map((point) => point.name), ['Parque', 'Mercado']);
    final ids = route.points.map((point) => point.id).toList();
    expect(ids.toSet().length, 2);
    expect(ids, everyElement(isNotNull));
    catalog.save(
      id: route.id,
      name: 'Centro nuevo',
      path: route.path,
      points: route.points,
      active: false,
    );
    expect(catalog.routes.length, 1);
    expect(catalog.routes.single.id, route.id);
    expect(catalog.routes.single.points.map((point) => point.id), ids);
    expect(catalog.routes.single.active, false);
  });

  test('rechaza trazados vacíos, consecutivos iguales, sin puntos o puntos fuera de ruta', () {
    final catalog = DemoRouteCatalog();
    addTearDown(catalog.dispose);
    const point = CollectionPoint(name: 'Parque', vertexIndex: 0);
    for (final invalidPath in <List<LatLng>>[
      [],
      [path.first],
      [path.first, path.first],
      List.filled(2001, path.first),
    ]) {
      expect(
        () => catalog.save(
          name: 'Centro',
          path: invalidPath,
          points: [point],
          active: true,
        ),
        throwsArgumentError,
      );
    }
    for (final points in <List<CollectionPoint>>[
      [],
      [const CollectionPoint(name: 'Fuera', vertexIndex: 4)],
      [const CollectionPoint(name: ' ', vertexIndex: 0)],
      [point, point],
    ]) {
      expect(
        () => catalog.save(
          name: 'Centro',
          path: path,
          points: points,
          active: true,
        ),
        throwsArgumentError,
      );
    }
    expect(catalog.routes, isEmpty);
  });

  test('cambios del borrador no alteran listas ya guardadas', () {
    final catalog = DemoRouteCatalog();
    addTearDown(catalog.dispose);
    final draftPath = [...path];
    final draftPoints = [const CollectionPoint(name: 'Parque', vertexIndex: 0)];
    catalog.save(
      name: 'Centro',
      path: draftPath,
      points: draftPoints,
      active: true,
    );
    draftPath.clear();
    draftPoints.clear();
    expect(catalog.routes.single.path.length, 3);
    expect(catalog.routes.single.points.length, 1);
  });
}
