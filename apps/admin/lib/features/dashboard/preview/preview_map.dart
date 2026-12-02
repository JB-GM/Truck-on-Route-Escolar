import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:truck_on_route_admin/features/catalog/routes/copyright_link_stub.dart'
    if (dart.library.js_interop) 'package:truck_on_route_admin/features/catalog/routes/copyright_link_web.dart';

import 'preview_data.dart';
import 'preview_widgets.dart';

class PreviewMap extends StatelessWidget {
  const PreviewMap({
    super.key,
    required this.trip,
    this.loadTiles = true,
    this.height = 340,
  });
  final PreviewTrip trip;
  final bool loadTiles;
  final double height;

  @override
  Widget build(BuildContext context) {
    final last = (trip.progress * (trip.path.length - 1)).round();
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          key: ValueKey(trip.code),
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(trip.path),
              padding: const EdgeInsets.all(54),
              maxZoom: 15,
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
                userAgentPackageName: 'com.tuescuela.truck_on_route_admin',
                maxNativeZoom: 19,
              ),
            PolylineLayer(
              polylines: [
                Polyline(
                  points: trip.path,
                  color: AdminColors.green,
                  strokeWidth: 6,
                ),
                if (last > 0)
                  Polyline(
                    points: trip.path.take(last + 1).toList(),
                    color: const Color(0xFF8D9C94),
                    strokeWidth: 6,
                  ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: trip.path.first,
                  width: 18,
                  height: 18,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AdminColors.green, width: 4),
                    ),
                  ),
                ),
                Marker(
                  point: trip.path.last,
                  width: 22,
                  height: 22,
                  child: const Icon(
                    Icons.flag_rounded,
                    color: AdminColors.forest,
                  ),
                ),
                if (trip.status != 'Programado')
                  Marker(
                    point: trip.path[last],
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AdminColors.forest,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.local_shipping_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${trip.code} · ${trip.route}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Material(
                color: Colors.white,
                child: Semantics(
                  link: true,
                  child: TextButton(
                    onPressed: openOsmCopyright,
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 11),
                    ),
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

class MapLegend extends StatelessWidget {
  const MapLegend({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 12),
    child: Wrap(
      spacing: 20,
      runSpacing: 8,
      children: [
        _LegendItem(Color(0xFF8D9C94), 'Recorrido'),
        _LegendItem(AdminColors.green, 'Pendiente'),
        Text(
          'Trazado y posición ilustrativos',
          style: TextStyle(color: AdminColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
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
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: AdminColors.muted),
      ),
    ],
  );
}
