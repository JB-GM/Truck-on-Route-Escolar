import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/catalog/trucks/demo_truck_catalog.dart';

void main() {
  test('rechaza matrícula repetida aunque cambien espacios y mayúsculas', () {
    final catalog = DemoTruckCatalog(includeExamples: false);
    addTearDown(catalog.dispose);
    catalog.save(label: 'Unidad 1', plate: ' abc-123 ', active: true);
    expect(
      () => catalog.save(label: 'Unidad 2', plate: 'AbC-123', active: true),
      throwsArgumentError,
    );
    expect(catalog.trucks.single.plate, 'ABC-123');
  });

  test('editar conserva id y permite cambiar nombre, matrícula y estado', () {
    final catalog = DemoTruckCatalog();
    addTearDown(catalog.dispose);
    final id = catalog.trucks.first.id;
    catalog.save(id: id, label: 'Renombrado', plate: 'demo-001', active: false);
    expect(catalog.trucks.length, 2);
    expect(catalog.trucks.first.id, id);
    expect(catalog.trucks.first.label, 'Renombrado');
    expect(catalog.trucks.first.active, false);
    expect(
      () => catalog.save(
        id: id,
        label: 'Renombrado',
        plate: 'DEMO-002',
        active: true,
      ),
      throwsArgumentError,
    );
    expect(catalog.trucks.first.plate, 'DEMO-001');
    expect(catalog.trucks.first.active, false);
  });

  test('datos vacíos y longitudes excesivas no crean registros', () {
    final catalog = DemoTruckCatalog(includeExamples: false);
    addTearDown(catalog.dispose);
    for (final label in [' ', 'x' * 61]) {
      expect(
        () => catalog.save(label: label, plate: 'ABC', active: true),
        throwsArgumentError,
      );
    }
    for (final plate in [' ', 'x' * 21]) {
      expect(
        () => catalog.save(label: 'Unidad', plate: plate, active: true),
        throwsArgumentError,
      );
    }
    expect(catalog.trucks, isEmpty);
  });
}
