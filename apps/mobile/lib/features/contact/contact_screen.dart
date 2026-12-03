import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'demo_data_banner.dart';
import 'municipality_contact.dart';

/// Contacto municipal para el ciudadano, sin cuenta ni formulario de reportes.
///
/// Por ahora cada medio se copia al portapapeles. Abrir el marcador, el correo
/// o WhatsApp requiere `url_launcher`, pendiente de acordar en el issue #6.
class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key, required this.contact, this.isDemo = false});

  final MunicipalityContact contact;
  final bool isDemo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contacto del municipio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isDemo) const DemoDataBanner(),
          if (!contact.isConfigured)
            const ListTile(
              leading: Icon(Icons.contact_support_outlined),
              title: Text('Contacto aún no configurado'),
              subtitle: Text(
                'El municipio todavía no registra sus medios de contacto.',
              ),
            )
          else ...[
            if (contact.name != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  contact.name!,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            const Text(
              'Para reportes o dudas sobre la recolección, comunícate por '
              'estos medios.',
            ),
            const SizedBox(height: 8),
            if (contact.phoneUri != null)
              _ContactTile(
                icon: Icons.phone_outlined,
                label: 'Teléfono',
                value: contact.phone!,
              ),
            if (contact.emailUri != null)
              _ContactTile(
                icon: Icons.email_outlined,
                label: 'Correo',
                value: contact.email!,
              ),
            if (contact.whatsappUri != null)
              _ContactTile(
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                value: contact.whatsapp!,
              ),
          ],
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      trailing: const Icon(Icons.copy_outlined),
      onTap: () {
        final messenger = ScaffoldMessenger.of(context);
        Clipboard.setData(ClipboardData(text: value));
        messenger.showSnackBar(SnackBar(content: Text('$label copiado')));
      },
    );
  }
}
