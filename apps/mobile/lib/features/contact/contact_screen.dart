import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'demo_data_banner.dart';
import 'municipality_contact.dart';

/// Contacto municipal para el ciudadano, sin cuenta ni formulario de reportes.
///
/// Abre el medio externo; copiar sigue disponible para equipos sin esa app.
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
                uri: contact.phoneUri!,
              ),
            if (contact.emailUri != null)
              _ContactTile(
                icon: Icons.email_outlined,
                label: 'Correo',
                value: contact.email!,
                uri: contact.emailUri!,
              ),
            if (contact.whatsappUri != null)
              _ContactTile(
                icon: Icons.chat_outlined,
                label: 'WhatsApp',
                value: contact.whatsapp!,
                uri: contact.whatsappUri!,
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
    required this.uri,
  });

  final IconData icon;
  final String label;
  final String value;
  final Uri uri;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      trailing: IconButton(
        tooltip: 'Copiar $label',
        icon: const Icon(Icons.copy_outlined),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$label copiado')));
        },
      ),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            throw StateError('Sin aplicación');
          }
        } catch (_) {
          messenger.showSnackBar(
            const SnackBar(
              content: Text(
                'No se pudo abrir. Usa el botón copiar para compartir el contacto.',
              ),
            ),
          );
        }
      },
    );
  }
}
