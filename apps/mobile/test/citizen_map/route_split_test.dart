import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/route_split.dart';

void main() {
  // Sobre el ecuador: segmentos desiguales de proporción 1:3.
  // Contar vértices pondría la mitad en [0.001, 0]; por distancia es [0.002, 0].
  const unequal = [
    [0.0, 0.0],
    [0.001, 0.0],
    [0.004, 0.0],
  ];

  Matcher vertices(List<List<double>> expected) => orderedEquals([
    for (final v in expected)
      orderedEquals([closeTo(v[0], 1e-9), closeTo(v[1], 1e-9)]),
  ]);

  group('splitRouteByProgress con segmentos desiguales', () {
    test('progress 0: todo pendiente (verde)', () {
      final split = splitRouteByProgress(unequal, 0);
      expect(split.travelled, isEmpty);
      expect(split.pending, vertices(unequal));
    });

    test('progress 0.5: corta por distancia, no por vértices', () {
      final split = splitRouteByProgress(unequal, 0.5);
      expect(
        split.travelled,
        vertices([
          [0.0, 0.0],
          [0.001, 0.0],
          [0.002, 0.0],
        ]),
      );
      expect(
        split.pending,
        vertices([
          [0.002, 0.0],
          [0.004, 0.0],
        ]),
      );
    });

    test('progress 1: todo recorrido (gris)', () {
      final split = splitRouteByProgress(unequal, 1);
      expect(split.travelled, vertices(unequal));
      expect(split.pending, isEmpty);
    });

    test('corte justo sobre un vértice no duplica puntos', () {
      final split = splitRouteByProgress(unequal, 0.25);
      expect(
        split.travelled,
        vertices([
          [0.0, 0.0],
          [0.001, 0.0],
        ]),
      );
      expect(
        split.pending,
        vertices([
          [0.001, 0.0],
          [0.004, 0.0],
        ]),
      );
    });
  });

  test('fuera del ecuador respeta la distancia real (longitud comprimida)', () {
    // Ruta en L cerca de Ciudad de México: este y luego norte.
    const path = [
      [-99.130, 19.430],
      [-99.127, 19.430],
      [-99.127, 19.431],
    ];
    final split = splitRouteByProgress(path, 0.5);
    final travelled = _lengthMeters(split.travelled, path);
    final pending = _lengthMeters(split.pending, path);
    expect(travelled, closeTo(pending, 1e-6));
    expect(split.travelled.last, split.pending.first);
  });

  test('ignora segmentos de longitud cero', () {
    const path = [
      [0.0, 0.0],
      [0.0, 0.0],
      [0.002, 0.0],
    ];
    final split = splitRouteByProgress(path, 0.5);
    expect(
      split.travelled,
      vertices([
        [0.0, 0.0],
        [0.0, 0.0],
        [0.001, 0.0],
      ]),
    );
    expect(
      split.pending,
      vertices([
        [0.001, 0.0],
        [0.002, 0.0],
      ]),
    );
  });

  group('rechaza datos inválidos', () {
    test('menos de dos vértices', () {
      expect(
        () => splitRouteByProgress(const [
          [0.0, 0.0],
        ], 0.5),
        throwsArgumentError,
      );
    });

    test('coordenadas fuera de rango o con forma incorrecta', () {
      expect(
        () => splitRouteByProgress(const [
          [0.0, 91.0],
          [0.0, 0.0],
        ], 0.5),
        throwsArgumentError,
      );
      expect(
        () => splitRouteByProgress(const [
          [0.0],
          [0.0, 0.0],
        ], 0.5),
        throwsArgumentError,
      );
    });

    test('trazado sin longitud', () {
      expect(
        () => splitRouteByProgress(const [
          [1.0, 1.0],
          [1.0, 1.0],
        ], 0.5),
        throwsArgumentError,
      );
    });

    test('progress fuera de 0..1 o NaN', () {
      for (final progress in [-0.1, 1.1, double.nan]) {
        expect(
          () => splitRouteByProgress(unequal, progress),
          throwsArgumentError,
        );
      }
    });
  });
}

/// Longitud en metros con la misma proyección local que usa la API.
double _lengthMeters(List<List<double>> line, List<List<double>> fullPath) {
  const earthRadius = 6371008.8;
  final lat0 =
      fullPath.map((v) => v[1]).reduce((a, b) => a + b) / fullPath.length;
  final cosLat0 = math.cos(lat0 * math.pi / 180);
  var total = 0.0;
  for (var i = 1; i < line.length; i++) {
    final dx = (line[i][0] - line[i - 1][0]) * math.pi / 180 * cosLat0;
    final dy = (line[i][1] - line[i - 1][1]) * math.pi / 180;
    total += earthRadius * math.sqrt(dx * dx + dy * dy);
  }
  return total;
}
