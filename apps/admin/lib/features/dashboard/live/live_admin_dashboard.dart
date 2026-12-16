import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api_client.dart';
import '../../auth/admin_session.dart';
import '../../catalog/routes/admin_route.dart';
import '../../catalog/routes/route_editor_screen.dart';
import '../../chat/connected_chat.dart';
import '../../scheduling/service_map.dart';
import '../../drivers/drivers_api.dart';
import '../../drivers/drivers_screen.dart';
import '../preview/preview_data.dart' show DashboardSection;
import '../preview/preview_widgets.dart';

class LiveAdminDashboard extends StatefulWidget {
  const LiveAdminDashboard({super.key, required this.session, this.api});
  final ApiClient? api;
  final AdminSession session;
  @override
  State<LiveAdminDashboard> createState() => _LiveAdminDashboardState();
}

class _LiveAdminDashboardState extends State<LiveAdminDashboard> {
  late final ApiClient _api =
      widget.api ??
      ApiClient(
        baseUrl: const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://localhost:8090',
        ),
        token: widget.session.auth.accessToken,
        onExpired: _expire,
      );
  late final DriversApi _driversApi = DriversApi.fromEnvironment(
    widget.session.auth.accessToken,
    onExpired: _expire,
  );
  void _expire() {
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    widget.session.auth.clearLocalSession();
    widget.session.retry();
  }

  DashboardSection _section = DashboardSection.overview;
  List<Map<String, dynamic>> _trucks = [],
      _routes = [],
      _drivers = [],
      _services = [],
      _notices = [];
  Map<String, dynamic> _contact = {};
  final _day = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  String? _error, _selected;
  bool _loading = false;
  int _request = 0;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop, onShow: _start);
    _start();
  }

  void _start() {
    _stop();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _load());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() => _loading = true);
    try {
      final data = await Future.wait<dynamic>([
        _api.list('/trucks'),
        _api.list('/routes'),
        _api.list('/drivers'),
        _api.list('/services?date=${Uri.encodeQueryComponent(_day.text)}'),
        _api.request('GET', '/public/contact'),
        _api.list('/public/notices'),
      ]);
      if (!mounted || request != _request) return;
      setState(() {
        _trucks = data[0];
        _routes = data[1];
        _drivers = data[2];
        _services = data[3];
        _contact = Map<String, dynamic>.from(data[4]);
        _notices = data[5];
        _error = null;
        if (!_services.any((s) => s['id'] == _selected)) {
          _selected = _services.isEmpty ? null : _services.first['id'];
        }
      });
    } catch (e) {
      if (mounted && request == _request) setState(() => _error = e.toString());
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    _day.dispose();
    _api.close();
    _driversApi.close();
    super.dispose();
  }

  Future<void> _run(Future<dynamic> Function() action) async {
    try {
      await action();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<Map<String, dynamic>?> _form(
    String title,
    Map<String, String> fields, {
    Map<String, dynamic> initial = const {},
    Map<String, int> limits = const {},
    Map<String, Map<String, String>> options = const {},
    bool active = false,
    bool nullable = false,
    required Future<dynamic> Function(Map<String, dynamic>) save,
  }) => showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _EditDialog(
      title: title,
      fields: fields,
      initial: initial,
      limits: limits,
      options: options,
      active: active,
      nullable: nullable,
      save: save,
    ),
  );
  Future<void> _truck([Map<String, dynamic>? item]) async {
    final result = await _form(
      item == null ? 'Registrar camión' : 'Editar camión',
      {'label': 'Nombre del camión', 'plate': 'Matrícula'},
      initial: item ?? {},
      limits: {'label': 60, 'plate': 20},
      active: item != null,
      save: (data) => _api.request(
        item == null ? 'POST' : 'PATCH',
        item == null ? '/trucks' : '/trucks/${item['id']}',
        data,
      ),
    );
    if (result != null) await _load();
  }

  Future<void> _route([Map<String, dynamic>? item]) async {
    AdminRoute? original;
    if (item != null) {
      final path = [
        for (final p in item['path'] as List)
          LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble()),
      ];
      var previous = 0;
      final points = <CollectionPoint>[];
      for (final p in item['points'] as List) {
        var best = previous;
        var distance = double.infinity;
        for (var i = previous; i < path.length; i++) {
          final d = const Distance()(
            path[i],
            LatLng(
              (p['latitude'] as num).toDouble(),
              (p['longitude'] as num).toDouble(),
            ),
          );
          if (d < distance) {
            distance = d;
            best = i;
          }
        }
        points.add(
          CollectionPoint(id: p['id'], name: p['name'], vertexIndex: best),
        );
        previous = best;
      }
      original = AdminRoute(
        id: item['id'],
        name: item['name'],
        path: path,
        points: points,
        active: item['active'],
      );
    }
    _stop();
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RouteEditorScreen(
          route: original,
          onSave: (data) async {
            final body = {...data};
            if (item == null) body.remove('active');
            await _api.request(
              item == null ? 'POST' : 'PATCH',
              item == null ? '/routes' : '/routes/${item['id']}',
              body,
            );
          },
        ),
      ),
    );
    if (mounted) {
      _start();
      if (saved == true) await _load();
    }
  }

  Future<void> _schedule([Map<String, dynamic>? item]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ScheduleDialog(
        api: _api,
        date: _day.text,
        routes: _routes,
        trucks: _trucks,
        drivers: _drivers,
        service: item,
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _cancel(Map<String, dynamic> service) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar recorrido?'),
        content: const Text(
          'Dejará de mostrarse al ciudadano y se avisará del cambio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar recorrido'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await _run(
        () => _api.request('PATCH', '/services/${service['id']}', {
          'status': 'cancelled',
        }),
      );
    }
  }

  String _name(List<Map<String, dynamic>> data, Object? id, String field) =>
      data.where((r) => r['id'] == id).firstOrNull?[field]?.toString() ??
      'Sin información';
  String _status(Object? status) =>
      {
        'scheduled': 'Programado',
        'active': 'En recorrido',
        'paused': 'En pausa',
        'completed': 'Finalizado',
        'cancelled': 'Cancelado',
      }[status] ??
      status.toString();
  Widget _card(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: _HoverCard(child: PreviewCard(child: child)),
  );

  Color _statusColor(BuildContext context, Object? status) {
    final cs = Theme.of(context).colorScheme;
    return switch (status) {
      'active' => Colors.green.shade700,
      'paused' => Colors.orange.shade700,
      'cancelled' => cs.error,
      'completed' => cs.primary,
      _ => cs.onSurfaceVariant,
    };
  }

  Widget _statusChip(BuildContext context, Object? status) {
    final color = _statusColor(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        _status(status),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String count,
    required String label,
    Color? color,
  }) {
    final cs = Theme.of(context).colorScheme;
    final c = color ?? cs.primary;
    final isAccented = color != null;
    return Expanded(
      child: _HoverCard(
        child: Container(
          decoration: BoxDecoration(
            gradient: isAccented
                ? LinearGradient(
                    colors: [
                      c.withValues(alpha: 0.12),
                      c.withValues(alpha: 0.04),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(16),
            border: isAccented
                ? Border.all(color: c.withValues(alpha: 0.25))
                : null,
            color: isAccented ? null : cs.surface,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: c, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: c,
                        height: 1.0,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _servicesView() => Column(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => _schedule(),
          icon: const Icon(Icons.add),
          label: const Text('Programar recorrido'),
        ),
      ),
      const SizedBox(height: 12),
      if (_services.isEmpty) const Text('No hay recorridos para esta jornada.'),
      for (final s in _services)
        _card(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: _statusColor(context, s['status']),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _name(_routes, s['route_id'], 'name'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            _statusChip(context, s['status']),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_name(_trucks, s['truck_id'], 'label')} · ${_name(_drivers, s['driver_id'], 'name')}',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          s['service_date'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (s['status'] == 'scheduled')
                              TextButton(
                                onPressed: () => _schedule(s),
                                child: const Text('Editar'),
                              ),
                            if (!{
                              'completed',
                              'cancelled',
                            }.contains(s['status']))
                              TextButton(
                                onPressed: () => _cancel(s),
                                child: const Text('Cancelar recorrido'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
  Widget _monitor() {
    final current = _services.where((s) => s['id'] == _selected).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _serviceSelector(),
        if (current != null) ...[
          const SizedBox(height: 12),
          Text(_status(current['status'])),
          Text(
            'Revisión ${current['revision']} · Gris: recorrido · Verde: pendiente',
          ),
          ServiceMap(service: current),
          const SizedBox(height: 12),
          if (current['position'] == null)
            const Text('El chofer todavía no envía ubicación.')
          else
            Text('Última actualización: ${current['position']['recorded_at']}'),
          Wrap(
            spacing: 8,
            children: [
              if (current['status'] == 'active')
                FilledButton(
                  onPressed: () async {
                    final result = await _form(
                      'Pausar por incidente',
                      {'reason': 'Motivo'},
                      limits: {'reason': 300},
                      save: (data) => _api.request(
                        'POST',
                        '/services/${current['id']}/pause',
                        data,
                      ),
                    );
                    if (result != null) await _load();
                  },
                  child: const Text('Pausar'),
                ),
              if (current['status'] == 'paused') ...[
                OutlinedButton(
                  onPressed: () async {
                    final saved = await showDialog<bool>(
                      context: context,
                      builder: (_) => DetourEditor(api: _api, service: current),
                    );
                    if (saved == true) await _load();
                  },
                  child: const Text('Modificar tramo pendiente'),
                ),
                FilledButton(
                  onPressed: () => _run(
                    () => _api.request(
                      'POST',
                      '/services/${current['id']}/resume',
                      {},
                    ),
                  ),
                  child: const Text('Reanudar'),
                ),
              ],
            ],
          ),
        ] else
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Selecciona o programa un recorrido.'),
          ),
      ],
    );
  }

  Widget _serviceSelector() => DropdownButtonFormField<String>(
    initialValue: _selected,
    key: ValueKey('selector-$_selected-${_services.length}'),
    isExpanded: true,
    decoration: const InputDecoration(labelText: 'Recorrido'),
    items: [
      for (final s in _services)
        DropdownMenuItem(
          value: s['id'] as String,
          child: Text(
            '${_name(_routes, s['route_id'], 'name')} · ${_status(s['status'])}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ],
    onChanged: (id) => setState(() => _selected = id),
  );
  Widget _body() => switch (_section) {
    DashboardSection.overview => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _statCard(
              context,
              icon: Icons.route_outlined,
              count: '${_routes.length}',
              label: 'Rutas',
            ),
            const SizedBox(width: 10),
            _statCard(
              context,
              icon: Icons.local_shipping_outlined,
              count: '${_trucks.length}',
              label: 'Camiones',
            ),
            const SizedBox(width: 10),
            _statCard(
              context,
              icon: Icons.people_outline,
              count: '${_drivers.length}',
              label: 'Choferes',
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _statCard(
              context,
              icon: Icons.play_circle_outline,
              count:
                  '${_services.where((s) => s['status'] == 'active').length}',
              label: 'En marcha',
              color: Colors.green.shade700,
            ),
            const SizedBox(width: 10),
            _statCard(
              context,
              icon: Icons.pause_circle_outline,
              count:
                  '${_services.where((s) => s['status'] == 'paused').length}',
              label: 'En pausa',
              color: Colors.orange.shade700,
            ),
            const SizedBox(width: 10),
            _statCard(
              context,
              icon: Icons.schedule_outlined,
              count:
                  '${_services.where((s) => s['status'] == 'scheduled').length}',
              label: 'Programados',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Recorridos de hoy',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        _servicesView(),
      ],
    ),
    DashboardSection.trucks => Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _truck(),
            icon: const Icon(Icons.add),
            label: const Text('Registrar camión'),
          ),
        ),
        const SizedBox(height: 12),
        for (final t in _trucks)
          _card(
            ListTile(
              title: Text(t['label']),
              subtitle: Text(
                '${t['plate']} · ${t['active'] ? 'Activo' : 'Inactivo'}',
              ),
              trailing: IconButton(
                tooltip: 'Editar camión',
                onPressed: () => _truck(t),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
      ],
    ),
    DashboardSection.routes => Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _route(),
            icon: const Icon(Icons.add),
            label: const Text('Nueva ruta'),
          ),
        ),
        const SizedBox(height: 12),
        for (final r in _routes)
          _card(
            ListTile(
              title: Text(r['name']),
              subtitle: Text(
                '${(r['points'] as List).length} puntos · ${r['active'] ? 'Disponible' : 'Desactivada'}',
              ),
              trailing: IconButton(
                tooltip: 'Editar ruta',
                onPressed: () => _route(r),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          ),
      ],
    ),
    DashboardSection.drivers => DriversScreen(
      api: _driversApi,
      onChanged: _load,
    ),
    DashboardSection.schedule => _servicesView(),
    DashboardSection.monitoring => _monitor(),
    DashboardSection.messages => Column(
      children: [
        _serviceSelector(),
        const SizedBox(height: 12),
        if (_selected != null)
          SizedBox(
            height: 620,
            child: ConnectedChat(
              key: ValueKey(_selected),
              api: _api,
              serviceId: _selected!,
              userId: widget.session.identity!.id,
              status: _services.firstWhere(
                (s) => s['id'] == _selected,
              )['status'],
              embedded: true,
            ),
          )
        else
          const Text('No hay recorridos en esta jornada.'),
      ],
    ),
    DashboardSection.notices => Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: () async {
              final result = await _form(
                'Publicar aviso',
                {'route_id': 'Ruta', 'message': 'Mensaje'},
                options: {
                  'route_id': {for (final r in _routes) r['id']: r['name']},
                },
                limits: {'message': 500},
                save: (data) => _api.request('POST', '/notices', data),
              );
              if (result != null) await _load();
            },
            child: const Text('Publicar aviso'),
          ),
        ),
        const SizedBox(height: 12),
        for (final n in _notices)
          _card(
            ListTile(
              title: Text(n['message']),
              subtitle: Text(
                '${_name(_routes, n['route_id'], 'name')} · ${_formatNoticeDate(n['created_at'] as String)}',
              ),
            ),
          ),
      ],
    ),
    DashboardSection.settings => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final key in ['name', 'email', 'phone', 'whatsapp'])
          ListTile(
            title: Text(
              {
                'name': 'Municipio',
                'email': 'Correo',
                'phone': 'Teléfono',
                'whatsapp': 'WhatsApp',
              }[key]!,
            ),
            subtitle: Text(_contact[key]?.toString() ?? 'Sin configurar'),
          ),
        FilledButton(
          onPressed: () async {
            final result = await _form(
              'Contacto del municipio',
              {
                'name': 'Municipio',
                'email': 'Correo',
                'phone': 'Teléfono',
                'whatsapp': 'WhatsApp',
              },
              initial: _contact,
              limits: {'name': 100, 'email': 254, 'phone': 30, 'whatsapp': 30},
              nullable: true,
              save: (data) => _api.request('PATCH', '/contact', data),
            );
            if (result != null) await _load();
          },
          child: const Text('Editar contacto'),
        ),
      ],
    ),
  };
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 1000;
      final cs = Theme.of(context).colorScheme;
      final menu = NavigationRail(
        selectedIndex: DashboardSection.values.indexOf(_section),
        onDestinationSelected: (index) =>
            setState(() => _section = DashboardSection.values[index]),
        extended: true,
        leading: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.local_shipping_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'TRUCK ON ROUTE',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1.8,
                ),
              ),
            ],
          ),
        ),
        destinations: [
          for (final s in DashboardSection.values)
            NavigationRailDestination(icon: Icon(s.icon), label: Text(s.label)),
        ],
      );
      final content = Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _section.label,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: _day,
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'Jornada',
                      prefixIcon: const Icon(Icons.calendar_today, size: 16),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Actualizar datos',
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              actions: [
                TextButton(onPressed: _load, child: const Text('Reintentar')),
              ],
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _body(),
            ),
          ),
        ],
      );
      return Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Icon(
                Icons.local_shipping,
                color: Theme.of(context).colorScheme.primary,
                size: 26,
              ),
              const SizedBox(width: 10),
              const Text('Truck on Route'),
              const SizedBox(width: 6),
              Text(
                '· Administración',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w400,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        drawer: wide
            ? null
            : Drawer(
                child: SafeArea(
                  child: ListView(
                    children: [
                      for (final s in DashboardSection.values)
                        ListTile(
                          leading: Icon(s.icon),
                          title: Text(s.label),
                          selected: s == _section,
                          onTap: () {
                            Navigator.pop(context);
                            setState(() => _section = s);
                          },
                        ),
                    ],
                  ),
                ),
              ),
        body: wide
            ? Row(
                children: [
                  menu,
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      );
    },
  );
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({
    required this.title,
    required this.fields,
    required this.initial,
    required this.limits,
    required this.options,
    required this.active,
    required this.nullable,
    required this.save,
  });
  final String title;
  final Map<String, String> fields;
  final Map<String, dynamic> initial;
  final Map<String, int> limits;
  final Map<String, Map<String, String>> options;
  final bool active, nullable;
  final Future<dynamic> Function(Map<String, dynamic>) save;
  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  final _form = GlobalKey<FormState>();
  late final _controllers = {
    for (final key in widget.fields.keys)
      key: TextEditingController(text: widget.initial[key]?.toString() ?? ''),
  };
  final _selected = <String, String?>{};
  late bool _active = widget.initial['active'] ?? true;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        for (final key in widget.fields.keys)
          key: widget.options.containsKey(key)
              ? _selected[key]
              : widget.nullable && _controllers[key]!.text.trim().isEmpty
              ? null
              : _controllers[key]!.text.trim(),
        if (widget.active) 'active': _active,
      };
      final result = await widget.save(body);
      if (mounted) {
        Navigator.pop(context, Map<String, dynamic>.from(result as Map));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: SizedBox(
      width: 460,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in widget.fields.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: widget.options.containsKey(field.key)
                    ? DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: InputDecoration(labelText: field.value),
                        items: [
                          for (final o in widget.options[field.key]!.entries)
                            DropdownMenuItem(
                              value: o.key,
                              child: Text(
                                o.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => _selected[field.key] = value,
                        validator: (v) =>
                            v == null ? 'Selecciona una opción.' : null,
                      )
                    : TextFormField(
                        controller: _controllers[field.key],
                        enabled: !_busy,
                        maxLength: widget.limits[field.key] ?? 100,
                        maxLines: field.key == 'message' ? 3 : 1,
                        decoration: InputDecoration(labelText: field.value),
                        validator: (value) =>
                            !widget.nullable && (value?.trim().isEmpty ?? true)
                            ? 'Campo obligatorio.'
                            : null,
                      ),
              ),
            if (widget.active)
              SwitchListTile(
                title: const Text('Activo'),
                value: _active,
                onChanged: _busy ? null : (v) => setState(() => _active = v),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: Text(_busy ? 'Guardando…' : 'Guardar'),
      ),
    ],
  );
}

class _ScheduleDialog extends StatefulWidget {
  const _ScheduleDialog({
    required this.api,
    required this.date,
    required this.routes,
    required this.trucks,
    required this.drivers,
    this.service,
  });
  final ApiClient api;
  final String date;
  final List<Map<String, dynamic>> routes, trucks, drivers;
  final Map<String, dynamic>? service;
  @override
  State<_ScheduleDialog> createState() => _ScheduleDialogState();
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  final _form = GlobalKey<FormState>();
  late final _date = TextEditingController(
    text: widget.service?['service_date'] ?? widget.date,
  );
  late String? _route = widget.service?['route_id'],
      _truck = widget.service?['truck_id'],
      _driver = widget.service?['driver_id'];
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  Widget _choice(
    String label,
    List<Map<String, dynamic>> data,
    String field,
    String? value,
    void Function(String?) set,
  ) => DropdownButtonFormField<String>(
    initialValue: data.any((d) => d['active'] && d['id'] == value)
        ? value
        : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final d in data)
        if (d['active'])
          DropdownMenuItem(
            value: d['id'] as String,
            child: Text(d[field], overflow: TextOverflow.ellipsis),
          ),
    ],
    onChanged: _busy ? null : set,
    validator: (value) =>
        value == null ? 'Selecciona un recurso activo.' : null,
  );
  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await widget.api.request(
        widget.service == null ? 'POST' : 'PATCH',
        widget.service == null
            ? '/services'
            : '/services/${widget.service!['id']}',
        {
          if (widget.service == null) 'route_id': _route,
          'truck_id': _truck,
          'driver_id': _driver,
          'service_date': _date.text,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.service == null ? 'Programar recorrido' : 'Editar programación',
    ),
    scrollable: true,
    content: SizedBox(
      width: 460,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _date,
              decoration: const InputDecoration(labelText: 'Fecha YYYY-MM-DD'),
              validator: (v) {
                final d = DateTime.tryParse(v ?? '');
                return d == null ||
                        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v!) ||
                        d.toIso8601String().substring(0, 10) != v
                    ? 'Fecha inválida.'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            if (widget.service == null)
              _choice('Ruta', widget.routes, 'name', _route, (v) => _route = v)
            else
              const Text('La ruta y sus puntos originales se conservan.'),
            const SizedBox(height: 12),
            _choice(
              'Camión',
              widget.trucks,
              'label',
              _truck,
              (v) => _truck = v,
            ),
            const SizedBox(height: 12),
            _choice(
              'Chofer',
              widget.drivers,
              'name',
              _driver,
              (v) => _driver = v,
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Guardar programación'),
      ),
    ],
  );
}

String _formatNoticeDate(String isoString) {
  final dt = DateTime.parse(isoString).toLocal();
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final d = dt.day.toString().padLeft(2, '0');
  final m = months[dt.month - 1];
  final h = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$d $m ${dt.year}  $h:$min';
}

/// Tarjeta con animación de escala y sombra al pasar el cursor (web/desktop).
class _HoverCard extends StatefulWidget {
  const _HoverCard({required this.child});
  final Widget child;

  @override
  State<_HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<_HoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.015 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: const Color(0xFF000000).withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
