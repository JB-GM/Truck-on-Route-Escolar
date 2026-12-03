import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/notices/notice.dart';
import 'package:truck_on_route_mobile/features/notices/notices_screen.dart';

Notice notice(String id, String message, int hour) => Notice(
  id: id,
  routeId: 'r1',
  message: message,
  createdAt: DateTime.utc(2026, 12, 3, hour),
);

void main() {
  testWidgets('muestra avisos del más reciente al más antiguo', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NoticesScreen(
          isDemo: true,
          load: () async => [
            notice('a', 'Aviso antiguo', 10),
            notice('b', 'Aviso reciente', 12),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Datos de ejemplo'), findsOneWidget);
    final recent = tester.getTopLeft(find.text('Aviso reciente')).dy;
    final old = tester.getTopLeft(find.text('Aviso antiguo')).dy;
    expect(recent, lessThan(old));
  });

  testWidgets('se actualiza cada 60 segundos y se detiene al cerrar', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: NoticesScreen(
          load: () async {
            calls++;
            return [notice('n$calls', 'Aviso $calls', 10 + calls)];
          },
        ),
      ),
    );
    await tester.pump();
    expect(calls, 1);
    expect(find.text('Aviso 1'), findsOneWidget);

    await tester.pump(const Duration(seconds: 59));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(calls, 2);
    expect(find.text('Aviso 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 3));
    expect(calls, 2);
  });

  testWidgets('si falla conserva los avisos y permite reintentar', (
    tester,
  ) async {
    var fail = false;
    await tester.pumpWidget(
      MaterialApp(
        home: NoticesScreen(
          load: () async {
            if (fail) throw Exception('sin conexión');
            return [notice('n1', 'Aviso guardado', 10)];
          },
        ),
      ),
    );
    await tester.pump();
    fail = true;
    await tester.tap(find.byTooltip('Actualizar'));
    await tester.pump();
    expect(find.text('Aviso guardado'), findsOneWidget);
    expect(find.text('No se pudieron actualizar los avisos.'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    expect(find.text('No se pudieron actualizar los avisos.'), findsNothing);
  });

  testWidgets('sin avisos muestra estado vacío', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: NoticesScreen(load: () async => [])),
    );
    await tester.pump();
    expect(find.text('Sin avisos por ahora.'), findsOneWidget);
  });
}
