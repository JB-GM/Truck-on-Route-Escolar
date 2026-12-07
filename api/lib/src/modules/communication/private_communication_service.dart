import 'dart:io';
import 'dart:typed_data';

import 'package:postgres/postgres.dart';

import '../../core/auth.dart';
import '../../core/database.dart';
import '../catalog/catalog_validation.dart';
import 'private_communication_repository.dart';

class PrivateCommunicationService {
  PrivateCommunicationService(
    this.database,
    this.images, {
    PrivateCommunicationRepository? repository,
  }) : repository = repository ?? PrivateCommunicationRepository();
  final Database database;
  final Directory images;
  final PrivateCommunicationRepository repository;
  Future<Map<String, dynamic>> authorize(
    Session db,
    AuthUser user,
    String id,
  ) async {
    final record = await repository.access(db, uuid(id));
    if (record == null) missing();
    if (!user.hasRole(roleAdmin) &&
        !await repository.owns(db, id, user.subject)) {
      throw const CatalogError(
        403,
        'forbidden',
        'No tienes acceso a esta conversación.',
      );
    }
    return record;
  }

  Future<Object> list(AuthUser user, String id) => database.read((db) async {
    await authorize(db, user, id);
    return {'items': await repository.messages(db, id)};
  });
  Future<Object> send(
    AuthUser user,
    String service, {
    String? text,
    Uint8List? bytes,
    String? extension,
  }) async {
    File? saved;
    try {
      return await database.write((db) async {
        final record = await authorize(db, user, service);
        if ({'completed', 'cancelled'}.contains(record['status'])) {
          conflict('El recorrido terminó; el chat es de solo lectura.');
        }
        final id = await repository.nextId(db);
        final path = bytes == null ? null : '$id.$extension';
        if (bytes != null) {
          await images.create(recursive: true);
          saved = File('${images.path}/$path');
          await saved!.writeAsBytes(bytes, flush: true);
        }
        return repository.insert(
          db,
          id: id,
          service: service,
          sender: user.subject,
          text: text,
          path: path,
        );
      });
    } catch (_) {
      if (saved != null && await saved!.exists()) await saved!.delete();
      rethrow;
    }
  }

  Future<File> image(AuthUser user, String id) => database.read((db) async {
    final record = await repository.image(db, uuid(id));
    if (record == null) missing();
    await authorize(db, user, record['service_id'] as String);
    final path = record['image_path'] as String;
    if (!RegExp(r'^[0-9a-f-]{36}\.(jpg|png)$').hasMatch(path)) missing();
    final file = File('${images.path}/$path');
    if (!await file.exists()) missing();
    return file;
  });
  Future<Object> contact(AuthUser user, Map<String, dynamic> data) {
    fields(data, {'name', 'email', 'phone', 'whatsapp'});
    for (final key in data.keys) {
      if (data[key] != null) {
        data[key] = text(
          data[key],
          key,
          key == 'email'
              ? 254
              : key == 'name'
              ? 100
              : 30,
        );
      }
    }
    if (data['email'] != null &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(data['email'])) {
      invalid('Correo inválido.');
    }
    for (final key in ['phone', 'whatsapp']) {
      final value = data[key];
      if (value == null) continue;
      final compact = (value as String).replaceAll(RegExp(r'[\s().-]'), '');
      final pattern = key == 'phone'
          ? RegExp(r'^\+?\d{7,15}$')
          : RegExp(r'^\+?\d{10,15}$');
      if (!pattern.hasMatch(compact)) {
        // Nombre visible del campo, no el nombre interno del JSON.
        final label = key == 'phone' ? 'teléfono' : 'WhatsApp';
        invalid('Número de $label inválido.');
      }
    }
    return database.write((db) => repository.updateContact(db, data));
  }

  Future<Object> notice(AuthUser user, Map<String, dynamic> data) {
    fields(data, {'route_id', 'message'}, required: {'route_id', 'message'});
    final id = uuid(data['route_id']);
    final message = text(data['message'], 'Aviso', 500);
    return database.write((db) async {
      if (!await repository.routeExists(db, id)) missing();
      return repository.insertNotice(db, id, message);
    });
  }
}
