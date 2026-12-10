import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_appauth/flutter_appauth.dart'
    show FlutterAppAuthUserCancelledException;
import 'package:geolocator/geolocator.dart';

import '../../core/api_client.dart';
import '../auth/mobile_auth_client.dart';
import '../chat/connected_chat.dart';
import '../contact/contact_screen.dart';
import '../contact/municipality_contact.dart';
import '../citizen_map/public_routes_api.dart' show apiBaseUrl;
import 'service_map.dart';

/// Sesión en memoria y operación real del chofer. Sin cola de GPS ni mensajes.
class LiveDriverScreen extends StatefulWidget {
  const LiveDriverScreen({
    super.key,
    this.auth,
    this.api,
    this.locate,
    this.loadTiles = true,
  });
  final MobileAuthClient? auth;
  final ApiClient? api;
  final Future<Position> Function()? locate;
  final bool loadTiles;
  @override
  State<LiveDriverScreen> createState() => _LiveDriverScreenState();
}

class _LiveDriverScreenState extends State<LiveDriverScreen> {
  MobileAuthClient? _auth;
  late final ApiClient _api;
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  Map<String, dynamic>? _me, _service;
  String? _error, _gpsError;
  MunicipalityContact? _contactCache;
  bool _busy = false, _polling = false, _gpsBusy = false, _visible = true;
  int _version = 0;
  @override
  void initState() {
    super.initState();
    try {
      _auth = widget.auth ?? MobileAuthClient.fromEnvironment();
    } catch (_) {
      _error = 'Configura KEYCLOAK_ISSUER para acceder como chofer.';
    }
    _api =
        widget.api ??
        ApiClient(
          baseUrl: apiBaseUrl,
          token: () async {
            try {
              return await _auth?.validAccessToken();
            } catch (_) {
              if (_auth?.hasSession != true) return null;
              rethrow;
            }
          },
          onExpired: _expired,
        );
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _visible = false;
        _version++;
        _timer?.cancel();
      },
      onShow: () {
        _visible = true;
        _startPolling();
        if (_me != null) _refresh();
      },
    );
  }

  void _expired() {
    if (!mounted) return;
    final page = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == page || route.isFirst);
    _version++;
    _timer?.cancel();
    _auth?.clearLocalSession();
    if (mounted) {
      setState(() {
        _me = null;
        _service = null;
        _error = 'Tu sesión terminó. Vuelve a entrar.';
      });
    }
  }

  void _startPolling() {
    _timer?.cancel();
    if (_me != null && _visible) {
      _timer = Timer.periodic(const Duration(seconds: 60), (_) => _tick());
    }
  }

  Future<void> _tick() async {
    if (_polling || _busy || !_visible || _me == null) return;
    _polling = true;
    try {
      await _refresh();
      if (_visible && _service?['status'] == 'active') await _gps();
    } finally {
      _polling = false;
    }
  }

  Future<void> _login() async {
    if (_auth == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth!.signIn();
      final me = Map<String, dynamic>.from(
        await _api.request('GET', '/me') as Map,
      );
      if (me['role'] != 'chofer') {
        // Cerrar también la sesión SSO de Keycloak; si solo se borra la local,
        // el navegador vuelve a entrar con la misma cuenta (I1, issue #3).
        try {
          await _auth!.signOut();
        } catch (_) {
          _auth!.clearLocalSession();
        }
        throw const ApiError(
          403,
          'Esta entrada es solo para choferes. Entra con tu cuenta de chofer.',
        );
      }
      if (!mounted) return;
      setState(() => _me = me);
      await _refresh();
      try {
        _contactCache = MunicipalityContact.fromJson(
          Map<String, Object?>.from(
            await _api.request('GET', '/public/contact') as Map,
          ),
        );
      } catch (_) {}
      _startPolling();
    } on FlutterAppAuthUserCancelledException {
      if (mounted) setState(() => _error = 'Cancelaste el inicio de sesión.');
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiError
              ? e.message
              : 'No se pudo iniciar sesión. Reintenta el acceso de Keycloak.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    _version++;
    _timer?.cancel();
    setState(() {
      _me = null;
      _service = null;
      _busy = true;
    });
    try {
      await _auth?.signOut();
    } catch (_) {
      _auth?.clearLocalSession();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _refresh() async {
    final version = _version;
    try {
      final data = await _api.request('GET', '/driver/assignment');
      if (!mounted || version != _version) return false;
      setState(() {
        _service = data == null ? null : Map<String, dynamic>.from(data as Map);
        _error = null;
      });
      return true;
    } catch (e) {
      if (e is ApiError && e.status == 403) {
        _expired();
        if (mounted) {
          setState(
            () => _error = 'Tu cuenta no tiene acceso operativo. Contacta al administrador.',
          );
        }
        return false;
      }
      if (mounted && version == _version) setState(() => _error = e.toString());
      return false;
    }
  }

  Future<void> _gps() async {
    if (_gpsBusy ||
        !_visible ||
        _service?['status'] != 'active' ||
        _me == null) {
      return;
    }
    _gpsBusy = true;
    final id = _service!['id'], version = _version;
    try {
      Future<Position> read() async {
        if (!await Geolocator.isLocationServiceEnabled()) {
          throw StateError('Activa la ubicación para publicar la posición.');
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          throw StateError(
            'Se necesita permiso de ubicación durante el recorrido.',
          );
        }
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 20),
          ),
        );
      }

      final p = await (widget.locate?.call() ?? read());
      // Descartar la lectura si se pausó, salió o cerró sesión mientras esperaba GPS.
      if (!mounted ||
          !_visible ||
          version != _version ||
          _service?['id'] != id ||
          _service?['status'] != 'active') {
        return;
      }
      final position = await _api.request('PUT', '/services/$id/position', {
        'latitude': p.latitude,
        'longitude': p.longitude,
        'recorded_at': p.timestamp.toUtc().toIso8601String(),
      });
      if (mounted && version == _version) {
        setState(() {
          _service = {..._service!, 'position': position};
          _gpsError = null;
        });
      }
    } catch (e) {
      if (mounted && version == _version) {
        setState(() => _gpsError = 'No se envió ubicación: $e');
      }
    } finally {
      _gpsBusy = false;
    }
  }

  Future<String?> _reason(String title) async {
    final field = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: field,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Motivo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (field.text.trim().isNotEmpty) {
                Navigator.pop(context, field.text.trim());
              }
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    // El controlador se libera tras terminar la animación de la ruta.
    Future<void>.delayed(const Duration(milliseconds: 400), field.dispose);
    return value;
  }

  Future<void> _action(String action) async {
    if (_busy || _service == null) return;
    final id = _service!['id'];
    Map<String, dynamic> body = {};
    if (action == 'pause') {
      final reason = await _reason('Motivo de la pausa');
      if (reason == null) return;
      body = {'reason': reason};
    }
    if (!mounted) return;
    if (action == 'complete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Finalizar recorrido?'),
          content: const Text('Se detendrá la publicación de ubicación.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Finalizar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (action == 'resume') {
      final revision = _service!['revision'];
      if (!await _refresh()) return;
      if (_service?['revision'] != revision) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'El administrador cambió la ruta. Revisa el mapa antes de reanudar.',
              ),
            ),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final next = Map<String, dynamic>.from(
        await _api.request('POST', '/services/$id/$action', body) as Map,
      );
      if (!mounted) return;
      _version++;
      setState(() {
        _service = next;
        _error = null;
      });
      if (next['status'] == 'active') await _gps();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _point(Map point, String status) async {
    if (_busy) return;
    String? reason;
    if (status == 'skipped') {
      reason = await _reason('Motivo de no atención');
      if (reason == null) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await _api.request(
        'PATCH',
        '/services/${_service!['id']}/points/${point['id']}',
        {'status': status, 'reason': ?reason},
      );
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _contact() async {
    try {
      final c = _contactCache ??= MunicipalityContact.fromJson(
        Map<String, Object?>.from(
          await _api.request('GET', '/public/contact') as Map,
        ),
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ContactScreen(contact: c)),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'No se pudo cargar el contacto: $e');
    }
  }

  Future<void> _chat() async {
    final s = _service;
    if (s == null) return;
    // El GPS continúa mientras el chat está visible en primer plano.
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ConnectedChat(
          api: _api,
          serviceId: s['id'] as String,
          userId: _me!['id'] as String,
          status: s['status'] as String,
          statusLoader: () async {
            await _refresh();
            return _service?['status'] as String? ?? 'cancelled';
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _version++;
    _timer?.cancel();
    _lifecycle.dispose();
    _api.close();
    _auth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = _service, status = s?['status'];
    const labels = {
      'scheduled': 'Programado',
      'active': 'En recorrido',
      'paused': 'En pausa',
      'completed': 'Finalizado',
      'cancelled': 'Cancelado',
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi recorrido'),
        actions: [
          if (_me != null)
            IconButton(
              onPressed: _busy ? null : _logout,
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_me == null) ...[
              const Icon(Icons.local_shipping_outlined, size: 64),
              const SizedBox(height: 16),
              const Text(
                'Acceso para choferes',
                style: TextStyle(fontSize: 24),
              ),
              const Text(
                'Tu cuenta la crea el administrador. No hay registro público.',
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _auth == null || _busy ? null : _login,
                child: Text(_busy ? 'Abriendo acceso…' : 'Entrar con Keycloak'),
              ),
            ] else ...[
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primaryContainer,
                    child: Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    _me!['name'] as String,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('Chofer · cuenta activa'),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s == null
                          ? 'Sin recorrido asignado hoy'
                          : '${s['service_date']} · ${labels[status] ?? status}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: _busy ? null : _refresh,
                    tooltip: 'Actualizar',
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (s != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Wrap(
                    children: [
                      Chip(
                        label: Text(labels[status] ?? '$status'),
                        backgroundColor: switch (status) {
                          'active' => Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          'paused' => Colors.orange.shade100,
                          'completed' => Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          'cancelled' => Theme.of(
                            context,
                          ).colorScheme.errorContainer,
                          _ => Theme.of(context).colorScheme.secondaryContainer,
                        },
                      ),
                    ],
                  ),
                ),
              if (s != null) ...[
                ServiceMap(service: s, loadTiles: widget.loadTiles),
                const Text('Gris: recorrido · Verde: pendiente'),
                Text(
                  '${s['route_name'] ?? 'Ruta asignada'} · ${s['truck_label'] ?? 'Camión asignado'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (status == 'paused')
                  const Text(
                    'Ubicación pausada. No se publica el traslado de descarga.',
                  ),
                if (status == 'active')
                  const Text(
                    'Ubicación cada 60 segundos con la app en primer plano. Mantén la app abierta durante el recorrido.',
                  ),
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (status == 'scheduled')
                          FilledButton.icon(
                            onPressed: _busy ? null : () => _action('start'),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Iniciar'),
                          ),
                        if (status == 'active')
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : () => _action('pause'),
                            icon: const Icon(Icons.pause),
                            label: const Text('Pausar'),
                          ),
                        if (status == 'paused')
                          FilledButton.icon(
                            onPressed: _busy ? null : () => _action('resume'),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Reanudar'),
                          ),
                        if (status == 'active' || status == 'paused')
                          OutlinedButton(
                            onPressed: _busy ? null : () => _action('complete'),
                            child: const Text('Finalizar'),
                          ),
                        OutlinedButton.icon(
                          onPressed: _chat,
                          icon: const Icon(Icons.chat_outlined),
                          label: const Text('Mensajes'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: Text(
                    'Puntos de recolección',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                for (final point in s['points'] as List)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: switch (point['status'] as String) {
                        'attended' => Colors.green.shade100,
                        'skipped' => Theme.of(
                          context,
                        ).colorScheme.errorContainer,
                        _ => Theme.of(context).colorScheme.secondaryContainer,
                      },
                      child: Text(
                        '${point['sequence']}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                    title: Text('${point['name']}'),
                    subtitle: Text(
                      '${_pointStatusLabel(point['status'])}${point['reason'] == null ? '' : ': ${point['reason']}'}',
                    ),
                    trailing: status == 'active' && point['status'] == 'pending'
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: _busy
                                    ? null
                                    : () => _point(point as Map, 'attended'),
                                tooltip: 'Atendido',
                                icon: const Icon(Icons.check_circle_outline),
                              ),
                              IconButton(
                                onPressed: _busy
                                    ? null
                                    : () => _point(point as Map, 'skipped'),
                                tooltip: 'No atendido',
                                icon: const Icon(Icons.cancel_outlined),
                              ),
                            ],
                          )
                        : null,
                  ),
              ],
              if (_contactCache?.phone != null)
                Text('Teléfono municipal: ${_contactCache!.phone}'),
              const Divider(),
              OutlinedButton.icon(
                onPressed: _contact,
                icon: const Icon(Icons.support_agent),
                label: const Text('Contacto del administrador'),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                margin: const EdgeInsets.only(top: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            if (_gpsError != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                margin: const EdgeInsets.only(top: 4),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _gpsError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _pointStatusLabel(String? status) => switch (status) {
  'pending' => 'Pendiente',
  'attended' => 'Atendido',
  'skipped' => 'No atendido',
  _ => status ?? '',
};
