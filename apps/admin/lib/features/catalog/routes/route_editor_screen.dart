import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'admin_route.dart';
import 'copyright_link_stub.dart'
    if (dart.library.js_interop) 'copyright_link_web.dart';
import 'demo_route_catalog.dart';
import 'place_search_field.dart';
import 'point_name_dialog.dart';

enum _EditorMode { path, collectionPoint }

class RouteEditorScreen extends StatefulWidget {
  const RouteEditorScreen({
    super.key,
    this.catalog,
    this.onSave,
    this.route,
    this.loadMapTiles = true,
  });

  final DemoRouteCatalog? catalog;
  final Future<void> Function(Map<String, dynamic>)? onSave;
  final AdminRoute? route;
  final bool loadMapTiles;

  @override
  State<RouteEditorScreen> createState() => _RouteEditorScreenState();
}

class _RouteEditorScreenState extends State<RouteEditorScreen> {
  final _nameForm = GlobalKey<FormState>();
  final _coordinateForm = GlobalKey<FormState>();
  final _mapController = MapController();
  final _scroll = ScrollController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  late final TextEditingController _name;
  late final List<LatLng> _path;
  late final List<CollectionPoint> _points;
  late final CameraFit? _initialCameraFit;
  late bool _active;
  var _mode = _EditorMode.path;
  String? _error;
  bool _tilesFailed = false;
  bool _tileErrorScheduled = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.route?.name);
    _path = [...?widget.route?.path];
    _points = [...?widget.route?.points];
    _active = widget.route?.active ?? true;
    // Ajustar solo al abrir una ruta guardada, nunca mientras se dibuja.
    _initialCameraFit = _path.length < 2
        ? null
        : CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(_path),
            padding: const EdgeInsets.all(40),
            maxZoom: 17,
          );
  }

  @override
  void dispose() {
    _name.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _scroll.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _addVertex(LatLng coordinate) {
    if (_path.length >= 2000) {
      _message('El trazado admite hasta 2000 vértices.');
      return false;
    }
    if (_path.isNotEmpty && const Distance()(_path.last, coordinate) < 1) {
      _message('El nuevo vértice debe ser distinto del anterior.');
      return false;
    }
    setState(() {
      _path.add(coordinate);
      _error = null;
    });
    return true;
  }

  void _undo() {
    setState(() {
      final removed = _path.length - 1;
      _path.removeLast();
      _points.removeWhere((point) => point.vertexIndex == removed);
      if (_path.length < 2) _mode = _EditorMode.path;
      _error = null;
    });
  }

  void _onMapTap(LatLng coordinate) {
    if (_mode == _EditorMode.path) {
      _addVertex(coordinate);
      return;
    }
    int? nearest;
    var distance = 100.0;
    for (var i = 0; i < _path.length; i++) {
      final candidate = const Distance()(_path[i], coordinate);
      if (candidate <= distance) {
        nearest = i;
        distance = candidate;
      }
    }
    if (nearest == null) {
      _message('Selecciona un vértice del trazado, a menos de 100 metros.');
      return;
    }
    _editPoint(nearest);
  }

  Future<void> _editPoint(int vertexIndex) async {
    final index = _points.indexWhere(
      (point) => point.vertexIndex == vertexIndex,
    );
    final existing = index < 0 ? null : _points[index];
    final name = await showDialog<String>(
      context: context,
      builder: (_) => PointNameDialog(initialName: existing?.name),
    );
    if (name == null || !mounted) return;
    setState(() {
      final point = CollectionPoint(
        id: existing?.id,
        name: name,
        vertexIndex: vertexIndex,
      );
      if (index < 0) {
        _points.add(point);
      } else {
        _points[index] = point;
      }
      _points.sort((a, b) => a.vertexIndex.compareTo(b.vertexIndex));
      _error = null;
    });
  }

  double? _parse(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  String? _coordinateError(String? text, double limit) {
    final value = _parse(text);
    if (value == null || !value.isFinite || value < -limit || value > limit) {
      return 'Usa un número entre -$limit y $limit.';
    }
    return null;
  }

  void _addCoordinates() {
    if (!_coordinateForm.currentState!.validate()) return;
    final point = LatLng(_parse(_latitude.text)!, _parse(_longitude.text)!);
    if (_addVertex(point)) {
      _mapController.move(point, _mapController.camera.zoom);
      _latitude.clear();
      _longitude.clear();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final validName = _nameForm.currentState!.validate();
    final error = DemoRouteCatalog.validatePath(_path, _points);
    if (!validName || error != null) {
      setState(() => _error = error);
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
      return;
    }
    if (widget.route?.active == true && !_active) {
      _saving = true;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Desactivar ruta?'),
          content: Text(
            widget.onSave == null
                ? 'Se desactivará solo en esta demostración. No modifica recorridos ya programados ni se envía al servidor.'
                : 'Se guardará como inactiva. No modifica recorridos ya programados.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Volver al editor'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Desactivar'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (confirmed != true) return;
    }
    if (widget.onSave == null) {
      widget.catalog!.save(
        id: widget.route?.id,
        name: _name.text,
        path: _path,
        points: _points,
        active: _active,
      );
    } else {
      setState(() => _saving = true);
      try {
        final ordered = [..._points]
          ..sort((a, b) => a.vertexIndex.compareTo(b.vertexIndex));
        await widget.onSave!({
          'name': _name.text.trim(),
          'active': _active,
          'path': [
            for (final p in _path) [p.longitude, p.latitude],
          ],
          'points': [
            for (var i = 0; i < ordered.length; i++)
              {
                if (ordered[i].id != null) 'id': ordered[i].id,
                'name': ordered[i].name,
                'latitude': _path[ordered[i].vertexIndex].latitude,
                'longitude': _path[ordered[i].vertexIndex].longitude,
                'sequence': i + 1,
              },
          ],
        });
      } catch (e) {
        if (mounted) setState(() => _error = e.toString());
        return;
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }
    if (mounted) Navigator.pop(context, true);
  }

  Widget _searchAndMap() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PlaceSearchField(
        onSelected: (result) {
          _mapController.move(result.position, 15);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Mapa centrado en ${result.displayName.split(',').first}',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
        },
      ),
      const SizedBox(height: 8),
      _map(),
    ],
  );

  Widget _map() => SizedBox(
    height: 430,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FlutterMap(
        key: const Key('route-map'),
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _path.isEmpty
              ? const LatLng(19.4326, -99.1332)
              : _path.first,
          initialZoom: 15,
          maxZoom: 19,
          initialCameraFit: _initialCameraFit,
          interactionOptions: const InteractionOptions(
            flags:
                InteractiveFlag.all &
                ~InteractiveFlag.rotate &
                ~InteractiveFlag.doubleTapZoom,
          ),
          onTap: (_, coordinate) => _onMapTap(coordinate),
        ),
        children: [
          if (widget.loadMapTiles)
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.tuescuela.truck_on_route_admin',
              maxNativeZoom: 19,
              errorTileCallback: (_, _, _) {
                if (_tileErrorScheduled) return;
                _tileErrorScheduled = true;
                Future<void>.microtask(() {
                  if (mounted) setState(() => _tilesFailed = true);
                });
              },
            ),
          PolylineLayer(
            polylines: [
              if (_path.length >= 2)
                Polyline(
                  points: [..._path],
                  color: Colors.green.shade700,
                  strokeWidth: 5,
                ),
            ],
          ),
          MarkerLayer(
            markers: [
              for (var i = 0; i < _path.length; i++)
                Marker(
                  point: _path[i],
                  width: 28,
                  height: 28,
                  child: IgnorePointer(
                    child: CircleAvatar(
                      backgroundColor: Colors.green.shade800,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              for (var i = 0; i < _points.length; i++)
                Marker(
                  point: _path[_points[i].vertexIndex],
                  width: 38,
                  height: 38,
                  child: IgnorePointer(
                    child: CircleAvatar(
                      backgroundColor: Colors.orange.shade800,
                      child: Text(
                        'P${i + 1}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: Material(
              color: Colors.white,
              child: Semantics(
                link: true,
                child: TextButton(
                  onPressed: openOsmCopyright,
                  child: const Text('© OpenStreetMap contributors'),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.route == null ? 'Nueva ruta' : 'Editar ruta'),
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1160),
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.onSave == null
                    ? 'Demostración: datos ficticios, solo en memoria.'
                    : 'Dibuja cada giro y añade los puntos. Los cambios se guardan al confirmar.',
              ),
              const SizedBox(height: 16),
              Form(
                key: _nameForm,
                child: TextFormField(
                  key: const Key('route-name'),
                  controller: _name,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la ruta',
                    border: OutlineInputBorder(),
                  ),
                  validator: DemoRouteCatalog.validateName,
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Disponible para programar'),
                value: _active,
                onChanged: widget.onSave != null && widget.route == null
                    ? null
                    : (value) => setState(() => _active = value),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Dibujar trazado'),
                    selected: _mode == _EditorMode.path,
                    onSelected: (_) => setState(() => _mode = _EditorMode.path),
                  ),
                  ChoiceChip(
                    label: const Text('Puntos de recolección'),
                    selected: _mode == _EditorMode.collectionPoint,
                    onSelected: _path.length < 2
                        ? null
                        : (_) => setState(
                            () => _mode = _EditorMode.collectionPoint,
                          ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _path.isEmpty ? null : _undo,
                    icon: const Icon(Icons.undo),
                    label: const Text('Deshacer vértice'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _mode == _EditorMode.path
                    ? 'Haz clic en cada giro. El trazado une los clics en orden; no se ajusta a calles automáticamente.'
                    : 'Haz clic cerca de un vértice para nombrar su punto. Los puntos se ordenan por recorrido.',
              ),
              const Text(
                'Deshacer un vértice elimina también su punto de recolección asociado.',
              ),
              const SizedBox(height: 8),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              if (_tilesFailed)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'No se pudo cargar el fondo del mapa. El borrador se conserva; puedes usar coordenadas.',
                  ),
                ),
              _searchAndMap(),
              const SizedBox(height: 4),
              const Text(
                'Busca un lugar para centrar el mapa. Luego haz clic para ir dibujando los vértices de la ruta.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 16),
              Form(
                key: _coordinateForm,
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('vertex-latitude'),
                            controller: _latitude,
                            decoration: const InputDecoration(
                              labelText: 'Latitud',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                              decimal: true,
                            ),
                            validator: (value) => _coordinateError(value, 90),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            key: const Key('vertex-longitude'),
                            controller: _longitude,
                            decoration: const InputDecoration(
                              labelText: 'Longitud',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                              decimal: true,
                            ),
                            validator: (value) => _coordinateError(value, 180),
                            onFieldSubmitted: (_) => _addCoordinates(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _addCoordinates,
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Agregar vértice'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${_path.length} vértices · ${_points.length} puntos de recolección',
              ),
              ExpansionTile(
                title: const Text('Ver vértices y añadir puntos'),
                children: [
                  for (var i = 0; i < _path.length; i++)
                    ListTile(
                      title: Text('Vértice ${i + 1}'),
                      subtitle: Text(
                        '${_path[i].latitude.toStringAsFixed(6)}, ${_path[i].longitude.toStringAsFixed(6)}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Punto en vértice ${i + 1}',
                        onPressed: _path.length < 2
                            ? null
                            : () => _editPoint(i),
                        icon: const Icon(Icons.add_location_alt_outlined),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Puntos en orden de recorrido',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_points.isEmpty)
                const Text('Todavía no has añadido puntos de recolección.'),
              for (var i = 0; i < _points.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${i + 1}. ${_points[i].name}'),
                  subtitle: Text('Vértice ${_points[i].vertexIndex + 1}'),
                  onTap: () => _editPoint(_points[i].vertexIndex),
                  trailing: IconButton(
                    tooltip: 'Quitar punto ${_points[i].name}',
                    onPressed: () => setState(() => _points.removeAt(i)),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: 12,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar ruta'),
            ),
          ],
        ),
      ),
    ),
  );
}
