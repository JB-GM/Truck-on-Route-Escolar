import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/catalog/trucks/demo_truck_catalog.dart';
import 'package:truck_on_route_admin/features/catalog/trucks/truck_catalog_screen.dart';
import 'package:truck_on_route_admin/main.dart';

void main() {
  testWidgets('alta desde estado vacío valida y normaliza la matrícula', (
    tester,
  ) async {
    final catalog = DemoTruckCatalog(includeExamples: false);
    addTearDown(catalog.dispose);
    await tester.pumpWidget(
      MaterialApp(home: TruckCatalogScreen(catalog: catalog)),
    );
    expect(find.text('Aún no hay camiones.'), findsOneWidget);
    expect(find.textContaining('datos ficticios'), findsOneWidget);
    await tester.tap(find.text('Registrar camión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el nombre del camión.'), findsOneWidget);
    expect(find.text('Escribe la matrícula.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), ' Unidad 03 ');
    await tester.enterText(find.byType(TextFormField).at(1), ' abc-123 ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Unidad 03'), findsOneWidget);
    expect(find.text('ABC-123'), findsOneWidget);
    expect(find.text('Camión registrado.'), findsOneWidget);
    expect(catalog.trucks.single.active, true);
  });

  testWidgets(
    'duplicado mantiene abierto el formulario y cancelar no modifica lista',
    (tester) async {
      final catalog = DemoTruckCatalog();
      addTearDown(catalog.dispose);
      await tester.pumpWidget(
        MaterialApp(home: TruckCatalogScreen(catalog: catalog)),
      );
      await tester.tap(find.text('Registrar camión'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Otra unidad');
      await tester.enterText(find.byType(TextFormField).at(1), 'demo-001');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Ya existe un camión con esa matrícula.'),
        findsOneWidget,
      );
      expect(catalog.trucks.length, 2);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Otra unidad'), findsNothing);
      expect(catalog.trucks.length, 2);
    },
  );

  testWidgets('edición de camión conserva id y cambia estado', (tester) async {
    final catalog = DemoTruckCatalog();
    addTearDown(catalog.dispose);
    final id = catalog.trucks.first.id;
    await tester.pumpWidget(
      MaterialApp(home: TruckCatalogScreen(catalog: catalog)),
    );
    await tester.tap(find.byTooltip('Editar Unidad de ejemplo 01'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Unidad renombrada',
    );
    await tester.tap(find.byType(SwitchListTile));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Desactivar camión?'), findsOneWidget);
    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    expect(find.text('Unidad renombrada'), findsOneWidget);
    expect(catalog.trucks.length, 2);
    expect(catalog.trucks.first.id, id);
    expect(catalog.trucks.first.active, false);
  });

  testWidgets('pantalla y formulario funcionan en ancho de 360', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const TruckAdminApp(demoCatalog: true));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Registrar camión'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Unidad 3');
    await tester.enterText(find.byType(TextFormField).at(1), 'ABC');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Unidad 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ancho de escritorio usa tabla y ofrece edición', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const TruckAdminApp(demoCatalog: true));
    expect(find.byType(DataTable), findsOneWidget);
    await tester.tap(find.byTooltip('Editar Unidad de ejemplo 01'));
    await tester.pumpAndSettle();
    expect(find.text('Editar camión'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
