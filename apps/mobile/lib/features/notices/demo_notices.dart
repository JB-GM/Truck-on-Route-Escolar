import 'notice.dart';

// Avisos de ejemplo para desarrollar sin la API (issue #6).
// No provienen del servidor; se reemplazan por GET /public/notices.

final demoNotices = <Notice>[
  Notice(
    id: '00000000-0000-4000-8000-000000000101',
    routeId: '00000000-0000-4000-8000-000000000001',
    message: 'Ejemplo: la ruta Centro inició su recorrido.',
    createdAt: DateTime.utc(2026, 12, 3, 14),
  ),
  Notice(
    id: '00000000-0000-4000-8000-000000000102',
    routeId: '00000000-0000-4000-8000-000000000001',
    message: 'Ejemplo: el camión hizo una pausa para descargar.',
    createdAt: DateTime.utc(2026, 12, 3, 15, 30),
  ),
];

Future<List<Notice>> loadDemoNotices() async => demoNotices;
