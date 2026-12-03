import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/driver/driver_controller.dart';
import 'package:truck_on_route_mobile/features/driver/driver_models.dart';
import 'package:truck_on_route_mobile/features/driver/driver_screen.dart';
import 'package:truck_on_route_mobile/features/driver/sample_data.dart';

Future<DriverController> _pump(
  WidgetTester tester,
  DriverAssignment? assignment,
) async {
  final controller = DriverController(
    assignment: assignment,
    isSampleData: true,
  );
  await tester.pumpWidget(
    MaterialApp(home: DriverScreen(controller: controller)),
  );
  return controller;
}

DriverAssignment _active() =>
    sampleAssignment().copyWith(status: ServiceStatus.active);

void main() {
  testWidgets('sin asignación muestra el aviso y ningún botón', (tester) async {
    await _pump(tester, null);
    expect(find.text('No tienes un recorrido asignado hoy'), findsOneWidget);
    expect(find.text('Iniciar recorrido'), findsNothing);
  });

  testWidgets('marca los datos de ejemplo e inicia el recorrido', (
    tester,
  ) async {
    final controller = await _pump(tester, sampleAssignment());
    expect(find.textContaining('Datos de ejemplo'), findsOneWidget);

    await tester.tap(find.text('Iniciar recorrido'));
    await tester.pump();
    expect(controller.assignment!.status, ServiceStatus.active);
    expect(find.text('Pausar'), findsOneWidget);
    expect(find.text('Finalizar'), findsOneWidget);
    expect(find.text('Iniciar recorrido'), findsNothing);
  });

  testWidgets('pausar exige motivo y luego permite reanudar', (tester) async {
    final controller = await _pump(tester, _active());

    await tester.tap(find.text('Pausar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar pausa'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el motivo'), findsOneWidget);
    expect(controller.assignment!.status, ServiceStatus.active);

    await tester.enterText(find.byType(TextFormField), 'Descarga');
    await tester.tap(find.text('Confirmar pausa'));
    await tester.pumpAndSettle();
    expect(controller.assignment!.status, ServiceStatus.paused);
    expect(find.text('Reanudar'), findsOneWidget);
  });

  testWidgets('finalizar pide confirmación', (tester) async {
    final controller = await _pump(tester, _active());

    await tester.tap(find.text('Finalizar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(controller.assignment!.status, ServiceStatus.active);

    await tester.tap(find.text('Finalizar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar recorrido'));
    await tester.pumpAndSettle();
    expect(controller.assignment!.status, ServiceStatus.completed);
    expect(find.text('Recorrido finalizado.'), findsOneWidget);
  });

  testWidgets('punto no atendido requiere motivo; atendido no', (tester) async {
    final controller = await _pump(tester, _active());

    await tester.tap(find.byKey(const Key('attend-ejemplo-punto-1')));
    await tester.pump();
    expect(controller.assignment!.points[0].status, PointStatus.attended);

    await tester.tap(find.byKey(const Key('skip-ejemplo-punto-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el motivo'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Calle cerrada');
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    final skipped = controller.assignment!.points[1];
    expect(skipped.status, PointStatus.skipped);
    expect(skipped.reason, 'Calle cerrada');
    expect(find.text('No atendido: Calle cerrada'), findsOneWidget);
  });

  group('DriverController', () {
    test('rechaza transiciones no permitidas', () {
      final controller = DriverController(assignment: sampleAssignment());
      expect(() => controller.pause('Descarga'), throwsStateError);
      expect(controller.resume, throwsStateError);
      expect(controller.complete, throwsStateError);
      controller.start();
      expect(controller.start, throwsStateError);
      expect(() => controller.pause('   '), throwsArgumentError);
    });

    test('solo marca puntos durante el recorrido', () {
      final controller = DriverController(assignment: sampleAssignment());
      expect(
        () => controller.markPoint('ejemplo-punto-1', PointStatus.attended),
        throwsStateError,
      );
    });

    test('valida el motivo de 1 a 300 caracteres', () {
      expect(validateReason(''), 'Escribe el motivo');
      expect(validateReason('a' * 301), 'Máximo 300 caracteres');
      expect(validateReason('Descarga'), isNull);
    });
  });
}
