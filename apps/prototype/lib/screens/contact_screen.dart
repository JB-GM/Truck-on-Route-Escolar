import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Contacto del municipio')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Municipio Demo',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const Text(
          'Para reportes o dudas sobre la recolección, comunícate por estos medios.',
        ),
        const SizedBox(height: 8),
        _ContactTile(
          icon: Icons.phone_outlined,
          label: 'Teléfono',
          value: '555-1234',
          onCopy: () => _copy(context, 'Teléfono', '555-1234'),
        ),
        _ContactTile(
          icon: Icons.email_outlined,
          label: 'Correo',
          value: 'demo@municipio.mx',
          onCopy: () => _copy(context, 'Correo', 'demo@municipio.mx'),
        ),
        _ContactTile(
          icon: Icons.chat_outlined,
          label: 'WhatsApp',
          value: '555-5678',
          onCopy: () => _copy(context, 'WhatsApp', '555-5678'),
        ),
      ],
    ),
  );

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label copiado')));
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    subtitle: Text(value),
    trailing: IconButton(
      tooltip: 'Copiar $label',
      icon: const Icon(Icons.copy_outlined),
      onPressed: onCopy,
    ),
  );
}
