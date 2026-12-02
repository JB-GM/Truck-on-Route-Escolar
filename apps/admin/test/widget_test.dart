import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_admin/main.dart';

void main() {
  testWidgets('presenta el panel como base pendiente de integración', (
    tester,
  ) async {
    await tester.pumpWidget(const TruckAdminApp());
    expect(find.text('Base inicial del panel web'), findsOneWidget);
    expect(find.textContaining('pendientes de integrar'), findsOneWidget);
  });
}
