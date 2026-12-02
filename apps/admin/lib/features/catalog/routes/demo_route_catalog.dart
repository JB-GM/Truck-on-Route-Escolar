import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'admin_route.dart';

/// Solo demostración en memoria. No reemplaza validación ni persistencia de API.
class DemoRouteCatalog extends ChangeNotifier {
  final List<AdminRoute> _routes = [];
  int _nextRoute = 1;
  int _nextPoint = 1;

  List<AdminRoute> get routes => List.unmodifiable(_routes);

  static String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Escribe un nombre.';
    if (name.length > 100) return 'Usa un máximo de 100 caracteres.';
    return null;
  }

  static String? validatePath(List<LatLng> path, List<CollectionPoint> points) {
    if (path.length < 2) return 'Dibuja al menos dos vértices distintos.';
    if (path.length > 2000) return 'El trazado admite hasta 2000 vértices.';
    for (var i = 0; i < path.length; i++) {
      final coordinate = path[i];
      if (!coordinate.latitude.isFinite ||
          !coordinate.longitude.isFinite ||
          coordinate.latitude < -90 ||
          coordinate.latitude > 90 ||
          coordinate.longitude < -180 ||
          coordinate.longitude > 180) {
        return 'Las coordenadas están fuera de rango.';
      }
      if (i > 0 && const Distance()(path[i - 1], coordinate) < 1) {
        return 'Dos vértices consecutivos no pueden coincidir.';
      }
    }
    if (points.isEmpty) return 'Añade al menos un punto de recolección.';
    final indices = <int>{};
    final ids = <String>{};
    for (final point in points) {
      if (validateName(point.name) != null) {
        return 'Revisa los nombres de los puntos.';
      }
      if (point.vertexIndex < 0 || point.vertexIndex >= path.length) {
        return 'Todos los puntos deben pertenecer al trazado.';
      }
      if (!indices.add(point.vertexIndex)) {
        return 'Ya hay un punto en ese vértice.';
      }
      if (point.id != null && !ids.add(point.id!)) {
        return 'Hay puntos repetidos.';
      }
    }
    return null;
  }

  void save({
    String? id,
    required String name,
    required List<LatLng> path,
    required List<CollectionPoint> points,
    required bool active,
  }) {
    final error = validateName(name) ?? validatePath(path, points);
    if (error != null) throw ArgumentError(error);
    final index = id == null
        ? -1
        : _routes.indexWhere((route) => route.id == id);
    if (id != null && index == -1) throw StateError('Ruta no encontrada.');
    final ordered = [...points]
      ..sort((a, b) => a.vertexIndex.compareTo(b.vertexIndex));
    final route = AdminRoute(
      id:
          id ??
          '00000000-0000-4000-8001-${(_nextRoute++).toString().padLeft(12, '0')}',
      name: name.trim(),
      path: path,
      points: ordered
          .map(
            (point) => CollectionPoint(
              id:
                  point.id ??
                  '00000000-0000-4000-8002-${(_nextPoint++).toString().padLeft(12, '0')}',
              name: point.name.trim(),
              vertexIndex: point.vertexIndex,
            ),
          )
          .toList(),
      active: active,
    );
    if (index == -1) {
      _routes.add(route);
    } else {
      _routes[index] = route;
    }
    notifyListeners();
  }
}
