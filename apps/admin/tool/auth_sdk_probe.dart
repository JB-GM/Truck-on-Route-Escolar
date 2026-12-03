// Entrada técnica para comprobar compilación web del SDK y su transporte JS.
// No forma parte del panel ni autoriza operaciones de la API.
import 'package:flutter/material.dart';
import 'package:truck_on_route_admin/features/auth/web_pkce_client.dart';

void main() => runApp(const MaterialApp(home: _AuthSdkProbe()));

class _AuthSdkProbe extends StatefulWidget {
  const _AuthSdkProbe();
  @override
  State<_AuthSdkProbe> createState() => _AuthSdkProbeState();
}

class _AuthSdkProbeState extends State<_AuthSdkProbe> {
  WebPkceClient? _client;
  @override
  void initState() {
    super.initState();
    try {
      _client = WebPkceClient.fromEnvironment();
    } catch (_) {
      /* Configuración aún no indicada. */
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    String message;
    try {
      await action();
      message = _client!.hasSession
          ? 'Sesión SDK disponible solo en memoria.'
          : 'No hay sesión local.';
    } catch (_) {
      message = 'Prueba no completada. Revisa configuración y proveedor; no se muestran tokens.';
    }
    if (mounted) {
      setState(
        () =>
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message))),
      );
    }
  }

  @override
  void dispose() {
    _client?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Prueba técnica del SDK OIDC')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'No es el panel administrador. Compilar esta entrada no prueba un login real.',
          ),
          const SizedBox(height: 16),
          if (_client == null)
            const Text(
              'Indica KEYCLOAK_ISSUER y configuración de desarrollo al ejecutar.',
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: _client == null ? null : () => _run(_client!.signIn),
                child: const Text('Iniciar acceso PKCE'),
              ),
              OutlinedButton(
                onPressed: _client == null
                    ? null
                    : () => _run(_client!.completeRedirect),
                child: const Text('Procesar retorno'),
              ),
              OutlinedButton(
                onPressed: _client == null
                    ? null
                    : () => _run(_client!.signOut),
                child: const Text('Cerrar sesión SDK'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
