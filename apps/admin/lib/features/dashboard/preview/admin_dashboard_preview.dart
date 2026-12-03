import 'package:flutter/material.dart';

import '../../scheduling/demo_schedule.dart';
import '../../scheduling/schedule_page.dart';
import '../../catalog/routes/demo_route_catalog.dart';
import '../../catalog/trucks/demo_truck_catalog.dart';
import 'dashboard_routes_page.dart';
import 'dashboard_trucks_page.dart';
import 'access_preview.dart';
import 'dashboard_catalog_pages.dart';
import 'dashboard_messages_page.dart';
import 'dashboard_operation_pages.dart';
import 'dashboard_overview.dart';
import 'preview_data.dart';
import 'preview_widgets.dart';

class AdminDashboardPreview extends StatefulWidget {
  const AdminDashboardPreview({
    super.key,
    this.loadMapTiles = true,
    this.driversPage,
  });
  final bool loadMapTiles;

  /// Pantalla real de choferes (tarea 2) cuando hay sesión de administrador;
  /// sin ella se mantiene la vista de ejemplo.
  final Widget? driversPage;
  @override
  State<AdminDashboardPreview> createState() => _AdminDashboardPreviewState();
}

class _AdminDashboardPreviewState extends State<AdminDashboardPreview> {
  final _scaffold = GlobalKey<ScaffoldState>();
  final _scroll = ScrollController();
  final _trucks = DemoTruckCatalog();
  final _routes = DemoRouteCatalog();
  late final _schedule = DemoSchedule(routes: _routes, trucks: _trucks);
  DashboardSection _section = DashboardSection.overview;
  bool _access = false;

  @override
  void dispose() {
    _schedule.dispose();
    _routes.dispose();
    _trucks.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _navigate(DashboardSection section) {
    setState(() => _section = section);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _page() => switch (_section) {
    DashboardSection.overview => DashboardOverview(
      onNavigate: _navigate,
      loadTiles: widget.loadMapTiles,
    ),
    DashboardSection.trucks => DashboardTrucksPage(catalog: _trucks),
    DashboardSection.routes => DashboardRoutesPage(
      catalog: _routes,
      loadMapTiles: widget.loadMapTiles,
    ),
    DashboardSection.drivers =>
      widget.driversPage ??
          DashboardCatalogPage(
            key: ValueKey(_section),
            section: _section,
            loadTiles: widget.loadMapTiles,
          ),
    DashboardSection.schedule => SchedulePage(schedule: _schedule),
    DashboardSection.monitoring => DashboardMonitoring(
      loadTiles: widget.loadMapTiles,
    ),
    DashboardSection.messages => const DashboardMessages(),
    DashboardSection.notices => const DashboardNotices(),
    DashboardSection.settings => const DashboardSettings(),
  };

  Widget _sidebar({bool drawer = false}) => ColoredBox(
    color: AdminColors.forest,
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 28, 20, 28),
            child: Row(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: Colors.white,
                  size: 28,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Truck on Route',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Administración',
                        style: TextStyle(
                          color: Color(0xFFAFC9B9),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 16, 14),
            child: Text(
              'OPERACIÓN MUNICIPAL',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1.2,
                color: Color(0xFF9EBEAA),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final section in DashboardSection.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Material(
                      color: _section == section
                          ? const Color(0xFFE7F2EA)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        key: Key('nav-${section.name}'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          if (drawer) Navigator.of(context).pop();
                          _navigate(section);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                section.icon,
                                size: 20,
                                color: _section == section
                                    ? AdminColors.forest
                                    : const Color(0xFFC3D7CB),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  section.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _section == section
                                        ? AdminColors.forest
                                        : const Color(0xFFD9E6DD),
                                    fontSize: 13,
                                    fontWeight: _section == section
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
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
          Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0xFF446A54),
                  child: Text(
                    'AD',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Administrador',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Cuenta de ejemplo',
                        style: TextStyle(
                          color: Color(0xFF9EBEAA),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_access) {
      return AccessPreview(onExplore: () => setState(() => _access = false));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1180;
        return Scaffold(
          key: _scaffold,
          drawer: wide
              ? null
              : Drawer(width: 270, child: _sidebar(drawer: true)),
          body: Row(
            children: [
              if (wide) SizedBox(width: 244, child: _sidebar()),
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 76,
                      padding: EdgeInsets.symmetric(horizontal: wide ? 28 : 16),
                      color: Colors.white,
                      child: Row(
                        children: [
                          if (!wide) ...[
                            IconButton(
                              tooltip: 'Abrir menú',
                              onPressed: () =>
                                  _scaffold.currentState?.openDrawer(),
                              icon: const Icon(Icons.menu),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PANEL ADMINISTRADOR',
                                  style: TextStyle(
                                    fontSize: 9,
                                    letterSpacing: 1.1,
                                    color: AdminColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _section.label,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (constraints.maxWidth >= 650)
                            const StatusTag(
                              'Municipio de ejemplo',
                              tone: TagTone.neutral,
                            ),
                          const SizedBox(width: 10),
                          IconButton(
                            tooltip: 'Vista de acceso',
                            onPressed: () => setState(() => _access = true),
                            icon: const Icon(Icons.account_circle_outlined),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      color: const Color(0xFFFFF7E8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: AdminColors.amber,
                          ),
                          SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              'Vista de diseño · Datos de ejemplo · Funciones pendientes',
                              style: TextStyle(
                                fontSize: 11,
                                color: AdminColors.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scroll,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 1700),
                            padding: EdgeInsets.all(wide ? 28 : 16),
                            child: _page(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
