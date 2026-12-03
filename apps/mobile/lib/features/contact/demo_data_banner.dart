import 'package:flutter/material.dart';

/// Marca visible para pantallas que todavía usan datos de ejemplo.
class DemoDataBanner extends StatelessWidget {
  const DemoDataBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.tertiaryContainer,
      child: ListTile(
        leading: Icon(Icons.info_outline, color: colors.onTertiaryContainer),
        title: Text(
          'Datos de ejemplo: todavía no se conecta con la API.',
          style: TextStyle(color: colors.onTertiaryContainer),
        ),
      ),
    );
  }
}
