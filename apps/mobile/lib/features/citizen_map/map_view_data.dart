import 'citizen_map_controller.dart';
import 'public_route_models.dart';
import 'route_split.dart';

/// Atribución obligatoria de OpenStreetMap, visible sobre el mapa (spec 40).
const osmAttribution = '© OpenStreetMap contributors';

/// Enlace de la atribución (política de uso de teselas de OSM).
const osmCopyrightUrl = 'https://www.openstreetmap.org/copyright';

/// Marcador del camión. Solo existe si la API envió una posición.
class TruckMarker {
  const TruckMarker({
    required this.latitude,
    required this.longitude,
    required this.display,
    required this.label,
  });

  final double latitude;
  final double longitude;

  /// Cómo representarlo: en vivo, en pausa o sin actualización.
  final TruckDisplay display;
  final String label;
}

/// Marcador de un punto de recolección.
class PointMarker {
  const PointMarker({
    required this.id,
    required this.name,
    required this.sequence,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.etaMinutes,
  });

  final String id;
  final String name;
  final int sequence;
  final double latitude;
  final double longitude;
  final PointStatus? status;

  /// ETA del servidor ya filtrada por el estado del camión; null si no aplica.
  final int? etaMinutes;
}

/// Rectángulo que debe verse al abrir el mapa.
class MapBounds {
  const MapBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  double get centerLatitude => (south + north) / 2;
  double get centerLongitude => (west + east) / 2;
}

/// Todo lo que el mapa debe dibujar para el detalle de una ruta, sin depender
/// de ningún paquete de mapas. El widget de `flutter_map` solo lo representa.
class CitizenMapViewData {
  const CitizenMapViewData({
    required this.travelled,
    required this.pending,
    required this.truck,
    required this.points,
    required this.bounds,
  });

  /// Construye los datos a partir del detalle y del estado del controlador.
  ///
  /// - Gris/verde por `progress` del servidor con [splitRouteByProgress]
  ///   (0 si no hay posición, como indica el contrato).
  /// - Sin posición no hay marcador de camión: nunca coordenadas falsas.
  factory CitizenMapViewData.fromController(CitizenMapController controller) {
    final detail = controller.detail;
    if (detail == null) {
      throw StateError('No hay detalle de ruta cargado');
    }
    return CitizenMapViewData.fromDetail(
      detail,
      display: controller.truckDisplay ?? TruckDisplay.noPosition,
      etaMinutesFor: controller.etaMinutesFor,
    );
  }

  factory CitizenMapViewData.fromDetail(
    PublicRouteDetail detail, {
    required TruckDisplay display,
    required int? Function(String pointId) etaMinutesFor,
  }) {
    final service = detail.service;
    final split = splitRouteByProgress(detail.path, service.progress);
    final position = service.position;
    final truck = position == null
        ? null
        : TruckMarker(
            latitude: position.latitude,
            longitude: position.longitude,
            display: display,
            label: service.truckLabel,
          );
    final points = [
      for (final point in detail.points)
        PointMarker(
          id: point.id,
          name: point.name,
          sequence: point.sequence,
          latitude: point.latitude,
          longitude: point.longitude,
          status: point.status,
          etaMinutes: etaMinutesFor(point.id),
        ),
    ];
    return CitizenMapViewData(
      travelled: split.travelled,
      pending: split.pending,
      truck: truck,
      points: List.unmodifiable(points),
      bounds: boundsFor([
        ...detail.path,
        for (final point in points) [point.longitude, point.latitude],
        if (truck != null) [truck.longitude, truck.latitude],
      ]),
    );
  }

  /// Tramo recorrido (gris), pares `[longitude, latitude]`.
  final List<List<double>> travelled;

  /// Tramo pendiente (verde), pares `[longitude, latitude]`.
  final List<List<double>> pending;
  final TruckMarker? truck;
  final List<PointMarker> points;
  final MapBounds bounds;
}

/// Rectángulo que contiene todos los pares `[longitude, latitude]`, con un
/// margen del 10 % y un tamaño mínimo para que un solo punto sea visible.
MapBounds boundsFor(
  List<List<double>> coordinates, {
  double marginRatio = 0.1,
  double minSpanDegrees = 0.002,
}) {
  if (coordinates.isEmpty) {
    throw ArgumentError.value(coordinates, 'coordinates', 'Sin coordenadas');
  }
  var south = coordinates.first[1];
  var north = south;
  var west = coordinates.first[0];
  var east = west;
  for (final c in coordinates.skip(1)) {
    if (c[1] < south) south = c[1];
    if (c[1] > north) north = c[1];
    if (c[0] < west) west = c[0];
    if (c[0] > east) east = c[0];
  }
  double grow(double span) {
    final padded = span * (1 + 2 * marginRatio);
    return (padded < minSpanDegrees ? minSpanDegrees : padded) - span;
  }

  final extraLat = grow(north - south) / 2;
  final extraLon = grow(east - west) / 2;
  return MapBounds(
    south: (south - extraLat).clamp(-90, 90),
    west: (west - extraLon).clamp(-180, 180),
    north: (north + extraLat).clamp(-90, 90),
    east: (east + extraLon).clamp(-180, 180),
  );
}
