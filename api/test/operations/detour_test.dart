import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/operations/detour.dart';
import 'package:truck_on_route_api/src/modules/operations/route_progress.dart';
import 'package:truck_on_route_api/src/modules/operations/service_rules.dart';

// Coordenadas ficticias de prueba, no son una ruta real.
const _baseLat = 19.4;
const _baseLon = -99.1;
const _metersPerDegree = 6371008.8 * math.pi / 180;

/// Convierte metros locales (x al este, y al norte) en [longitude, latitude].
List<double> _at(double x, double y) => [
  _baseLon + x / (_metersPerDegree * math.cos(_baseLat * math.pi / 180)),
  _baseLat + y / _metersPerDegree,
];

Matcher _ruleError(int statusCode) => throwsA(
  isA<ServiceRuleException>().having(
    (e) => e.statusCode,
    'statusCode',
    statusCode,
  ),
);

void main() {
  // Ruta original: 1000 m hacia el norte. El camión pausó a los 400 m.
  final original = [_at(0, 0), _at(0, 1000)];
  final lastPosition = _at(0, 400);
  // Desvío: rodea por el este y vuelve a subir.
  final detour = [_at(0, 400), _at(200, 400), _at(200, 1000)];

  DetourResult apply({
    ServiceStatus status = ServiceStatus.paused,
    List<List<double>>? remainingPath,
    List<List<double>>? pendingPoints,
    List<double>? position,
    bool withoutPosition = false,
    double progress = 0.4,
  }) => applyDetour(
    status: status,
    path: original,
    progress: progress,
    revision: 3,
    remainingPath: remainingPath ?? detour,
    pendingPoints: pendingPoints ?? [_at(200, 800)],
    lastPosition: withoutPosition ? null : (position ?? lastPosition),
  );

  test('conserva el tramo recorrido y recalcula el avance', () {
    final result = apply();

    expect(result.revision, 4);
    expect(result.path.first, original.first);
    expect(result.path[1][1], closeTo(lastPosition[1], 1e-9));
    expect(result.path.last, detour.last);
    // 400 m recorridos sobre 400 + 200 + 600 = 1200 m.
    expect(result.progress, closeTo(400 / 1200, 0.001));
  });

  test('el avance sigue funcionando sobre el nuevo trazado', () {
    final result = apply();
    final progress = RouteProgress(result.path).update(
      previousProgress: result.progress,
      latitude: _at(200, 700)[1],
      longitude: _at(200, 700)[0],
      maxAdvanceMeters: 1000,
    );
    // 400 + 200 + 300 = 900 m de 1200 m.
    expect(progress.progress, closeTo(900 / 1200, 0.001));
    expect(progress.onRoute, isTrue);
  });

  test('solo se aplica con el recorrido en pausa', () {
    for (final status in [
      ServiceStatus.scheduled,
      ServiceStatus.active,
      ServiceStatus.completed,
      ServiceStatus.cancelled,
    ]) {
      expect(() => apply(status: status), _ruleError(409));
    }
  });

  test('el nuevo tramo necesita al menos dos vértices', () {
    expect(() => apply(remainingPath: [_at(0, 400)]), _ruleError(400));
  });

  test('debe iniciar a menos de 100 m de la última posición', () {
    expect(
      () => apply(remainingPath: [_at(0, 600), _at(200, 600)]),
      _ruleError(400),
    );
  });

  test('debe pasar por los puntos pendientes', () {
    expect(() => apply(pendingPoints: [_at(0, 800)]), _ruleError(400));
  });

  test('sin posición reemplaza todo el trazado', () {
    final result = apply(
      withoutPosition: true,
      progress: 0,
      remainingPath: [_at(50, 0), _at(50, 1000)],
      pendingPoints: [_at(50, 500)],
    );
    expect(result.path.length, 2);
    expect(result.progress, 0);
    expect(result.revision, 4);
  });

  test('no modifica el trazado original', () {
    final copy = [for (final v in original) List.of(v)];
    apply();
    expect(original, copy);
  });

  test('no repite el vértice de unión (021 lo rechaza)', () {
    final result = applyDetour(
      status: ServiceStatus.paused,
      path: original,
      progress: 0,
      revision: 1,
      remainingPath: [original.first, _at(200, 0), _at(200, 1000)],
      pendingPoints: const [],
      lastPosition: original.first,
    );
    expect(result.path, hasLength(3));
    for (var i = 1; i < result.path.length; i++) {
      expect(result.path[i], isNot(equals(result.path[i - 1])));
    }
  });
}
