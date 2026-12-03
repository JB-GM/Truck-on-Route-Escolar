import 'dart:convert';

import 'package:http/http.dart' as http;

import '../contact/municipality_contact.dart';
import '../notices/notice.dart';
import 'citizen_map_controller.dart';
import 'public_route_models.dart';

/// URL base de la API. En el emulador de Android, 10.0.2.2 es el equipo
/// anfitrión. Se cambia con `--dart-define=API_BASE_URL=http://...`.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8090',
);

/// La API respondió con un estado inesperado (400, 5xx, ...).
class PublicRoutesApiException implements Exception {
  const PublicRoutesApiException(this.statusCode, [this.code]);

  final int statusCode;

  /// `error.code` del cuerpo, si venía (p. ej. `dependency_unavailable`).
  final String? code;

  @override
  String toString() => 'PublicRoutesApiException($statusCode, $code)';
}

/// Cliente HTTP de la consulta pública (sin sesión ni token):
/// rutas (`/public/routes`, `/public/routes/{id}`), avisos y contacto.
///
/// Sus métodos encajan con [RouteListLoader] y [RouteDetailLoader].
class PublicRoutesApi {
  PublicRoutesApi({
    http.Client? client,
    String baseUrl = apiBaseUrl,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client(),
       _baseUri = Uri.parse(baseUrl);

  final http.Client _client;
  final Uri _baseUri;
  final Duration timeout;

  Future<List<PublicRouteSummary>> loadRoutes({
    String? search,
    double? latitude,
    double? longitude,
  }) async {
    final query = <String, String>{
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (latitude != null && longitude != null) ...{
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      },
    };
    final body = await _get(['api', 'v1', 'public', 'routes'], query);
    return parsePublicRouteList(body);
  }

  Future<PublicRouteDetail> loadDetail(String routeId) async {
    final body = await _get(['api', 'v1', 'public', 'routes', routeId]);
    return PublicRouteDetail.fromJson(body);
  }

  /// `GET /api/v1/public/notices[?route_id=]` de la tarea 5: del más
  /// reciente al más antiguo.
  Future<List<Notice>> loadNotices({String? routeId}) async {
    final body = await _get(
      ['api', 'v1', 'public', 'notices'],
      {'route_id': ?routeId},
    );
    return Notice.listFromJson(_object(body));
  }

  /// `GET /api/v1/public/contact` de la tarea 5. Sin configurar llega con
  /// todos los campos null.
  Future<MunicipalityContact> loadContact() async {
    final body = await _get(['api', 'v1', 'public', 'contact']);
    return MunicipalityContact.fromJson(_object(body));
  }

  Map<String, Object?> _object(Object? body) {
    if (body is Map<String, Object?>) return body;
    throw const FormatException('Se esperaba un objeto JSON');
  }

  void close() => _client.close();

  Future<Object?> _get(
    List<String> segments, [
    Map<String, String> query = const {},
  ]) async {
    final uri = _baseUri.replace(
      pathSegments: [
        ..._baseUri.pathSegments.where((s) => s.isNotEmpty),
        ...segments,
      ],
      queryParameters: query.isEmpty ? null : query,
    );
    final response = await _client
        .get(uri, headers: const {'accept': 'application/json'})
        .timeout(timeout);
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200) return jsonDecode(text);
    if (response.statusCode == 404) throw const PublicRouteNotFound();
    throw PublicRoutesApiException(response.statusCode, _errorCode(text));
  }

  String? _errorCode(String text) {
    try {
      final json = jsonDecode(text);
      if (json case {'error': {'code': final String code}}) return code;
    } on FormatException {
      // Cuerpo no JSON: basta con el estado HTTP.
    }
    return null;
  }
}
