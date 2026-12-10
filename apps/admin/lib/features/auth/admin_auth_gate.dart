import 'package:flutter/material.dart';

import 'admin_session.dart';
import 'me_api.dart';

typedef SignedInBuilder = Widget Function(
  BuildContext context,
  AdminIdentity identity,
  VoidCallback onSignOut,
  Future<String?> Function() accessToken,
);

/// Protege el panel: solo muestra [builder] con un administrador confirmado
/// por `/api/v1/me`. Cuenta de otro rol: acceso denegado.
class AdminAuthGate extends StatefulWidget {
  const AdminAuthGate({
    super.key,
    required this.createSession,
    required this.builder,
  });

  final AdminSession Function() createSession;
  final SignedInBuilder builder;

  @override
  State<AdminAuthGate> createState() => _AdminAuthGateState();
}

class _AdminAuthGateState extends State<AdminAuthGate> {
  AdminSession? _session;
  bool _misconfigured = false;

  @override
  void initState() {
    super.initState();
    try {
      _session = widget.createSession()..start();
    } on Object {
      _misconfigured = true;
    }
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (_misconfigured || session == null) {
      return const AdminAccessScreen(
        message:
            'Falta configurar el acceso: indica KEYCLOAK_ISSUER (y, solo en '
            'desarrollo local, ALLOW_INSECURE_DEV_AUTH=true).',
      );
    }
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => switch (session.status) {
        AdminSessionStatus.starting ||
        AdminSessionStatus.working => const AdminAccessScreen(busy: true),
        AdminSessionStatus.authenticated => AdminSessionScope(
          session: session,
          child: Builder(
            builder: (context) => widget.builder(
              context,
              session.identity!,
              session.signOut,
              session.auth.accessToken,
            ),
          ),
        ),
        AdminSessionStatus.denied => AdminAccessScreen(
          denied: true,
          onSignOut: session.signOut,
        ),
        AdminSessionStatus.signedOut ||
        AdminSessionStatus.failed => AdminAccessScreen(
          message: session.message,
          onSignIn: session.signIn,
          onRetry: session.canRetry ? session.retry : null,
        ),
      },
    );
  }
}

/// Pantalla de acceso del administrador. No tiene campos de usuario ni
/// contraseña: el formulario es el de Keycloak (Authorization Code + PKCE).
class AdminAccessScreen extends StatelessWidget {
  const AdminAccessScreen({
    super.key,
    this.busy = false,
    this.denied = false,
    this.message,
    this.onSignIn,
    this.onRetry,
    this.onSignOut,
  });

  final bool busy;
  final bool denied;
  final String? message;
  final VoidCallback? onSignIn;
  final VoidCallback? onRetry;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  denied ? Icons.block : Icons.local_shipping_outlined,
                  size: 48,
                  color: denied ? scheme.error : scheme.primary,
                ),
                const SizedBox(height: 20),
                Text(
                  denied ? 'Acceso denegado' : 'Acceso de administración',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  denied
                      ? 'Tu cuenta no tiene permiso de administrador o está '
                            'desactivada. Si crees que es un error, contacta '
                            'al coordinador del servicio.'
                      : 'Inicia sesión con tu cuenta de administrador del '
                            'municipio. Solo acceso administrativo; no hay '
                            'registro público.',
                  textAlign: TextAlign.center,
                ),
                if (message != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    message!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.error),
                  ),
                ],
                const SizedBox(height: 28),
                if (busy)
                  const Center(child: CircularProgressIndicator())
                else if (denied)
                  OutlinedButton.icon(
                    onPressed: onSignOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  )
                else ...[
                  if (onRetry != null) ...[
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (onSignIn != null)
                    FilledButton.icon(
                      onPressed: onSignIn,
                      icon: const Icon(Icons.login),
                      label: const Text('Iniciar sesión'),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra superior con la identidad confirmada y el cierre de sesión.
class AdminSessionFrame extends StatelessWidget {
  const AdminSessionFrame({
    super.key,
    required this.identity,
    required this.onSignOut,
    required this.child,
  });

  final AdminIdentity identity;
  final VoidCallback onSignOut;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [cs.primary, Color.lerp(cs.primary, cs.tertiary, 0.4)!],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: cs.onPrimary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.verified_user_rounded,
                      size: 16,
                      color: cs.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      identity.name.isEmpty ? 'Administrador' : identity.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onSignOut,
                    style: TextButton.styleFrom(
                      foregroundColor: cs.onPrimary.withValues(alpha: 0.9),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 16),
                    label: const Text(
                      'Salir',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class AdminSessionScope extends InheritedWidget {
  const AdminSessionScope({
    super.key,
    required this.session,
    required super.child,
  });
  final AdminSession session;
  static AdminSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminSessionScope>()!.session;
  @override
  bool updateShouldNotify(AdminSessionScope oldWidget) =>
      oldWidget.session != session;
}
