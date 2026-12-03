import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:truck_on_route_admin/features/catalog/routes/admin_route.dart';
import 'package:truck_on_route_admin/features/catalog/routes/demo_route_catalog.dart';
import 'package:truck_on_route_admin/features/catalog/trucks/demo_truck_catalog.dart';
import 'package:truck_on_route_admin/features/dashboard/preview/preview_widgets.dart';
import 'package:truck_on_route_admin/features/scheduling/demo_schedule.dart';
import 'package:truck_on_route_admin/features/scheduling/schedule_page.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  late DemoRouteCatalog routes;
  late DemoTruckCatalog trucks;
  late DemoSchedule schedule;
  setUp(() {
    routes = DemoRouteCatalog()
      ..save(
        name: 'Ruta Centro',
        path: const [LatLng(19, -99), LatLng(19.001, -99)],
        points: const [CollectionPoint(name: 'Mercado', vertexIndex: 1)],
        active: true,
      );
    trucks = DemoTruckCatalog();
    schedule = DemoSchedule(routes: routes, trucks: trucks);
  });
  tearDown(() {
    schedule.dispose();
    routes.dispose();
    trucks.dispose();
  });

  Future<void> open(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: adminPreviewTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SchedulePage(schedule: schedule),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selections(WidgetTester tester) async {
    for (final choice in <(String, String)>[
      ('service-route', 'Ruta Centro'),
      ('service-truck', 'Unidad de ejemplo 01 · DEMO-001'),
      ('service-driver', 'Chofer de ejemplo 01'),
    ]) {
      final field = find.byKey(Key(choice.$1));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.textContaining('DEMO-002'), findsNothing);
      expect(find.textContaining('(inactivo)'), findsNothing);
      await tester.tap(find.text(choice.$2).last);
      await tester.pumpAndSettle();
    }
  }

  for (final width in [1440.0, 390.0]) {
    testWidgets(
      'programa, valida conflicto, edita fecha y confirma cancelación a $width px',
      (tester) async {
        await open(tester, width);
        await tester.tap(find.text('Programar recorrido'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Crear programación'));
        await tester.pumpAndSettle();
        expect(find.text('Selecciona una ruta.'), findsOneWidget);
        expect(find.text('Selecciona un camión.'), findsOneWidget);
        expect(find.text('Selecciona un chofer.'), findsOneWidget);
        final date = find.byKey(const Key('service-date'));
        await tester.ensureVisible(date);
        await tester.pumpAndSettle();
        await tester.enterText(date, '2026-02-30');
        await tester.tap(find.text('Crear programación'));
        await tester.pumpAndSettle();
        expect(
          find.text('Escribe una fecha válida: YYYY-MM-DD.'),
          findsOneWidget,
        );
        await tester.enterText(date, '2026-12-03');
        await selections(tester);
        await tester.tap(find.text('Crear programación'));
        await tester.pumpAndSettle();
        expect(find.text('Programado'), findsOneWidget);
        expect(schedule.services.length, 1);
        final id = schedule.services.single.id;

        await tester.tap(find.text('Programar recorrido'));
        await tester.pumpAndSettle();
        await selections(tester);
        await tester.tap(find.text('Crear programación'));
        await tester.pumpAndSettle();
        expect(find.textContaining('ya está asignado ese día'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(schedule.services.length, 1);

        await tester.tap(find.text('Editar programación'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('service-date')),
          '2026-12-04',
        );
        await tester.tap(find.text('Guardar programación'));
        await tester.pumpAndSettle();
        expect(schedule.services.single.id, id);
        expect(schedule.services.single.date, '2026-12-04');
        expect(find.text('1 recorridos para 2026-12-04'), findsOneWidget);
        // Esperar el aviso temporal antes de pulsar la acción inferior.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Cancelar recorrido'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancelar recorrido'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Volver'));
        await tester.pumpAndSettle();
        expect(schedule.services.single.status, DemoServiceStatus.scheduled);
        await tester.ensureVisible(find.text('Cancelar recorrido'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancelar recorrido'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirmar cancelación'));
        await tester.pumpAndSettle();
        expect(find.text('Cancelado'), findsOneWidget);
        expect(schedule.services.single.status, DemoServiceStatus.cancelled);
        expect(find.text('Editar programación'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'recursos desactivados bloquean alta y fecha inválida no cambia filtro',
    (tester) async {
      final route = routes.routes.single;
      routes.save(
        id: route.id,
        name: route.name,
        path: route.path,
        points: route.points,
        active: false,
      );
      final truck = trucks.trucks.first;
      trucks.save(
        id: truck.id,
        label: truck.label,
        plate: truck.plate,
        active: false,
      );
      await open(tester, 390);
      final add = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Programar recorrido'),
      );
      expect(add.onPressed, isNull);
      expect(
        find.textContaining('Faltan rutas disponibles, camiones activos'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('schedule-date-filter')),
        '2026-13-01',
      );
      await tester.tap(find.text('Consultar jornada'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe una fecha válida.'), findsOneWidget);
      expect(schedule.services, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
