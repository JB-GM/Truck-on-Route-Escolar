import 'package:latlong2/latlong.dart';

class CollectionPoint {
  const CollectionPoint({
    this.id,
    required this.name,
    required this.vertexIndex,
  });

  final String? id;
  final String name;
  final int vertexIndex;
}

class AdminRoute {
  AdminRoute({
    required this.id,
    required this.name,
    required List<LatLng> path,
    required List<CollectionPoint> points,
    required this.active,
  }) : path = List.unmodifiable(path),
       points = List.unmodifiable(points);

  final String id;
  final String name;
  final List<LatLng> path;
  final List<CollectionPoint> points;
  final bool active;
}
