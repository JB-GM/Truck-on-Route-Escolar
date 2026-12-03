import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/eta/eta_calculator.dart';

// Trazados sobre el ecuador: 0,1° de longitud son unos 11 120 m.
// A 10 km/h el camión recorre unos 166,7 m por minuto.
final now = DateTime.utc(2026, 12, 3, 12);
const straight = [
  [0.0, 0.0],
  [0.1, 0.0],
];

EtaPoint point(
  String id,
  double longitude, {
  double latitude = 0,
  int? sequence,
  String status = 'pending',
}) => EtaPoint(
  id: id,
  latitude: latitude,
  longitude: longitude,
  sequence: sequence ?? int.parse(id.substring(1)),
  status: status,
);

EtaPosition at(double progress, {int secondsAgo = 10}) => EtaPosition(
  progress: progress,
  recordedAt: now.subtract(Duration(seconds: secondsAgo)),
);

List<int?> minutes({
  List<List<double>> path = straight,
  required List<EtaPoint> points,
  String status = 'active',
  EtaPosition? position,
}) => calculateEtaByPoint(
  path: path,
  points: points,
  serviceStatus: status,
  position: position,
  now: now,
).map((eta) => eta.etaMinutes).toList();

void main() {
  test('usa la distancia pendiente y redondea hacia arriba', () {
    final result = minutes(
      points: [point('p1', 0.05), point('p2', 0.1)],
      position: at(0),
    );
    expect(result, [34, 67]); // 5559,8 m → 33,4 min; 11 119,5 m → 66,7 min.
  });

  test('progress se mide por longitud real, no por índice de vértice', () {
    const uneven = [
      [0.0, 0.0],
      [0.01, 0.0],
      [0.1, 0.0],
    ];
    // Mitad de la longitud: faltan unos 5559,8 m aunque es el vértice 1 de 2.
    expect(
      minutes(path: uneven, points: [point('p1', 0.1)], position: at(0.5)),
      [34],
    );
  });

  test('sigue las esquinas del trazado en lugar de la línea recta', () {
    const corner = [
      [0.0, 0.0],
      [0.05, 0.0],
      [0.05, 0.05],
    ];
    // En línea recta serían unos 7862 m (48 min); por el trazado son 67.
    expect(
      minutes(
        path: corner,
        points: [point('p1', 0.05, latitude: 0.05)],
        position: at(0),
      ),
      [67],
    );
  });

  test('respeta el orden en rutas de ida y vuelta', () {
    const outAndBack = [
      [0.0, 0.0],
      [0.1, 0.0],
      [0.0, 0.0],
    ];
    // p2 está en la mitad del regreso, no en la mitad de la ida.
    expect(
      minutes(
        path: outAndBack,
        points: [point('p1', 0.1), point('p2', 0.05)],
        position: at(0),
      ),
      [67, 101],
    );
  });

  test('un punto pendiente que ya se pasó devuelve 0', () {
    expect(
      minutes(
        points: [point('p1', 0.05), point('p2', 0.1)],
        position: at(0.75),
      ),
      [0, 17],
    );
  });

  test('puntos atendidos u omitidos devuelven null', () {
    final result = minutes(
      points: [
        point('p1', 0.03, status: 'attended'),
        point('p2', 0.05, status: 'skipped'),
        point('p3', 0.1),
      ],
      position: at(0.25),
    );
    expect(result, [null, null, 51]);
  });

  test('pausado, finalizado o cancelado devuelven null', () {
    for (final status in ['paused', 'completed', 'cancelled', 'scheduled']) {
      expect(
        minutes(points: [point('p1', 0.1)], status: status, position: at(0)),
        [null],
        reason: status,
      );
    }
  });

  test('sin posición devuelve null', () {
    expect(minutes(points: [point('p1', 0.1)]), [null]);
  });

  test('posición con más de 120 segundos es antigua', () {
    expect(isStale(at(0, secondsAgo: 120), now), isFalse);
    expect(isStale(at(0, secondsAgo: 121), now), isTrue);
    expect(isStale(null, now), isTrue);
    expect(
      minutes(points: [point('p1', 0.1)], position: at(0, secondsAgo: 121)),
      [null],
    );
  });

  test('el resultado sigue sequence y serializa según el contrato', () {
    final result = calculateEtaByPoint(
      path: straight,
      points: [point('b', 0.1, sequence: 2), point('a', 0.05, sequence: 1)],
      serviceStatus: 'paused',
      position: at(0),
      now: now,
    );
    expect(result.map((eta) => eta.toJson()).toList(), [
      {'point_id': 'a', 'eta_minutes': null},
      {'point_id': 'b', 'eta_minutes': null},
    ]);
  });

  test('rechaza una velocidad no positiva', () {
    expect(
      () => calculateEtaByPoint(
        path: straight,
        points: [point('p1', 0.1)],
        serviceStatus: 'active',
        position: at(0),
        now: now,
        speedKmh: 0,
      ),
      throwsArgumentError,
    );
  });
}
