import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class ServiceMap extends StatelessWidget {
  const ServiceMap({
    super.key,
    required this.service,
    this.height = 320,
    this.loadTiles = true,
  });
  final Map<String, dynamic> service;
  final double height;
  final bool loadTiles;
  @override
  Widget build(BuildContext context) {
    final path = [
      for (final p in service['path'] as List)
        LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
    ];
    final progress =
        ((service['position']?['progress'] as num?)?.toDouble() ?? 0).clamp(
          0.0,
          1.0,
        );
    final lengths = [
      for (var i = 1; i < path.length; i++)
        const Distance()(path[i - 1], path[i]),
    ];
    final target = lengths.fold<double>(0, (a, b) => a + b) * progress;
    var covered = 0.0;
    final grey = <LatLng>[path.first], green = <LatLng>[];
    for (var i = 0; i < lengths.length; i++) {
      if (covered + lengths[i] <= target) {
        grey.add(path[i + 1]);
      } else if (green.isEmpty) {
        final t = lengths[i] == 0
            ? 0.0
            : ((target - covered) / lengths[i]).clamp(0.0, 1.0);
        final cut = LatLng(
          path[i].latitude + (path[i + 1].latitude - path[i].latitude) * t,
          path[i].longitude + (path[i + 1].longitude - path[i].longitude) * t,
        );
        grey.add(cut);
        green.addAll([cut, path[i + 1]]);
      } else {
        green.add(path[i + 1]);
      }
      covered += lengths[i];
    }
    final pos = service['position'];
    return SizedBox(
      height: height,
      child: FlutterMap(
        key: ValueKey('${service['id']}:${service['revision']}'),
        options: MapOptions(
          initialCameraFit: CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(path),
            padding: const EdgeInsets.all(30),
            maxZoom: 17,
          ),
        ),
        children: [
          if (loadTiles)
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tuescuela.truck_on_route_mobile',
            ),
          PolylineLayer(
            polylines: [
              if (grey.length > 1)
                Polyline(points: grey, color: Colors.grey, strokeWidth: 5),
              if (green.length > 1)
                Polyline(points: green, color: Colors.green, strokeWidth: 5),
            ],
          ),
          MarkerLayer(
            markers: [
              for (final point in service['points'] as List)
                Marker(
                  point: LatLng(
                    (point['latitude'] as num).toDouble(),
                    (point['longitude'] as num).toDouble(),
                  ),
                  width: 28,
                  height: 28,
                  child: CircleAvatar(
                    child: Text(
                      '${point['sequence']}',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              if (pos != null)
                Marker(
                  point: LatLng(
                    (pos['latitude'] as num).toDouble(),
                    (pos['longitude'] as num).toDouble(),
                  ),
                  width: 42,
                  height: 42,
                  child: const Icon(
                    Icons.local_shipping,
                    color: Colors.blue,
                    size: 36,
                  ),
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
    );
  }
}
