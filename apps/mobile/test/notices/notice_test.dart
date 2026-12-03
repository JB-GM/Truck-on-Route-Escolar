import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/notices/notice.dart';

void main() {
  test('lee la lista {"items": [...]} del contrato', () {
    final notices = Notice.listFromJson({
      'items': [
        {
          'id': 'n1',
          'route_id': 'r1',
          'message': 'Inició el recorrido.',
          'created_at': '2026-12-03T14:00:00Z',
        },
      ],
    });
    expect(notices.single.id, 'n1');
    expect(notices.single.routeId, 'r1');
    expect(notices.single.message, 'Inició el recorrido.');
    expect(notices.single.createdAt, DateTime.utc(2026, 12, 3, 14));
  });

  test('formatea fecha y hora con dos dígitos', () {
    expect(formatLocalDateTime(DateTime(2026, 1, 5, 8, 7)), '05/01/2026 08:07');
  });
}
