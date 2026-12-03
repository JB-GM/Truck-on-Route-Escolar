import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/main.dart';

void main() {
  testWidgets('sin configuración presenta acceso y no datos ficticios', (
    tester,
  ) async {
    await tester.pumpWidget(const TruckAdminApp());
    expect(find.textContaining('Configura KEYCLOAK_ISSUER'), findsOneWidget);
    expect(find.text('Base inicial del panel web'), findsNothing);
  });
}
