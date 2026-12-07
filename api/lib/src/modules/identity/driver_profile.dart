/// Perfil de negocio del chofer (tabla `drivers`, migraciones 010-011).
///
/// Corresponde al recurso `Driver` de specs/02-contrato.md; nunca incluye
/// contraseñas.
class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.keycloakId,
    required this.username,
    required this.name,
    required this.phone,
    required this.active,
  });

  final String id;
  final String keycloakId;
  final String username;
  final String name;
  final String phone;
  final bool active;

  Map<String, Object> toJson() => {
    'id': id,
    'keycloak_id': keycloakId,
    'username': username,
    'name': name,
    'phone': phone,
    'active': active,
  };
}
