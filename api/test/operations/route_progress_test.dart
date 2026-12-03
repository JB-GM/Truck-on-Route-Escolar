import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/operations/route_progress.dart';

// Coordenadas ficticias de prueba, no son una ruta real.
const _baseLat = 19.4;
const _baseLon = -99.1;
const _metersPerDegree = 6371008.8 * math.pi / 180;

/// Convierte metros locales (x al este, y al norte) en [longitude, latitude].
List<double> _at(double x, double y) => [
  _baseLon + x / (_metersPerDegree * math.cos(_baseLat * math.pi / 180)),
  _baseLat + y / _metersPerDegree,
];

ProgressUpdate _update(
  RouteProgress route,
  double previous,
  List<double> position, {
  double maxAdvance = 2000,
}) => route.update(
  previousProgress: previous,
  latitude: position[1],
  longitude: position[0],
  maxAdvanceMeters: maxAdvance,
);

void main() {
  final straight = RouteProgress([_at(0, 0), _at(0, 1000)]);

  test('mide el avance por distancia sobre el trazado', () {
    expect(straight.totalMeters, closeTo(1000, 1));
    final result = _update(straight, 0, _at(10, 500));
    expect(result.progress, closeTo(0.5, 0.001));
    expect(result.onRoute, isTrue);
    expect(result.distanceToRouteMeters, closeTo(10, 0.5));
  });

  test('usa distancia y no índice de vértice', () {
    final uneven = RouteProgress([_at(0, 0), _at(0, 100), _at(0, 1000)]);
    expect(_update(uneven, 0, _at(0, 550)).progress, closeTo(0.55, 0.001));
  });

  test('el ruido hacia atrás no hace retroceder el avance', () {
    final result = _update(straight, 0.5, _at(0, 480));
    expect(result.progress, 0.5);
    expect(result.onRoute, isTrue);
  });

  test('fuera del corredor de 100 m conserva el avance y lo marca', () {
    final result = _update(straight, 0.3, _at(150, 600));
    expect(result.progress, 0.3);
    expect(result.onRoute, isFalse);
    expect(result.distanceToRouteMeters, greaterThan(100));
  });

  test('en un cruce no salta una vuelta por proximidad de tramos', () {
    // Sube, gira al este, baja y cruza el primer tramo en (0, 300).
    final loop = RouteProgress([
      _at(0, 0),
      _at(0, 600),
      _at(300, 600),
      _at(300, 300),
      _at(-300, 300),
    ]);
    expect(loop.totalMeters, closeTo(1800, 1));

    final firstPass = _update(loop, 0, _at(0, 300));
    expect(firstPass.progress, closeTo(300 / 1800, 0.001));

    final secondPass = _update(loop, 1300 / 1800, _at(0, 300));
    expect(secondPass.progress, closeTo(1500 / 1800, 0.001));
  });

  test('no avanza más de lo posible desde la última posición', () {
    final result = _update(straight, 0.1, _at(0, 900), maxAdvance: 200);
    expect(result.progress, 0.1);
    expect(result.onRoute, isFalse);
  });

  test('al volver de la descarga no publica el traslado', () {
    final away = _update(straight, 0.4, _at(800, 400));
    expect(away.progress, 0.4);
    expect(away.onRoute, isFalse);

    final back = _update(straight, 0.4, _at(0, 420));
    expect(back.progress, closeTo(0.42, 0.001));
    expect(back.onRoute, isTrue);
  });

  test('llega a 1 al final del trazado', () {
    expect(_update(straight, 0.95, _at(0, 1000)).progress, closeTo(1, 1e-9));
  });

  test('rechaza trazados y datos inválidos', () {
    expect(() => RouteProgress([_at(0, 0)]), throwsArgumentError);
    expect(() => RouteProgress([_at(0, 0), _at(0, 0)]), throwsArgumentError);
    expect(
      () => RouteProgress([
        [-99.1, 91.0],
        _at(0, 0),
      ]),
      throwsArgumentError,
    );
    expect(
      () => straight.update(
        previousProgress: 1.5,
        latitude: 19.4,
        longitude: -99.1,
        maxAdvanceMeters: 100,
      ),
      throwsArgumentError,
    );
    expect(
      () => straight.update(
        previousProgress: 0,
        latitude: 100,
        longitude: -99.1,
        maxAdvanceMeters: 100,
      ),
      throwsArgumentError,
    );
  });

  test('maxAdvanceFor limita el avance según el tiempo transcurrido', () {
    expect(
      RouteProgress.maxAdvanceFor(const Duration(minutes: 1)),
      closeTo(1000, 0.001),
    );
    expect(RouteProgress.maxAdvanceFor(const Duration(seconds: -5)), 0);
  });
  test('ruido GPS no salta a una calle paralela futura', () {
    final route = RouteProgress([
      [0.0, 0.0],
      [.001, 0.0],
      [.001, .001],
      [0.0, .001],
      [0.0, .00009],
      [.001, .00009],
    ]);
    final result = route.update(
      previousProgress: 0,
      latitude: .00009,
      longitude: .0003,
      maxAdvanceMeters: RouteProgress.maxAdvanceFor(const Duration(minutes: 1)),
    );
    expect(result.progress, lessThan(.1));
    expect(result.onRoute, true);
  });
}
