import 'package:flutter/material.dart';

import '../contact/contact_screen.dart';
import '../contact/demo_contact.dart';
import '../contact/municipality_contact.dart';
import '../notices/demo_notices.dart';
import '../notices/notice.dart';
import '../notices/proximity_alert.dart';

import '../notices/notices_screen.dart';
import 'citizen_location.dart';
import 'citizen_map_controller.dart';
import 'citizen_route_map.dart';
import 'demo_public_routes.dart';
import 'map_view_data.dart';
import 'public_route_models.dart';
import 'public_routes_api.dart';

final _sessionAlerts = ProximityAlertTracker();

/// Avisos públicos, opcionalmente de una ruta (`?route_id=`).
typedef RouteNoticesLoader = Future<List<Notice>> Function({String? routeId});

/// Contacto público del municipio.
typedef ContactLoader = Future<MunicipalityContact> Function();

/// Consulta ciudadana sin sesión: listado de rutas activas, búsqueda por
/// nombre, GPS opcional y mapa OpenStreetMap del recorrido elegido (spec 40).
///
/// Consulta cada 60 s solo mientras la pantalla está visible y la app en
/// primer plano.
class CitizenMapScreen extends StatefulWidget {
  const CitizenMapScreen({
    super.key,
    this.controller,
    this.isDemo = false,
    this.locate,
    this.loadTiles = true,
    this.loadNotices,
    this.loadContact,
  });

  /// Pantalla con datos ficticios identificados, para desarrollo.
  factory CitizenMapScreen.demo({Key? key, bool loadTiles = true}) =>
      CitizenMapScreen(key: key, isDemo: true, loadTiles: loadTiles);

  /// Si es null, la pantalla crea y libera su propio controlador: con
  /// [DemoPublicRoutes] si [isDemo] es true, o con [PublicRoutesApi].
  final CitizenMapController? controller;

  /// Muestra el aviso de datos de demostración.
  final bool isDemo;

  /// Pide la ubicación al entrar. Null: sin GPS, solo búsqueda manual.
  final LocationProvider? locate;

  /// False en pruebas para no pedir teselas a la red.
  final bool loadTiles;

  /// Avisos de la tarea 5 (`GET /public/notices`). Si es null se usa la API
  /// cuando la pantalla crea su propio cliente, o datos de ejemplo
  /// identificados en modo demo.
  final RouteNoticesLoader? loadNotices;

  /// Contacto municipal de la tarea 5 (`GET /public/contact`), con la misma
  /// regla que [loadNotices].
  final ContactLoader? loadContact;

  @override
  State<CitizenMapScreen> createState() => _CitizenMapScreenState();
}

class _CitizenMapScreenState extends State<CitizenMapScreen> {
  late final CitizenMapController _controller;
  late final bool _ownsController;
  late final AppLifecycleListener _lifecycle;
  final _searchField = TextEditingController();
  PublicRoutesApi? _api;
  CitizenLocation? _location;
  bool _locating = false;
  String? _alertPoint;
  void _checkAlert() {
    final detail = _controller.detail;
    if (!mounted || _covered || detail == null || _alertPoint == null) return;
    for (final p in detail.points) {
      if (p.id != _alertPoint) continue;
      final eta = _controller.etaMinutesFor(p.id);
      if (_sessionAlerts.shouldAlert(
        serviceId: detail.service.id,
        pointId: p.id,
        etaMinutes: eta,
      )) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_covered) {
            showProximityAlert(context, pointName: p.name, minutes: eta!);
          }
        });
      }
    }
  }

  void _selectAlert(String point) {
    setState(() => _alertPoint = point);
    _checkAlert();
  }

  /// Avisos o contacto están encima: el mapa no consulta.
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    if (widget.controller case final controller?) {
      _controller = controller;
    } else if (widget.isDemo) {
      final demo = DemoPublicRoutes();
      _controller = CitizenMapController(
        loadRoutes: demo.loadRoutes,
        loadDetail: demo.loadDetail,
      );
    } else {
      final api = _api = PublicRoutesApi();
      _controller = CitizenMapController(
        loadRoutes: api.loadRoutes,
        loadDetail: api.loadDetail,
      );
    }
    _controller.addListener(_checkAlert);
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (!_covered) _controller.startPolling();
      },
      onHide: _controller.stopPolling,
    );
    _controller.loadRoutes();
    _controller.startPolling();
    if (widget.locate case final locate?) {
      _locating = true;
      _locate(locate);
    }
  }

  void _retryLocation() {
    final locate = widget.locate;
    if (locate == null || _locating) return;
    setState(() => _locating = true);
    _locate(locate);
  }

  /// Pide la ubicación una vez al entrar o cuando el ciudadano lo pide.
  /// Nunca abre Ajustes ni insiste: sin ubicación se usa el buscador.
  Future<void> _locate(LocationProvider locate) async {
    final location = await locate();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _location = location;
    });
    if (location.outcome == LocationOutcome.found) {
      await _controller.setLocation(location.latitude, location.longitude);
    }
  }

  /// Abre avisos o contacto. El mapa deja de consultar mientras no está
  /// visible y reanuda al volver.
  Future<void> _open(WidgetBuilder builder) async {
    _covered = true;
    _controller.stopPolling();
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
    if (!mounted) return;
    _covered = false;
    _controller.startPolling();
    if (_controller.selectedRouteId != null) {
      await _controller.refreshDetail();
    } else {
      await _controller.loadRoutes();
    }
  }

  /// Avisos de la ruta abierta, o de todas desde el listado.
  void _openNotices() {
    final load = widget.loadNotices ?? _api?.loadNotices;
    final routeId = _controller.selectedRouteId;
    _open(
      (_) => NoticesScreen(
        load: load == null ? loadDemoNotices : () => load(routeId: routeId),
        isDemo: load == null,
      ),
    );
  }

  void _openContact() {
    final load = widget.loadContact ?? _api?.loadContact;
    _open(
      (_) => load == null
          ? const ContactScreen(contact: demoContact, isDemo: true)
          : _ContactPage(load: load),
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_checkAlert);
    _lifecycle.dispose();
    _controller.stopPolling();
    if (_ownsController) _controller.dispose();
    _api?.close();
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
              actions: [
                IconButton(
                  tooltip: 'Avisos',
                  icon: const Icon(Icons.campaign_outlined),
                  onPressed: _openNotices,
                ),
                IconButton(
                  tooltip: 'Contacto',
                  icon: const Icon(Icons.support_agent),
                  onPressed: _openContact,
                ),
              ],
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isDemo) const _DemoBanner(),
                  if (_controller.connectionLost) const _OfflineBanner(),
                  Expanded(
                    child: selected
                        ? _RouteDetailView(
                            controller: _controller,
                            loadTiles: widget.loadTiles,
                            selectedPoint: _alertPoint,
                            onSelectPoint: _selectAlert,
                          )
                        : _RouteListView(
                            controller: _controller,
                            searchField: _searchField,
                            location: _LocationNotice(
                              enabled: widget.locate != null,
                              locating: _locating,
                              location: _location,
                              onRetry: _retryLocation,
                            ),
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

/// Carga el contacto de la API y lo muestra con [ContactScreen].
class _ContactPage extends StatefulWidget {
  const _ContactPage({required this.load});

  final ContactLoader load;

  @override
  State<_ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<_ContactPage> {
  late Future<MunicipalityContact> _contact = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MunicipalityContact>(
      future: _contact,
      builder: (context, snapshot) {
        if (snapshot.hasData) return ContactScreen(contact: snapshot.data!);
        return Scaffold(
          appBar: AppBar(title: const Text('Contacto del municipio')),
          body: snapshot.hasError
              ? _Message(
                  icon: Icons.wifi_off,
                  text: 'No se pudo cargar el contacto.',
                  action: FilledButton(
                    onPressed: () => setState(() {
                      _contact = widget.load();
                    }),
                    child: const Text('Reintentar'),
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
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

/// Estado del GPS en el listado. Sin ubicación se continúa con el buscador.
class _LocationNotice extends StatelessWidget {
  const _LocationNotice({
    required this.enabled,
    required this.locating,
    required this.location,
    required this.onRetry,
  });

  final bool enabled;
  final bool locating;
  final CitizenLocation? location;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    if (locating) {
      return const ListTile(
        dense: true,
        leading: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('Buscando tu ubicación…'),
      );
    }
    final outcome = location?.outcome;
    if (outcome == null) return const SizedBox.shrink();
    if (outcome == LocationOutcome.found) {
      return const ListTile(
        dense: true,
        leading: Icon(Icons.my_location),
        title: Text('Se muestra primero la ruta más cercana a ti.'),
      );
    }
    final text = switch (outcome) {
      LocationOutcome.blocked =>
        'Permiso de ubicación bloqueado. Busca tu ruta por nombre.',
      LocationOutcome.serviceDisabled =>
        'La ubicación del teléfono está apagada. Busca tu ruta por nombre.',
      _ => 'Sin ubicación. Busca tu ruta por nombre.',
    };
    return ListTile(
      dense: true,
      leading: const Icon(Icons.location_off_outlined),
      title: Text(text),
      trailing: outcome == LocationOutcome.blocked
          ? null
          : TextButton(
              onPressed: onRetry,
              child: const Text('Usar mi ubicación'),
            ),
    );
  }
}

class _RouteListView extends StatelessWidget {
  const _RouteListView({
    required this.controller,
    required this.searchField,
    required this.location,
  });

  final CitizenMapController controller;
  final TextEditingController searchField;
  final Widget location;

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
        location,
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
  const _RouteDetailView({
    required this.controller,
    required this.loadTiles,
    required this.selectedPoint,
    required this.onSelectPoint,
  });
  final String? selectedPoint;
  final ValueChanged<String> onSelectPoint;

  final CitizenMapController controller;
  final bool loadTiles;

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
          CitizenRouteMap(
            data: CitizenMapViewData.fromController(controller),
            routeId: detail.id,
            loadTiles: loadTiles,
          ),
          const CitizenMapLegend(),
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
              onTap: () => onSelectPoint(point.id),
              trailing: IconButton(
                tooltip: 'Avisarme al acercarse (con la app abierta)',
                onPressed: () => onSelectPoint(point.id),
                icon: Icon(
                  selectedPoint == point.id
                      ? Icons.notifications_active
                      : Icons.notifications_none,
                ),
              ),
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
