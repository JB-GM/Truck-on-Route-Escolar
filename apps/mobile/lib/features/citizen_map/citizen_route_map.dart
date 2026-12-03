import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'citizen_map_controller.dart';
import 'map_view_data.dart';
import 'public_route_models.dart';

/// Color del tramo ya recorrido.
const travelledColor = Color(0xFF8D9C94);

/// Color del tramo pendiente.
const pendingColor = Color(0xFF2E7D32);

/// Mapa de la ruta con teselas de OpenStreetMap y atribución visible.
///
/// Solo representa [CitizenMapViewData]: el corte gris/verde, los marcadores y
/// el encuadre ya vienen calculados. [loadTiles] es false en pruebas para no
/// pedir teselas a la red.
class CitizenRouteMap extends StatelessWidget {
  const CitizenRouteMap({
    super.key,
    required this.data,
    required this.routeId,
    this.loadTiles = true,
    this.height = 280,
  });

  final CitizenMapViewData data;

  /// Cambia el encuadre inicial al cambiar de ruta.
  final String routeId;
  final bool loadTiles;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bounds = data.bounds;
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          key: ValueKey(routeId),
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds(
                LatLng(bounds.south, bounds.west),
                LatLng(bounds.north, bounds.east),
              ),
              padding: const EdgeInsets.all(24),
              maxZoom: 17,
            ),
            backgroundColor: const Color(0xFFE9EFEA),
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            if (loadTiles)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.tuescuela.truck_on_route_mobile',
                maxNativeZoom: 19,
              ),
            PolylineLayer(
              polylines: [
                if (data.travelled.length >= 2)
                  Polyline(
                    points: _toLatLng(data.travelled),
                    color: travelledColor,
                    strokeWidth: 6,
                  ),
                if (data.pending.length >= 2)
                  Polyline(
                    points: _toLatLng(data.pending),
                    color: pendingColor,
                    strokeWidth: 6,
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                for (final point in data.points)
                  Marker(
                    point: LatLng(point.latitude, point.longitude),
                    width: 30,
                    height: 30,
                    child: _PointBadge(point: point),
                  ),
                if (data.truck case final truck?)
                  Marker(
                    point: LatLng(truck.latitude, truck.longitude),
                    width: 44,
                    height: 44,
                    child: _TruckBadge(truck: truck),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: ColoredBox(
                color: const Color(0xDDFFFFFF),
                child: TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                  ),
                  child: const Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Leyenda de colores bajo el mapa.
class CitizenMapLegend extends StatelessWidget {
  const CitizenMapLegend({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        _LegendItem(travelledColor, 'Recorrido'),
        _LegendItem(pendingColor, 'Pendiente'),
      ],
    ),
  );
}

List<LatLng> _toLatLng(List<List<double>> coordinates) => [
  for (final c in coordinates) LatLng(c[1], c[0]),
];

class _TruckBadge extends StatelessWidget {
  const _TruckBadge({required this.truck});

  final TruckMarker truck;

  @override
  Widget build(BuildContext context) {
    final live = truck.display == TruckDisplay.live;
    return Tooltip(
      message: truck.label,
      child: Container(
        decoration: BoxDecoration(
          color: live ? const Color(0xFF1B5E20) : Colors.grey.shade600,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Icon(
          live ? Icons.local_shipping : Icons.pause,
          color: Colors.white,
          size: 22,
          semanticLabel: 'Camión ${truck.label}',
        ),
      ),
    );
  }
}

class _PointBadge extends StatelessWidget {
  const _PointBadge({required this.point});

  final PointMarker point;

  @override
  Widget build(BuildContext context) {
    final done = point.status == PointStatus.attended;
    final skipped = point.status == PointStatus.skipped;
    return Tooltip(
      message: point.name,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done || skipped ? Colors.grey.shade300 : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: done || skipped ? travelledColor : pendingColor,
            width: 3,
          ),
        ),
        child: Text(
          '${point.sequence}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 18, height: 4, color: color),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
