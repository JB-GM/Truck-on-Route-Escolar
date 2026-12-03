/// Contacto del municipio según specs/02-contrato.md (`GET /public/contact`).
///
/// Todos los campos pueden ser null mientras el administrador no lo configure.
class MunicipalityContact {
  const MunicipalityContact({this.name, this.email, this.phone, this.whatsapp});

  factory MunicipalityContact.fromJson(Map<String, Object?> json) =>
      MunicipalityContact(
        name: _text(json['name']),
        email: _text(json['email']),
        phone: _text(json['phone']),
        whatsapp: _text(json['whatsapp']),
      );

  final String? name;
  final String? email;
  final String? phone;
  final String? whatsapp;

  /// `false` si no hay ningún medio de contacto válido para mostrar.
  bool get isConfigured =>
      phoneUri != null || emailUri != null || whatsappUri != null;

  Uri? get phoneUri => phoneUriFor(phone);
  Uri? get emailUri => emailUriFor(email);
  Uri? get whatsappUri => whatsappUriFor(whatsapp);
}

String? _text(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _separators = RegExp(r'[\s().-]');
final _dialable = RegExp(r'^\+?\d{7,15}$');

String? _compactNumber(String? value) {
  if (value == null) return null;
  final compact = value.replaceAll(_separators, '');
  return _dialable.hasMatch(compact) ? compact : null;
}

/// Enlace `tel:` o null si el teléfono no es marcable.
Uri? phoneUriFor(String? phone) {
  final number = _compactNumber(phone);
  return number == null ? null : Uri(scheme: 'tel', path: number);
}

/// Enlace `mailto:` o null si el correo no es válido.
Uri? emailUriFor(String? email) {
  if (email == null || email.length > 254 || !_emailPattern.hasMatch(email)) {
    return null;
  }
  return Uri(scheme: 'mailto', path: email);
}

/// Enlace `https://wa.me/<número>` o null. El contrato pide número
/// internacional (con lada de país, de 10 a 15 dígitos), no una URL.
Uri? whatsappUriFor(String? whatsapp) {
  final number = _compactNumber(whatsapp)?.replaceFirst('+', '');
  if (number == null || number.length < 10) return null;
  return Uri(scheme: 'https', host: 'wa.me', path: '/$number');
}
