import 'municipality_contact.dart';

// Datos de ejemplo para desarrollar sin la API (issue #6).
// No son datos reales del municipio; se reemplazan por GET /public/contact.

/// Contacto ficticio con todos los medios configurados.
const demoContact = MunicipalityContact(
  name: 'Municipio de ejemplo',
  email: 'contacto@example.com',
  phone: '+52 55 0000 0000',
  whatsapp: '+52 55 0000 0000',
);

/// Contacto aún no configurado: así responde la API con campos null.
const demoContactNotConfigured = MunicipalityContact();
