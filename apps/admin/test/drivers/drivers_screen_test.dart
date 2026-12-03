import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/features/drivers/drivers_screen.dart';

import 'fake_drivers_backend.dart';

void main() {
  late FakeDriversBackend backend;

  setUp(() => backend = FakeDriversBackend());

  Future<void> open(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DriversScreen(api: backend.api())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextFormField, label), text);

  testWidgets('lista los choferes de la API', (tester) async {
    await open(tester);
    expect(find.text('Ana Chofer'), findsOneWidget);
    expect(find.text('Activo'), findsOneWidget);
  });

  testWidgets('alta: la contraseña temporal se muestra una sola vez', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    await fill(tester, 'Nombre de usuario', 'jose.nuevo');
    await fill(tester, 'Nombre completo', 'José Nuevo');
    await fill(tester, 'Teléfono', '7760000002');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();

    expect(find.text(backend.temporaryPassword), findsOneWidget);
    expect(find.textContaining('una sola'), findsWidgets);

    await tester.tap(find.text('Listo, ya la entregué'));
    await tester.pumpAndSettle();
    expect(find.text(backend.temporaryPassword), findsNothing);
    expect(find.text('José Nuevo'), findsOneWidget);
  });

  testWidgets('valida el formulario antes de llamar a la API', (tester) async {
    await open(tester);
    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    await fill(tester, 'Nombre de usuario', 'con espacio');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Entre 3 y 50'), findsOneWidget);
    expect(find.text('Escribe el nombre.'), findsOneWidget);
    expect(backend.requests.where((r) => r.method == 'POST'), isEmpty);
  });

  testWidgets('usuario repetido muestra el error en el formulario', (
    tester,
  ) async {
    backend.conflict = true;
    await open(tester);
    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    await fill(tester, 'Nombre de usuario', 'ana');
    await fill(tester, 'Nombre completo', 'Ana');
    await fill(tester, 'Teléfono', '1');
    await tester.tap(find.text('Crear'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ya existe'), findsOneWidget);
    expect(find.text('Nuevo chofer'), findsWidgets);
  });

  testWidgets('desactivar pide confirmación y actualiza el estado', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('perderá el acceso operativo'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();
    final patch = backend.requests.lastWhere((r) => r.method == 'PATCH');
    expect(jsonDecode(patch.body), {'active': false});
    expect(find.text('Inactivo'), findsOneWidget);
    expect(find.text('Reactivar'), findsOneWidget);
  });

  testWidgets('cancelar la desactivación no llama a la API', (tester) async {
    await open(tester);
    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    expect(find.text('Activo'), findsOneWidget);
  });
}
