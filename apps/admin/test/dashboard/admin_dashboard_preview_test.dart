import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/dashboard/preview/admin_dashboard_preview.dart';
import 'package:truck_on_route_admin/features/dashboard/preview/preview_data.dart';
import 'package:truck_on_route_admin/features/dashboard/preview/preview_widgets.dart';

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  Future<void> open(WidgetTester tester, {double width = 1440}) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: adminPreviewTheme(),
        home: const AdminDashboardPreview(loadMapTiles: false),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> navigate(
    WidgetTester tester,
    DashboardSection section, {
    bool narrow = false,
  }) async {
    if (narrow) {
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
    }
    final item = find.byKey(Key('nav-${section.name}'));
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  for (final width in [1440.0, 390.0]) {
    testWidgets(
      'todas las pantallas navegan sin desbordar a ${width.round()} px',
      (tester) async {
        await open(tester, width: width);
        for (final section in DashboardSection.values) {
          await navigate(tester, section, narrow: width < 1180);
          expect(find.textContaining('Vista de diseño'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: section.name);
        }
      },
    );
  }

  for (final width in [1440.0, 390.0]) {
    testWidgets('rutas crea puntos y conserva cambios al navegar a $width px', (
      tester,
    ) async {
      await open(tester, width: width);
      await navigate(tester, DashboardSection.routes, narrow: width < 1180);
      expect(find.textContaining('Aún no hay rutas.'), findsOneWidget);
      await tester.tap(find.text('Nueva ruta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar ruta'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe un nombre.'), findsOneWidget);
      expect(
        find.text('Dibuja al menos dos vértices distintos.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('route-name')),
        'Ruta Centro',
      );
      for (final lat in ['19.4326', '19.4336']) {
        final latitude = find.byKey(const Key('vertex-latitude'));
        await tester.ensureVisible(latitude);
        await tester.pumpAndSettle();
        await tester.enterText(latitude, lat);
        await tester.enterText(
          find.byKey(const Key('vertex-longitude')),
          '-99.1332',
        );
        await tester.ensureVisible(find.text('Agregar vértice'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Agregar vértice'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Guardar ruta'));
      await tester.pumpAndSettle();
      expect(
        find.text('Añade al menos un punto de recolección.'),
        findsOneWidget,
      );
      final expand = find.text('Ver vértices y añadir puntos');
      await tester.ensureVisible(expand);
      await tester.pumpAndSettle();
      await tester.tap(expand);
      await tester.pumpAndSettle();
      final point = find.byTooltip('Punto en vértice 1');
      await tester.ensureVisible(point);
      await tester.pumpAndSettle();
      await tester.tap(point);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('point-name')), 'Mercado');
      await tester.tap(find.text('Guardar punto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar ruta'));
      await tester.pumpAndSettle();
      expect(find.text('Ruta Centro'), findsOneWidget);
      expect(find.text('1. Mercado'), findsOneWidget);
      await navigate(tester, DashboardSection.trucks, narrow: width < 1180);
      await navigate(tester, DashboardSection.routes, narrow: width < 1180);
      expect(find.text('Ruta Centro'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'otra ruta');
      await tester.pumpAndSettle();
      expect(find.textContaining('No hay rutas que coincidan'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'centro');
      await tester.tap(find.text('Desactivadas'));
      await tester.pumpAndSettle();
      expect(find.text('Ruta Centro'), findsNothing);
      await tester.tap(find.text('Disponibles'));
      await tester.pumpAndSettle();
      expect(find.text('Ruta Centro'), findsOneWidget);
      await tester.tap(find.byTooltip('Editar ruta Ruta Centro'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('route-name')),
        'Cambio cancelado',
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Ruta Centro'), findsOneWidget);
      expect(find.text('Cambio cancelado'), findsNothing);
      await navigate(tester, DashboardSection.schedule, narrow: width < 1180);
      await tester.tap(find.text('Programar recorrido'));
      await tester.pumpAndSettle();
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
        await tester.tap(find.text(choice.$2).last);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(const Key('service-date')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('service-date')),
        '2026-12-04',
      );
      await tester.tap(find.text('Crear programación'));
      await tester.pumpAndSettle();
      expect(find.text('Programado'), findsOneWidget);
      await navigate(tester, DashboardSection.trucks, narrow: width < 1180);
      await navigate(tester, DashboardSection.schedule, narrow: width < 1180);
      expect(find.text('Programado'), findsOneWidget);
      expect(find.text('Ruta Centro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('camiones valida, registra y conserva datos al navegar', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.trucks);
    await tester.tap(find.text('Registrar camión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el nombre del camión.'), findsOneWidget);
    expect(find.text('Escribe la matrícula.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Unidad nueva');
    await tester.enterText(find.byType(TextFormField).last, ' demo-001 ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Ya existe un camión con esa matrícula.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, ' nueva-03 ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('NUEVA-03'), findsOneWidget);
    expect(find.textContaining('Cambio guardado solo'), findsOneWidget);
    await navigate(tester, DashboardSection.routes);
    await navigate(tester, DashboardSection.trucks);
    expect(find.text('Unidad nueva'), findsOneWidget);
    expect(previewTrips.length, 4);
  });

  testWidgets(
    'cancelar desactivación no cambia catálogo y confirmar conserva ID',
    (tester) async {
      await open(tester);
      await navigate(tester, DashboardSection.trucks);
      await tester.tap(find.byTooltip('Editar Unidad de ejemplo 01'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Desactivar camión?'), findsOneWidget);
      await tester.tap(find.text('Volver al formulario'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('2 registrados · 1 activos'), findsOneWidget);
      await tester.tap(find.byTooltip('Editar Unidad de ejemplo 01'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desactivar'));
      await tester.pumpAndSettle();
      expect(find.text('2 registrados · 0 activos'), findsOneWidget);
      expect(find.text('DEMO-001'), findsOneWidget);
    },
  );

  testWidgets('camiones busca por matrícula y filtra disponibilidad', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.trucks);
    await tester.tap(find.text('Inactivos'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO-001'), findsNothing);
    expect(find.text('DEMO-002'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'demo-001');
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No hay camiones que coincidan'),
      findsOneWidget,
    );
    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO-001'), findsOneWidget);
    expect(find.text('DEMO-002'), findsNothing);
  });
  testWidgets('publicar aviso sigue siendo formulario visual sin escritura', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.notices);
    await tester.tap(find.text('Crear aviso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publicar aviso'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Publicar aviso'),
      findsOneWidget,
    );
    expect(previewNotices.length, 3);
  });

  testWidgets('enviar y adjuntar no abren cargas ni agregan mensajes', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.messages);
    final send = find.byTooltip('Enviar mensaje');
    await tester.ensureVisible(send);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Enviar mensaje'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Adjuntar imagen'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Adjuntar imagen'),
      findsOneWidget,
    );
    expect(find.text('Imagen de ejemplo'), findsOneWidget);
  });

  testWidgets('acceso no autentica y permite volver a la demostración', (
    tester,
  ) async {
    await open(tester, width: 390);
    await tester.tap(find.byTooltip('Vista de acceso'));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenido al panel'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Continuar con Keycloak'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Iniciar sesión con Keycloak'),
      findsOneWidget,
    );
    expect(find.text('Bienvenido al panel'), findsOneWidget);
    await tester.tap(find.text('Explorar panel de ejemplo'));
    await tester.pumpAndSettle();
    expect(find.text('Resumen de la jornada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
