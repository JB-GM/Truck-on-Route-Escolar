import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as image;
import 'package:mime/mime.dart';
import 'package:shelf/shelf.dart';

import '../../core/auth.dart';
import '../../core/json_response.dart';
import '../catalog/catalog_validation.dart';
import 'private_communication_service.dart';

const maxImageBytes = 5 * 1024 * 1024;

class PrivateCommunicationController {
  PrivateCommunicationController({
    required this.verifier,
    required this.service,
  });
  final TokenVerifier verifier;
  final PrivateCommunicationService service;
  Future<Response?> handle(Request request) async {
    final path = request.url.path;
    final messages = RegExp(r'^api/v1/services/([^/]+)/messages$')
        .firstMatch(path);
    final picture = RegExp(r'^api/v1/images/([^/]+)$').firstMatch(path);
    final contact = path == 'api/v1/contact' && request.method == 'PATCH';
    final notice = path == 'api/v1/notices' && request.method == 'POST';
    if (!contact && !notice && messages == null && picture == null) return null;
    return withUser(
      request,
      verifier,
      (user) async {
        try {
          if (contact || notice) {
            final body = await _json(request);
            return jsonResponse(
              notice ? 201 : 200,
              notice
                  ? await service.notice(user, body)
                  : await service.contact(user, body),
            );
          }
          if (picture != null && request.method == 'GET') {
            final file = await service.image(user, picture.group(1)!);
            return Response.ok(
              file.openRead(),
              headers: {
                'content-type': file.path.endsWith('.png')
                    ? 'image/png'
                    : 'image/jpeg',
                'cache-control': 'no-store',
                'x-content-type-options': 'nosniff',
              },
            );
          }
          if (messages != null) {
            final id = uuid(messages.group(1));
            if (request.method == 'GET') {
              return jsonResponse(200, await service.list(user, id));
            }
            if (request.method == 'POST') {
              // Comprobar acceso antes de recibir/decodificar la imagen.
              await service.database.read(
                (db) => service.authorize(db, user, id),
              );
              final payload = await _multipart(request);
              return jsonResponse(
                201,
                await service.send(
                  user,
                  id,
                  text: payload.text,
                  bytes: payload.bytes,
                  extension: payload.extension,
                ),
              );
            }
          }
          return errorResponse(404, 'not_found', 'Recurso no disponible.');
        } on CatalogError catch (e) {
          return errorResponse(e.status, e.code, e.message);
        } on FormatException {
          return errorResponse(400, 'validation_error', 'Solicitud inválida.');
        } catch (_) {
          return errorResponse(
            503,
            'dependency_unavailable',
            'Servicio de datos no disponible.',
          );
        }
      },
      anyOf: contact || notice
          ? const {roleAdmin}
          : const {roleAdmin, roleDriver},
    );
  }

  Future<Uint8List> _read(Request r, int limit) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in r.read()) {
      bytes.add(chunk);
      if (bytes.length > limit) {
        throw const CatalogError(
          413,
          'image_too_large',
          'Carga demasiado grande.',
        );
      }
    }
    return bytes.takeBytes();
  }

  Future<Map<String, dynamic>> _json(Request r) async {
    if (r.mimeType != 'application/json') invalid('Usa application/json.');
    final value = jsonDecode(utf8.decode(await _read(r, 65536)));
    if (value is! Map<String, dynamic>) invalid('Se requiere objeto JSON.');
    return value;
  }

  Future<({String? text, Uint8List? bytes, String? extension})> _multipart(
    Request r,
  ) async {
    final type = HeaderValue.parse(r.headers['content-type'] ?? '');
    final boundary = type.parameters['boundary'];
    if (type.value != 'multipart/form-data' ||
        boundary == null ||
        boundary.isEmpty) {
      invalid('Usa multipart/form-data.');
    }
    final raw = await _read(r, maxImageBytes + 65536);
    String? text;
    Uint8List? bytes;
    String? extension;
    final seen = <String>{};
    await for (final part in MimeMultipartTransformer(
      boundary,
    ).bind(Stream.value(raw))) {
      final disposition = HeaderValue.parse(
        part.headers['content-disposition'] ?? '',
      );
      final name = disposition.parameters['name'];
      if (!{'text', 'image'}.contains(name) || !seen.add(name!)) {
        invalid('Campo multipart desconocido o repetido.');
      }
      final data = Uint8List.fromList(
        await part.fold<List<int>>([], (all, chunk) => all..addAll(chunk)),
      );
      if (name == 'text') {
        text = utf8.decode(data).trim();
        if (text.isEmpty) text = null;
        if (text != null && text.runes.length > 2000) {
          invalid('Texto de máximo 2000 caracteres.');
        }
      } else {
        if (data.isEmpty) {
          throw const CatalogError(415, 'unsupported_image', 'Imagen vacía.');
        }
        if (data.length > maxImageBytes) {
          throw const CatalogError(
            413,
            'image_too_large',
            'Imagen de máximo 5 MB.',
          );
        }
        final png =
            data.length >= 8 &&
            data[0] == 137 &&
            data[1] == 80 &&
            data[2] == 78 &&
            data[3] == 71;
        final jpg =
            data.length >= 3 &&
            data[0] == 255 &&
            data[1] == 216 &&
            data[2] == 255;
        if (!png && !jpg) {
          throw const CatalogError(
            415,
            'unsupported_image',
            'Solo JPEG y PNG.',
          );
        }
        try {
          final decoder = png ? image.PngDecoder() : image.JpegDecoder();
          final info = decoder.startDecode(data);
          if (info == null ||
              info.width * info.height > 36000000 ||
              decoder.decode(data, frame: 0) == null) {
            throw const FormatException();
          }
        } catch (_) {
          throw const CatalogError(
            415,
            'unsupported_image',
            'Imagen no válida o dimensiones excesivas.',
          );
        }
        bytes = data;
        extension = png ? 'png' : 'jpg';
      }
    }
    if (text == null && bytes == null) invalid('Envía texto, imagen o ambos.');
    return (text: text, bytes: bytes, extension: extension);
  }
}
