import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';

class ServiceMap extends StatelessWidget {
  const ServiceMap({super.key, required this.service, this.height = 320});
  final Map<String, dynamic> service;
  final double height;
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
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.tuescuela.truck_on_route_admin',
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

class DetourEditor extends StatefulWidget {
  const DetourEditor({
    super.key,
    required this.api,
    required this.service,
    this.loadMapTiles = true,
  });
  final bool loadMapTiles;
  final ApiClient api;
  final Map<String, dynamic> service;
  @override
  State<DetourEditor> createState() => _DetourEditorState();
}

class _DetourEditorState extends State<DetourEditor> {
  late final LatLng? _anchor;
  late final List<LatLng> _path;
  String? _error;
  bool _saving = false;
  final _lat = TextEditingController(), _lon = TextEditingController();

  @override
  void initState() {
    super.initState();
    final rawPath = [
      for (final p in widget.service['path'] as List)
        LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
    ];
    final pos = widget.service['position'];
    if (pos != null) {
      final anchor = LatLng(
        (pos['latitude'] as num).toDouble(),
        (pos['longitude'] as num).toDouble(),
      );
      _anchor = anchor;
      final progress = ((pos['progress'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      );
      _path = progress >= 1.0
          ? []
          : [anchor, ..._tailVertices(rawPath, progress)];
    } else {
      _anchor = null;
      _path = [...rawPath];
    }
  }

  // Vértices de la ruta que están estrictamente después del avance del camión.
  // Usa proyección equirrectilinear (igual que detour.dart del servidor) para
  // que las fracciones acumuladas sean exactas con los datos del contrato.
  List<LatLng> _tailVertices(List<LatLng> path, double progress) {
    if (path.length < 2) return [];
    final cosLat0 = math.cos(path.first.latitude * math.pi / 180);
    const r = 6371008.8;
    double seg(LatLng a, LatLng b) {
      final dx = (b.longitude - a.longitude) * math.pi / 180 * r * cosLat0;
      final dy = (b.latitude - a.latitude) * math.pi / 180 * r;
      return math.sqrt(dx * dx + dy * dy);
    }

    final lengths = <double>[
      for (var i = 1; i < path.length; i++) seg(path[i - 1], path[i]),
    ];
    final total = lengths.fold(0.0, (a, b) => a + b);
    if (total <= 0) return [];
    var covered = 0.0;
    final tail = <LatLng>[];
    for (var j = 0; j < lengths.length; j++) {
      covered += lengths[j];
      if (covered / total > progress) tail.add(path[j + 1]);
    }
    return tail;
  }

  @override
  void dispose() {
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.request('PATCH', '/services/${widget.service['id']}', {
        'remaining_path': [
          for (final p in _path) [p.longitude, p.latitude],
        ],
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _isDuplicate(LatLng p) =>
      _path.isNotEmpty &&
      _path.last.latitude == p.latitude &&
      _path.last.longitude == p.longitude;

  void _addCoord() {
    final a = double.tryParse(_lat.text);
    final b = double.tryParse(_lon.text);
    if (a == null ||
        b == null ||
        !a.isFinite ||
        !b.isFinite ||
        a.abs() > 90 ||
        b.abs() > 180) {
      setState(() => _error = 'Coordenadas inválidas.');
      return;
    }
    final p = LatLng(a, b);
    if (_isDuplicate(p)) {
      setState(() => _error = 'Coordenadas inválidas.');
      return;
    }
    setState(() {
      _error = null;
      _path.add(p);
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Modificar tramo pendiente'),
    scrollable: true,
    content: SizedBox(
      width: 800,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Borra el trazado anterior y dibuja el nuevo desde la última ubicación. Debe pasar por los puntos pendientes naranjas. El tramo recorrido se conserva en el servidor.',
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 12),
          SizedBox(
            height: 360,
            child: FlutterMap(
              options: MapOptions(
                initialCenter:
                    _anchor ??
                    (_path.isEmpty
                        ? const LatLng(19.4326, -99.1332)
                        : _path.first),
                initialZoom: 15,
                onTap: (_, p) {
                  if (!_saving && !_isDuplicate(p)) {
                    setState(() => _path.add(p));
                  }
                },
              ),
              children: [
                if (widget.loadMapTiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.tuescuela.truck_on_route_admin',
                  ),
                PolylineLayer(
                  polylines: [
                    if (_path.length > 1)
                      Polyline(
                        points: [..._path],
                        color: Colors.green,
                        strokeWidth: 5,
                      ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (final p in widget.service['points'] as List)
                      if (p['status'] == 'pending')
                        Marker(
                          point: LatLng(
                            (p['latitude'] as num).toDouble(),
                            (p['longitude'] as num).toDouble(),
                          ),
                          width: 30,
                          height: 30,
                          child: CircleAvatar(
                            backgroundColor: Colors.orange,
                            child: Text('${p['sequence']}'),
                          ),
                        ),
                    if (_anchor != null)
                      Marker(
                        point: _anchor,
                        width: 42,
                        height: 42,
                        child: const Tooltip(
                          message: 'Última ubicación del camión',
                          child: Icon(
                            Icons.local_shipping,
                            color: Colors.blue,
                            size: 36,
                          ),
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
          ),
          Wrap(
            spacing: 12,
            children: [
              TextButton(
                onPressed:
                    _saving ||
                        _path.isEmpty ||
                        (_anchor != null && _path.length <= 1)
                    ? null
                    : () => setState(() {
                        _path.removeLast();
                        final anchor = _anchor;
                        if (anchor != null && _path.isEmpty) {
                          _path.add(anchor);
                        }
                      }),
                child: const Text('Deshacer'),
              ),
              TextButton(
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _path.clear();
                        final anchor = _anchor;
                        if (anchor != null) _path.add(anchor);
                      }),
                child: const Text('Borrar trazado'),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lat,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Latitud'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _lon,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Longitud'),
                ),
              ),
              IconButton(
                tooltip: 'Añadir coordenada',
                onPressed: _saving ? null : _addCoord,
                icon: const Icon(Icons.add_location_alt),
              ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving || _path.length < 2 ? null : _save,
        child: const Text('Guardar desvío'),
      ),
    ],
  );
}
