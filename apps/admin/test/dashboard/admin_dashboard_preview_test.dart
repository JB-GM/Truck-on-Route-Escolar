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

  testWidgets('registrar en la maqueta muestra pendiente sin añadir camión', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.trucks);
    await tester.tap(find.text('Registrar camión'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Camión sin guardar',
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Guardar cambios'),
      findsOneWidget,
    );
    expect(find.text('Camión sin guardar'), findsNothing);
    expect(previewTrips.length, 4);
  });

  testWidgets('programar y publicar son formularios visuales sin escritura', (
    tester,
  ) async {
    await open(tester);
    await navigate(tester, DashboardSection.schedule);
    await tester.tap(find.text('Programar recorrido'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear programación'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Función pendiente: Crear programación'),
      findsOneWidget,
    );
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
