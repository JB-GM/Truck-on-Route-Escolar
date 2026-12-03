import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class ApiError implements Exception {
  const ApiError(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.token,
    this.onExpired,
    http.Client? client,
  }) : _client = client ?? http.Client();
  final String baseUrl;
  final Future<String?> Function()? token;
  final void Function()? onExpired;
  final http.Client _client;
  Uri uri(String path) =>
      Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}/api/v1$path');
  Future<Map<String, String>> _headers() async {
    String? access;
    try {
      access = await token?.call();
    } catch (_) {
      throw const ApiError(
        503,
        'No se pudo renovar el acceso. Revisa la conexión y reintenta.',
      );
    }
    if (token != null && access == null) {
      onExpired?.call();
      throw const ApiError(401, 'Tu sesión venció. Inicia sesión de nuevo.');
    }
    return {
      'accept': 'application/json',
      if (access != null) 'authorization': 'Bearer $access',
    };
  }

  Future<void> _check(http.Response response) async {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) onExpired?.call();
    String message =
        'No se pudo completar la solicitud (${response.statusCode}).';
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['error'] is Map) {
        message = body['error']['message'] as String? ?? message;
      }
    } catch (_) {}
    throw ApiError(response.statusCode, message);
  }

  Future<dynamic> request(String method, String path, [Object? data]) async {
    final req = http.Request(method, uri(path))
      ..headers.addAll(await _headers());
    if (data != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(data);
    }
    final response = await http.Response.fromStream(
      await _client.send(req).timeout(const Duration(seconds: 20)),
    );
    await _check(response);
    return response.bodyBytes.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<List<Map<String, dynamic>>> list(String path) async {
    final body = await request('GET', path);
    return [
      for (final item in body['items'] as List)
        Map<String, dynamic>.from(item as Map),
    ];
  }

  Future<Uint8List> image(String id) async {
    final response = await _client
        .get(uri('/images/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    await _check(response);
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> message(
    String service, {
    String? text,
    Uint8List? image,
    String filename = 'image.jpg',
  }) async {
    final req = http.MultipartRequest(
      'POST',
      uri('/services/$service/messages'),
    )..headers.addAll(await _headers());
    if (text != null && text.trim().isNotEmpty) {
      req.fields['text'] = text.trim();
    }
    if (image != null) {
      req.files.add(
        http.MultipartFile.fromBytes('image', image, filename: filename),
      );
    }
    final response = await http.Response.fromStream(
      await _client.send(req).timeout(const Duration(seconds: 30)),
    );
    await _check(response);
    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map,
    );
  }

  void close() => _client.close();
}
