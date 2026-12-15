import 'package:flutter/material.dart';

import 'features/auth/admin_auth_gate.dart';
import 'features/auth/admin_session.dart';
import 'features/dashboard/live/live_admin_dashboard.dart';
import 'features/catalog/catalog_demo_shell.dart';
import 'features/dashboard/preview/admin_dashboard_preview.dart';
import 'features/dashboard/preview/preview_widgets.dart';

void main() => runApp(const TruckAdminApp());

class TruckAdminApp extends StatelessWidget {
  const TruckAdminApp({
    super.key,
    this.demoCatalog = const bool.fromEnvironment('DEMO_CATALOG'),
    this.demoAdmin = const bool.fromEnvironment('DEMO_ADMIN'),
    this.requireLogin = const String.fromEnvironment('KEYCLOAK_ISSUER') != '',
  });

  final bool demoCatalog;
  final bool demoAdmin;

  final bool requireLogin;

  Widget _panel(BuildContext context) => demoAdmin
      ? const AdminDashboardPreview()
      : demoCatalog
      ? const CatalogDemoShell()
      : LiveAdminDashboard(session: AdminSessionScope.of(context));

  static ThemeData _buildTheme() {
    final cs = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1E9E4E),
      brightness: Brightness.light,
    );
    return ThemeData(
      colorScheme: cs,
      useMaterial3: true,
      visualDensity: VisualDensity.comfortable,
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        headlineMedium: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineSmall: TextStyle(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: TextStyle(fontWeight: FontWeight.w600),
        labelLarge: TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.1),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shadowColor: const Color(0xFF000000).withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 4,
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: cs.primary,
        shadowColor: const Color(0xFF000000).withValues(alpha: 0.15),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
          letterSpacing: -0.3,
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: const Color(0xFF0C5C2A),
        indicatorColor: Colors.white.withValues(alpha: 0.18),
        selectedIconTheme: const IconThemeData(color: Colors.white, size: 24),
        unselectedIconTheme: IconThemeData(
          color: Colors.white.withValues(alpha: 0.55),
          size: 24,
        ),
        selectedLabelTextStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: Colors.white.withValues(alpha: 0.65),
          fontSize: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          animationDuration: const Duration(milliseconds: 150),
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered)) return 4;
            if (states.contains(WidgetState.pressed)) return 0;
            return 2;
          }),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          animationDuration: const Duration(milliseconds: 150),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          animationDuration: const Duration(milliseconds: 150),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
        filled: true,
        fillColor: cs.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 8,
        shadowColor: const Color(0xFF000000).withValues(alpha: 0.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Truck on Route · Administración',
    theme: demoAdmin ? adminPreviewTheme() : _buildTheme(),
    debugShowCheckedModeBanner: false,
    initialRoute: requireLogin ? '/' : null,
    home: requireLogin
        ? AdminAuthGate(
            createSession: AdminSession.fromEnvironment,
            builder: (context, identity, onSignOut, _) => AdminSessionFrame(
              identity: identity,
              onSignOut: onSignOut,
              child: _panel(context),
            ),
          )
        : demoAdmin || demoCatalog
        ? _panel(context)
        : const AdminAccessScreen(
            message:
                'Configura KEYCLOAK_ISSUER para entrar a la administración.',
          ),
  );
}
