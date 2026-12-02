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
}
