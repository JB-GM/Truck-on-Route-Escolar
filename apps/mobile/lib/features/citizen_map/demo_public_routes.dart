import 'citizen_map_controller.dart';
import 'public_route_models.dart';

/// Aviso visible mientras la pantalla usa datos ficticios.
const demoDataNotice =
    'Datos de demostración: la consulta pública real aún no está integrada.';

/// Fuente de datos ficticios para desarrollar la UI sin la API (AGENTS.md).
///
/// Simula `GET /public/routes` y `GET /public/routes/{id}` con el mismo JSON
/// del contrato. No representa rutas, camiones ni horarios reales.
class DemoPublicRoutes {
  DemoPublicRoutes({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  Future<List<PublicRouteSummary>> loadRoutes({
    String? search,
    double? latitude,
    double? longitude,
  }) async {
    final query = search?.trim().toLowerCase() ?? '';
    final items = [
      for (final route in _routes)
        if (query.isEmpty ||
            (route['name']! as String).toLowerCase().contains(query))
          {
            'id': route['id'],
            'name': route['name'],
            // En la API real la distancia se calcula en el servidor.
            'distance_m': latitude == null ? null : route['demo_distance_m'],
            'service': {
              'id': (route['service']! as Map)['id'],
              'status': (route['service']! as Map)['status'],
              'truck_label': (route['service']! as Map)['truck_label'],
            },
          },
    ];
    if (latitude != null) {
      items.sort(
        (a, b) => (a['distance_m']! as num).compareTo(b['distance_m']! as num),
      );
    } else {
      items.sort(
        (a, b) => (a['name']! as String).compareTo(b['name']! as String),
      );
    }
    return parsePublicRouteList({'items': items});
  }

  Future<PublicRouteDetail> loadDetail(String routeId) async {
    for (final route in _routes) {
      if (route['id'] == routeId) {
        return PublicRouteDetail.fromJson(
          {...route}..remove('demo_distance_m'),
        );
      }
    }
    throw const PublicRouteNotFound();
  }

  String _recordedAgo(Duration ago) =>
      _clock().toUtc().subtract(ago).toIso8601String();

  List<Map<String, Object?>> get _routes => [
    {
      'id': 'demo-route-centro',
      'name': 'DEMO · Ruta Centro',
      'demo_distance_m': 180,
      'path': const [
        [-99.1332, 19.4326],
        [-99.1310, 19.4326],
        [-99.1310, 19.4345],
        [-99.1280, 19.4345],
      ],
      'points': const [
        {
          'id': 'demo-p1',
          'name': 'DEMO · Plaza',
          'latitude': 19.4326,
          'longitude': -99.1320,
          'sequence': 1,
        },
        {
          'id': 'demo-p2',
          'name': 'DEMO · Mercado',
          'latitude': 19.4345,
          'longitude': -99.1295,
          'sequence': 2,
        },
      ],
      'service': {
        'id': 'demo-service-centro',
        'status': 'active',
        'truck_label': 'DEMO · Camión 1',
        'revision': 1,
        'position': {
          'latitude': 19.4335,
          'longitude': -99.1310,
          'recorded_at': _recordedAgo(const Duration(seconds: 30)),
          'progress': 0.45,
        },
        'stale': false,
        'eta_by_point': const [
          {'point_id': 'demo-p1', 'eta_minutes': null},
          {'point_id': 'demo-p2', 'eta_minutes': 4},
        ],
      },
    },
    {
      'id': 'demo-route-norte',
      'name': 'DEMO · Ruta Norte',
      'demo_distance_m': 950,
      'path': const [
        [-99.1400, 19.4450],
        [-99.1360, 19.4470],
        [-99.1320, 19.4480],
      ],
      'points': const [
        {
          'id': 'demo-p3',
          'name': 'DEMO · Escuela',
          'latitude': 19.4470,
          'longitude': -99.1360,
          'sequence': 1,
        },
      ],
      'service': {
        'id': 'demo-service-norte',
        'status': 'paused',
        'truck_label': 'DEMO · Camión 2',
        'revision': 1,
        'position': {
          'latitude': 19.4460,
          'longitude': -99.1380,
          'recorded_at': _recordedAgo(const Duration(minutes: 6)),
          'progress': 0.3,
        },
        'stale': true,
        'eta_by_point': const [
          {'point_id': 'demo-p3', 'eta_minutes': null},
        ],
      },
    },
  ];
}
