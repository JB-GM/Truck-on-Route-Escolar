import 'package:flutter/material.dart';

import 'preview_widgets.dart';

class AccessPreview extends StatelessWidget {
  const AccessPreview({super.key, required this.onExplore});
  final VoidCallback onExplore;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          if (constraints.maxWidth >= 1000)
            Expanded(
              child: Container(
                color: AdminColors.forest,
                padding: const EdgeInsets.all(64),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_shipping_outlined,
                          color: Colors.white,
                          size: 30,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Truck on Route',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Spacer(),
                    Icon(
                      Icons.route_outlined,
                      size: 72,
                      color: Color(0xFFAAD9BD),
                    ),
                    SizedBox(height: 28),
                    Text(
                      'Administra las rutas\nde recolección.',
                      style: TextStyle(
                        fontSize: 38,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Planeación, seguimiento y comunicación\nen una misma vista.',
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.6,
                        color: Color(0xFFBED4C6),
                      ),
                    ),
                    Spacer(),
                    Text(
                      'Panel web de administración municipal',
                      style: TextStyle(color: Color(0xFFBED4C6), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AdminColors.mint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.local_shipping_outlined,
                            color: AdminColors.green,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Bienvenido al panel',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.6,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Usa tu cuenta de administrador para gestionar el servicio de recolección.',
                        style: TextStyle(color: AdminColors.muted, height: 1.6),
                      ),
                      const SizedBox(height: 30),
                      FilledButton.icon(
                        onPressed: () => pendingAction(
                          context,
                          'Iniciar sesión con Keycloak',
                        ),
                        icon: const Icon(Icons.login),
                        label: const Text('Continuar con Keycloak'),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'El acceso aún no está integrado. Esta pantalla no valida credenciales ni crea sesiones.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AdminColors.muted,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Divider(),
                      const SizedBox(height: 20),
                      OutlinedButton(
                        onPressed: onExplore,
                        child: const Text('Explorar panel de ejemplo'),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Solo acceso administrativo. No hay registro público.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AdminColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
