import 'communication_models.dart';

/// Acceso a datos del módulo de comunicación.
///
/// La implementación con PostgreSQL (tablas de 050_messages_notices_contact)
/// se agrega cuando exista el aplicador de migraciones de la tarea 2 (#3).
/// Las pruebas usan una implementación en memoria.
abstract interface class CommunicationRepository {
  /// Contacto guardado, o null si el municipio todavía no lo registra.
  Future<MunicipalityContact?> findContact();

  /// Hasta [limit] avisos recientes; [routeId] filtra por ruta.
  Future<List<Notice>> listNotices({String? routeId, required int limit});
}
