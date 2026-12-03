/// Contacto del municipio (`GET /public/contact`). Todos los campos son null
/// mientras el administrador no lo configure.
class MunicipalityContact {
  const MunicipalityContact({this.name, this.email, this.phone, this.whatsapp});

  static const empty = MunicipalityContact();

  final String? name;
  final String? email;
  final String? phone;
  final String? whatsapp;

  Map<String, Object?> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'whatsapp': whatsapp,
  };
}

/// Aviso público del servicio (`GET /public/notices`).
class Notice {
  const Notice({
    required this.id,
    required this.routeId,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String routeId;
  final String message;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'route_id': routeId,
    'message': message,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}
