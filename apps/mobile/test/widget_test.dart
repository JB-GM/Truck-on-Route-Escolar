import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/main.dart';

void main() {
  testWidgets('presenta los dos modos del APK sin registro público', (
    tester,
  ) async {
    await tester.pumpWidget(const TruckMobileApp());
    expect(find.text('Consulta ciudadana'), findsOneWidget);
    expect(find.text('Acceso para choferes'), findsOneWidget);
    expect(find.text('Registrarse'), findsNothing);
  });

  testWidgets('la consulta ciudadana abre el mapa sin iniciar sesión', (
    tester,
  ) async {
    await tester.pumpWidget(const TruckMobileApp());
    await tester.tap(find.text('Consulta ciudadana'));
    // La red real no responde en pruebas: el spinner no se asienta.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Rutas de recolección'), findsOneWidget);
    expect(find.text('Buscar ruta por nombre'), findsOneWidget);
    // Libera la pantalla y su consulta periódica.
    await tester.pumpWidget(const SizedBox());
  });
}
