import 'communication_models.dart';
import 'communication_repository.dart';

/// El contrato devuelve los últimos 100 avisos.
const maxPublicNotices = 100;

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Dato de entrada inválido: se responde 400 `validation_error`.
class ValidationException implements Exception {
  const ValidationException(this.message);

  final String message;
}

/// Reglas de consulta pública de contacto y avisos (sin sesión).
class CommunicationService {
  const CommunicationService(this.repository);

  final CommunicationRepository repository;

  /// Sin configuración devuelve todos los campos null, nunca 404.
  Future<MunicipalityContact> publicContact() async =>
      await repository.findContact() ?? MunicipalityContact.empty;

  /// Del más reciente al más antiguo, máximo [maxPublicNotices].
  Future<List<Notice>> publicNotices({String? routeId}) async {
    if (routeId != null && !_uuid.hasMatch(routeId)) {
      throw const ValidationException('route_id debe ser un UUID.');
    }
    final notices = await repository.listNotices(
      routeId: routeId?.toLowerCase(),
      limit: maxPublicNotices,
    );
    final sorted = [...notices]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted.take(maxPublicNotices).toList();
  }
}
