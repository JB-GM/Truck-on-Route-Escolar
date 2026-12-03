import 'package:flutter/material.dart';

import 'citizen_map_controller.dart';
import 'demo_public_routes.dart';
import 'public_route_models.dart';

/// Consulta ciudadana sin sesión: listado de rutas activas, búsqueda por
/// nombre y estado del recorrido elegido (spec 40).
///
/// El mapa (flutter_map + OpenStreetMap) se añadirá en [_MapPlaceholder]
/// cuando se acuerden los paquetes. Consulta cada 60 s solo mientras la
/// pantalla está visible y la app en primer plano.
class CitizenMapScreen extends StatefulWidget {
  const CitizenMapScreen({super.key, this.controller, this.isDemo = false});

  /// Pantalla con datos ficticios identificados, para desarrollo.
  factory CitizenMapScreen.demo({Key? key}) =>
      CitizenMapScreen(key: key, isDemo: true);

  /// Si es null y [isDemo] es true, la pantalla crea y libera su propio
  /// controlador con [DemoPublicRoutes].
  final CitizenMapController? controller;

  /// Muestra el aviso de datos de demostración.
  final bool isDemo;

  @override
  State<CitizenMapScreen> createState() => _CitizenMapScreenState();
}

class _CitizenMapScreenState extends State<CitizenMapScreen> {
  late final CitizenMapController _controller;
  late final bool _ownsController;
  late final AppLifecycleListener _lifecycle;
  final _searchField = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    if (widget.controller case final controller?) {
      _controller = controller;
    } else {
      final demo = DemoPublicRoutes();
      _controller = CitizenMapController(
        loadRoutes: demo.loadRoutes,
        loadDetail: demo.loadDetail,
      );
    }
    _lifecycle = AppLifecycleListener(
      onShow: _controller.startPolling,
      onHide: _controller.stopPolling,
    );
    _controller.loadRoutes();
    _controller.startPolling();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _controller.stopPolling();
    if (_ownsController) _controller.dispose();
    _searchField.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final detail = _controller.detail;
        final selected = _controller.selectedRouteId != null;
        return PopScope(
          canPop: !selected,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _controller.clearSelection();
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(detail?.name ?? 'Rutas de recolección'),
              leading: selected
                  ? IconButton(
                      tooltip: 'Volver al listado',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _controller.clearSelection,
                    )
                  : null,
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isDemo) const _DemoBanner(),
                  if (_controller.connectionLost) const _OfflineBanner(),
                  Expanded(
                    child: selected
                        ? _RouteDetailView(controller: _controller)
                        : _RouteListView(
                            controller: _controller,
                            searchField: _searchField,
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.tertiaryContainer,
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(demoDataNotice),
    ),
  );
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.errorContainer,
    child: const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sin conexión. Se muestra la última información recibida.',
            ),
          ),
        ],
      ),
    ),
  );
}

class _RouteListView extends StatelessWidget {
  const _RouteListView({required this.controller, required this.searchField});

  final CitizenMapController controller;
  final TextEditingController searchField;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: searchField,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Buscar ruta por nombre',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Buscar',
                icon: const Icon(Icons.arrow_forward),
                onPressed: () => controller.setSearch(searchField.text),
              ),
            ),
            onSubmitted: controller.setSearch,
          ),
        ),
        if (controller.notice case final notice?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(notice),
              ),
            ),
          ),
        Expanded(child: _listBody(context)),
      ],
    );
  }

  Widget _listBody(BuildContext context) {
    switch (controller.listStatus) {
      case RouteListStatus.idle:
      case RouteListStatus.loading when controller.routes.isEmpty:
        return const Center(child: CircularProgressIndicator());
      case RouteListStatus.error when controller.routes.isEmpty:
        return _Message(
          icon: Icons.wifi_off,
          text: 'No se pudieron consultar las rutas.',
          action: FilledButton(
            onPressed: controller.loadRoutes,
            child: const Text('Reintentar'),
          ),
        );
      case RouteListStatus.empty:
        return _Message(
          icon: Icons.route_outlined,
          text: controller.search.isEmpty
              ? 'No hay rutas en recorrido en este momento.'
              : 'Ninguna ruta activa coincide con "${controller.search}".',
        );
      case RouteListStatus.loading:
      case RouteListStatus.error:
      case RouteListStatus.ready:
        return RefreshIndicator(
          onRefresh: controller.loadRoutes,
          child: ListView.separated(
            itemCount: controller.routes.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final route = controller.routes[index];
              return ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(route.name),
                subtitle: Text(_routeSubtitle(route)),
                trailing: _StatusChip(status: route.service.status),
                onTap: () => controller.selectRoute(route.id),
              );
            },
          ),
        );
    }
  }

  String _routeSubtitle(PublicRouteSummary route) {
    final distance = route.distanceMeters;
    if (distance == null) return route.service.truckLabel;
    final text = distance < 1000
        ? '${distance.round()} m'
        : '${(distance / 1000).toStringAsFixed(1)} km';
    return '${route.service.truckLabel} · a $text';
  }
}

class _RouteDetailView extends StatelessWidget {
  const _RouteDetailView({required this.controller});

  final CitizenMapController controller;

  @override
  Widget build(BuildContext context) {
    final detail = controller.detail;
    if (detail == null) {
      if (controller.connectionLost) {
        return _Message(
          icon: Icons.wifi_off,
          text: 'No se pudo cargar la ruta.',
          action: FilledButton(
            onPressed: controller.refreshDetail,
            child: const Text('Reintentar'),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }
    final service = detail.service;
    return RefreshIndicator(
      onRefresh: controller.refreshDetail,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  service.truckLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              _StatusChip(status: service.status),
            ],
          ),
          const SizedBox(height: 12),
          _TruckStatusCard(controller: controller),
          const SizedBox(height: 12),
          const _MapPlaceholder(),
          const SizedBox(height: 16),
          Text(
            'Puntos de recolección',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          for (final point in detail.points)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text('${point.sequence}')),
              title: Text(point.name),
              subtitle: Text(_pointText(point)),
            ),
        ],
      ),
    );
  }

  String _pointText(ServicePoint point) {
    switch (point.status) {
      case PointStatus.attended:
        return 'Atendido';
      case PointStatus.skipped:
        return 'No atendido en este recorrido';
      case PointStatus.pending:
      case null:
        final minutes = controller.etaMinutesFor(point.id);
        if (minutes == null) return 'Llegada aproximada no disponible';
        if (minutes == 0) return 'Llegada aproximada: en este momento';
        return 'Llegada aproximada: $minutes min';
    }
  }
}

class _TruckStatusCard extends StatelessWidget {
  const _TruckStatusCard({required this.controller});

  final CitizenMapController controller;

  @override
  Widget build(BuildContext context) {
    final position = controller.detail?.service.position;
    final (
      IconData icon,
      String title,
      String body,
    ) = switch (controller.truckDisplay) {
      TruckDisplay.noPosition => (
        Icons.location_disabled,
        'Sin ubicación del camión',
        'El camión todavía no ha enviado su ubicación.',
      ),
      TruckDisplay.paused => (
        Icons.pause_circle_outline,
        'Recorrido en pausa',
        'Se muestra la última ubicación de recolección. '
            'La llegada aproximada no está disponible.',
      ),
      TruckDisplay.stale => (
        Icons.update_disabled,
        'Sin actualización',
        'La ubicación del camión no se ha actualizado recientemente.',
      ),
      TruckDisplay.live || null => (
        Icons.local_shipping,
        'En recorrido',
        'Las llegadas son aproximadas; no consideran el tráfico.',
      ),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(
          position == null
              ? body
              : '$body\nÚltima actualización: '
                    '${_formatTime(position.recordedAt)}',
        ),
        isThreeLine: position != null,
      ),
    );
  }
}

/// Espacio reservado para el mapa con atribución de OpenStreetMap.
class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    height: 160,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Text('Mapa pendiente de integrar'),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final ServiceStatus status;

  @override
  Widget build(BuildContext context) => Chip(
    visualDensity: VisualDensity.compact,
    label: Text(switch (status) {
      ServiceStatus.active => 'En recorrido',
      ServiceStatus.paused => 'En pausa',
      ServiceStatus.scheduled => 'Programado',
      ServiceStatus.completed => 'Finalizado',
      ServiceStatus.cancelled => 'Cancelado',
    }),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          if (action case final action?) ...[
            const SizedBox(height: 12),
            action,
          ],
        ],
      ),
    ),
  );
}

String _formatTime(DateTime time) {
  final local = time.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}
