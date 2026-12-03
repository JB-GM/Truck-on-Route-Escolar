/// Perfil de negocio del chofer (tabla `drivers`, migración 010).
class DriverProfile {
  const DriverProfile({
    required this.id,
    required this.keycloakId,
    required this.name,
    required this.phone,
    required this.active,
  });

  final String id;
  final String keycloakId;
  final String name;
  final String phone;
  final bool active;
}
