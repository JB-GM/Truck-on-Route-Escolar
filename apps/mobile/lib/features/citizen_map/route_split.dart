import 'dart:math' as math;

/// Radio medio de la Tierra en metros. Mismo valor que el cálculo de avance de
/// la API (spec 30), para que el corte coincida con el `progress` del servidor.
const double _earthRadiusMeters = 6371008.8;

/// Trazado dividido en tramo recorrido (gris) y pendiente (verde).
///
/// Ambos son listas de pares `[longitude, latitude]` en orden de recorrido.
/// Si los dos tienen vértices, el último del recorrido y el primero del
/// pendiente son el mismo punto de corte, de modo que las líneas se tocan.
class RouteSplit {
  const RouteSplit({required this.travelled, required this.pending});

  /// Tramo recorrido. Vacío cuando `progress` es 0.
  final List<List<double>> travelled;

  /// Tramo pendiente. Vacío cuando `progress` es 1.
  final List<List<double>> pending;
}

/// Divide `path` según `progress` (0..1) recibido del servidor (spec 40).
///
/// - El corte se hace por distancia sobre el trazado, no por número de
///   vértices, e interpola el punto de corte dentro del segmento.
/// - La distancia usa la misma proyección local que la API: origen en el
///   primer vértice y latitud media del trazado.
/// - No calcula avance ni ETA: solo representa el dato del servidor.
///
/// Lanza [ArgumentError] si el trazado tiene menos de dos vértices, contiene
/// coordenadas inválidas o no tiene longitud, o si `progress` no está en 0..1.
RouteSplit splitRouteByProgress(List<List<double>> path, double progress) {
  if (path.length < 2) {
    throw ArgumentError.value(
      path.length,
      'path',
      'Se requieren al menos dos vértices',
    );
  }
  for (final vertex in path) {
    if (vertex.length != 2 || !_validCoordinates(vertex[1], vertex[0])) {
      throw ArgumentError.value(
        vertex,
        'path',
        'Vértice inválido; se espera [longitude, latitude]',
      );
    }
  }
  if (progress.isNaN || progress < 0 || progress > 1) {
    throw ArgumentError.value(progress, 'progress', 'Debe estar entre 0 y 1');
  }

  final segmentMeters = _segmentLengths(path);
  final totalMeters = segmentMeters.fold<double>(0, (a, b) => a + b);
  if (totalMeters <= 0) {
    throw ArgumentError.value(path, 'path', 'El trazado no tiene longitud');
  }

  List<List<double>> copy(Iterable<List<double>> vertices) => List.unmodifiable(
    [for (final v in vertices) List<double>.unmodifiable(v)],
  );

  if (progress == 0) {
    return RouteSplit(travelled: const [], pending: copy(path));
  }
  if (progress == 1) {
    return RouteSplit(travelled: copy(path), pending: const []);
  }

  final target = progress * totalMeters;
  var walked = 0.0;
  for (var i = 0; i < segmentMeters.length; i++) {
    final length = segmentMeters[i];
    if (length > 0 && walked + length >= target) {
      final fraction = (target - walked) / length;
      final start = path[i];
      final end = path[i + 1];
      final cut = List<double>.unmodifiable([
        start[0] + (end[0] - start[0]) * fraction,
        start[1] + (end[1] - start[1]) * fraction,
      ]);
      final travelled = [...copy(path.take(i + 1))];
      final pending = [...copy(path.skip(i + 1))];
      // Evitar vértices duplicados si el corte cae justo sobre un vértice.
      if (!_samePoint(travelled.last, cut)) travelled.add(cut);
      if (!_samePoint(pending.first, cut)) pending.insert(0, cut);
      return RouteSplit(
        travelled: List.unmodifiable(travelled),
        pending: List.unmodifiable(pending),
      );
    }
    walked += length;
  }
  // Solo alcanzable por redondeo con progress muy cercano a 1.
  return RouteSplit(travelled: copy(path), pending: const []);
}

List<double> _segmentLengths(List<List<double>> path) {
  final lon0 = path.first[0];
  final lat0 = path.map((v) => v[1]).reduce((a, b) => a + b) / path.length;
  final cosLat0 = math.cos(_radians(lat0));
  double x(List<double> v) =>
      _radians(v[0] - lon0) * _earthRadiusMeters * cosLat0;
  double y(List<double> v) => _radians(v[1] - lat0) * _earthRadiusMeters;
  return [
    for (var i = 1; i < path.length; i++)
      math.sqrt(
        math.pow(x(path[i]) - x(path[i - 1]), 2) +
            math.pow(y(path[i]) - y(path[i - 1]), 2),
      ),
  ];
}

bool _samePoint(List<double> a, List<double> b) =>
    (a[0] - b[0]).abs() < 1e-12 && (a[1] - b[1]).abs() < 1e-12;

bool _validCoordinates(double latitude, double longitude) =>
    latitude.isFinite &&
    longitude.isFinite &&
    latitude >= -90 &&
    latitude <= 90 &&
    longitude >= -180 &&
    longitude <= 180;

double _radians(double degrees) => degrees * math.pi / 180;
