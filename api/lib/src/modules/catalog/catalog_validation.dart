import '../public_routes/public_route_presenter.dart' show distanceToPathMeters;

class CatalogError implements Exception {
  const CatalogError(this.status, this.code, this.message);
  final int status;
  final String code, message;
}

Never invalid(String message) =>
    throw CatalogError(400, 'validation_error', message);
Never conflict(String message) => throw CatalogError(409, 'conflict', message);
Never missing() =>
    throw const CatalogError(404, 'not_found', 'Recurso no disponible.');

void fields(
  Map<String, dynamic> data,
  Set<String> allowed, {
  Set<String> required = const {},
}) {
  if (data.isEmpty ||
      data.keys.any((key) => !allowed.contains(key)) ||
      !required.every(data.containsKey)) {
    invalid('Revisa los campos obligatorios y los campos permitidos.');
  }
}

String text(Object? value, String field, int max) {
  if (value is! String ||
      value.trim().isEmpty ||
      value.trim().runes.length > max) {
    invalid('$field admite de 1 a $max caracteres.');
  }
  return (value).trim();
}

String uuid(Object? value) {
  if (value is! String ||
      !RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(value)) {
    invalid('Identificador inválido.');
  }
  return (value).toLowerCase();
}

String date(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    invalid('La fecha debe usar YYYY-MM-DD.');
  }
  final result = DateTime.tryParse(value);
  if (result == null ||
      result.year < 1 ||
      result.toIso8601String().substring(0, 10) != value) {
    invalid('Fecha inválida.');
  }
  return value;
}

Map<String, dynamic> truckData(
  Map<String, dynamic> data, {
  bool patch = false,
}) {
  fields(data, {
    'label',
    'plate',
    if (patch) 'active',
  }, required: patch ? {} : {'label', 'plate'});
  if (data.containsKey('label')) {
    data['label'] = text(data['label'], 'Nombre', 60);
  }
  if (data.containsKey('plate')) {
    data['plate'] = text(data['plate'], 'Matrícula', 20).toUpperCase();
  }
  if (data.containsKey('active') && data['active'] is! bool) {
    invalid('active debe ser boolean.');
  }
  return data;
}

Map<String, dynamic> routeData(
  Map<String, dynamic> data, {
  bool patch = false,
}) {
  fields(data, {
    'name',
    'path',
    'points',
    if (patch) 'active',
  }, required: patch ? {} : {'name', 'path', 'points'});
  if (data.containsKey('name')) {
    data['name'] = text(data['name'], 'Nombre', 100);
  }
  if (data.containsKey('active') && data['active'] is! bool) {
    invalid('active debe ser boolean.');
  }
  if (data.containsKey('path')) {
    final raw = data['path'];
    if (raw is! List || raw.length < 2 || raw.length > 2000) {
      invalid('El trazado admite de 2 a 2000 vértices.');
    }
    final path = <List<double>>[];
    for (final vertex in raw) {
      if (vertex is! List ||
          vertex.length != 2 ||
          vertex.any((n) => n is! num || !n.isFinite)) {
        invalid('Coordenadas inválidas.');
      }
      final pair = (vertex).map((n) => (n as num).toDouble()).toList();
      if (pair[0] < -180 || pair[0] > 180 || pair[1] < -90 || pair[1] > 90) {
        invalid('Coordenadas fuera de rango.');
      }
      if (path.isNotEmpty &&
          path.last[0] == pair[0] &&
          path.last[1] == pair[1]) {
        invalid('Vértices consecutivos repetidos.');
      }
      path.add(pair);
    }
    data['path'] = path;
  }
  if (data.containsKey('points')) {
    final raw = data['points'];
    if (raw is! List || raw.isEmpty) invalid('Añade al menos un punto.');
    final points = <Map<String, dynamic>>[];
    final ids = <String>{};
    for (final entry in raw) {
      if (entry is! Map<String, dynamic>) invalid('Punto inválido.');
      final point = Map<String, dynamic>.from(entry as Map);
      fields(
        point,
        {'name', 'latitude', 'longitude', 'sequence', if (patch) 'id'},
        required: {'name', 'latitude', 'longitude', 'sequence'},
      );
      point['name'] = text(point['name'], 'Punto', 100);
      for (final key in ['latitude', 'longitude']) {
        final v = point[key];
        final limit = key == 'latitude' ? 90 : 180;
        if (v is! num || !v.isFinite || v < -limit || v > limit) {
          invalid('Coordenadas de punto inválidas.');
        }
      }
      if (point['sequence'] is! int) invalid('Secuencia inválida.');
      if (point.containsKey('id')) {
        point['id'] = uuid(point['id']);
        if (!ids.add(point['id'])) invalid('Puntos repetidos.');
      }
      points.add(point);
    }
    points.sort(
      (a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int),
    );
    for (var i = 0; i < points.length; i++) {
      if (points[i]['sequence'] != i + 1) {
        invalid('Los puntos deben tener secuencias consecutivas desde 1.');
      }
    }
    data['points'] = points;
  }
  return data;
}

void pointsOnPath(Map<String, dynamic> route) {
  final path = [
    for (final vertex in route['path'] as List)
      [for (final n in vertex as List) (n as num).toDouble()],
  ];
  for (final point in route['points'] as List) {
    if (distanceToPathMeters(
          path,
          (point['latitude'] as num).toDouble(),
          (point['longitude'] as num).toDouble(),
        ) >
        100) {
      invalid('Un punto está a más de 100 m del trazado.');
    }
  }
}
