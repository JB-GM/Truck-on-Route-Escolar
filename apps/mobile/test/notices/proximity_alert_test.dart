import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/notices/proximity_alert.dart';

void main() {
  group('ProximityAlertTracker', () {
    test('avisa al llegar a 5 minutos o menos', () {
      final tracker = ProximityAlertTracker();
      expect(
        tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: 6),
        isFalse,
      );
      expect(
        tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: 5),
        isTrue,
      );
    });

    test('no repite el aviso del mismo punto y servicio en la sesión', () {
      final tracker = ProximityAlertTracker();
      expect(
        tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: 4),
        isTrue,
      );
      for (final eta in [3, 1, 0, 5]) {
        expect(
          tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: eta),
          isFalse,
          reason: 'eta $eta',
        );
      }
      expect(tracker.wasAlerted(serviceId: 's1', pointId: 'p1'), isTrue);
    });

    test('otro punto u otro servicio sí avisan', () {
      final tracker = ProximityAlertTracker();
      tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: 2);
      expect(
        tracker.shouldAlert(serviceId: 's1', pointId: 'p2', etaMinutes: 2),
        isTrue,
      );
      expect(
        tracker.shouldAlert(serviceId: 's2', pointId: 'p1', etaMinutes: 2),
        isTrue,
      );
    });

    test('sin ETA (pausa, sin GPS, atendido) nunca avisa', () {
      final tracker = ProximityAlertTracker();
      expect(
        tracker.shouldAlert(serviceId: 's1', pointId: 'p1', etaMinutes: null),
        isFalse,
      );
      expect(tracker.wasAlerted(serviceId: 's1', pointId: 'p1'), isFalse);
    });

    test('una sesión nueva vuelve a avisar', () {
      ProximityAlertTracker().shouldAlert(
        serviceId: 's1',
        pointId: 'p1',
        etaMinutes: 3,
      );
      expect(
        ProximityAlertTracker().shouldAlert(
          serviceId: 's1',
          pointId: 'p1',
          etaMinutes: 3,
        ),
        isTrue,
      );
    });
  });

  test('el texto siempre dice que la llegada es aproximada', () {
    expect(
      proximityAlertMessage(pointName: 'Mercado', minutes: 4),
      'El camión llegará a Mercado en unos 4 min (aproximado).',
    );
    expect(
      proximityAlertMessage(pointName: 'Mercado', minutes: 0),
      'El camión está por llegar a Mercado (aproximado).',
    );
  });

  testWidgets('muestra el aviso dentro de la app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showProximityAlert(context, pointName: 'Mercado', minutes: 3),
              child: const Text('probar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('probar'));
    await tester.pump();
    expect(
      find.text('El camión llegará a Mercado en unos 3 min (aproximado).'),
      findsOneWidget,
    );
  });
}
