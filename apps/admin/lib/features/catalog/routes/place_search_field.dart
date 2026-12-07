import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class PlaceResult {
  const PlaceResult({required this.displayName, required this.position});

  final String displayName;
  final LatLng position;
}

/// Barra de búsqueda de lugares usando Nominatim (OpenStreetMap).
/// Al seleccionar un resultado llama [onSelected] con la posición elegida
/// para que el editor mueva la cámara del mapa. No agrega vértices.
class PlaceSearchField extends StatefulWidget {
  const PlaceSearchField({super.key, required this.onSelected});

  final void Function(PlaceResult result) onSelected;

  @override
  State<PlaceSearchField> createState() => _PlaceSearchFieldState();
}

class _PlaceSearchFieldState extends State<PlaceSearchField> {
  final _controller = SearchController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<PlaceResult>> _query(String text) async {
    final q = text.trim();
    if (q.length < 3) return [];
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': q,
        'format': 'json',
        'limit': '6',
        'addressdetails': '0',
        'accept-language': 'es',
      });
      final response = await http
          .get(uri, headers: {'User-Agent': 'TruckOnRoute-Admin/1.0 (admin)'})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return [];
      return [
        for (final item in jsonDecode(response.body) as List)
          PlaceResult(
            displayName: item['display_name'] as String,
            position: LatLng(
              double.parse(item['lat'] as String),
              double.parse(item['lon'] as String),
            ),
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) => SearchAnchor(
    searchController: _controller,
    builder: (context, controller) => SearchBar(
      controller: controller,
      hintText: 'Buscar lugar en el mapa…',
      leading: const Icon(Icons.travel_explore),
      elevation: const WidgetStatePropertyAll(1),
      onTap: () => controller.openView(),
      onChanged: (_) => controller.openView(),
    ),
    suggestionsBuilder: (context, controller) async {
      final q = controller.text.trim();
      if (q.length < 3) {
        return const [
          ListTile(
            dense: true,
            leading: Icon(Icons.info_outline),
            title: Text('Escribe al menos 3 letras para buscar.'),
          ),
        ];
      }
      final results = await _query(q);
      if (results.isEmpty) {
        return const [
          ListTile(
            dense: true,
            leading: Icon(Icons.search_off),
            title: Text('No se encontraron lugares con ese nombre.'),
          ),
        ];
      }
      return [
        for (final r in results)
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(
              r.displayName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () {
              controller.closeView(r.displayName);
              widget.onSelected(r);
            },
          ),
      ];
    },
  );
}
