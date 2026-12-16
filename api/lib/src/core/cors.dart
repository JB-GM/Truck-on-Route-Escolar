import 'package:shelf/shelf.dart';

/// CORS solo para el origen de la web administradora (`WEB_ORIGIN`).
///
/// Responde los preflight `OPTIONS` sin pasar por autenticación; las
/// operaciones reales siguen verificando el JWT en sus módulos. Otros
/// orígenes no reciben cabeceras CORS y el navegador los bloquea.
Middleware cors(String? webOrigin) {
  final origins = (webOrigin ?? '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet();
  return (Handler inner) => (Request request) async {
    final reqOrigin = request.headers['origin'] ?? '';
    final allowed = origins.contains(reqOrigin);
    final headers = allowed
        ? _corsHeaders(reqOrigin)
        : const {'vary': 'Origin'};
    if (request.method == 'OPTIONS') return Response(204, headers: headers);
    final response = await inner(request);
    return allowed ? response.change(headers: headers) : response;
  };
}

Map<String, String> _corsHeaders(String origin) => {
  'access-control-allow-origin': origin,
  'access-control-allow-methods': 'GET, POST, PUT, PATCH, OPTIONS',
  'access-control-allow-headers': 'authorization, content-type',
  'access-control-max-age': '600',
  'vary': 'Origin',
};
