import 'package:flutter/material.dart';

import '../contact/demo_data_banner.dart';
import 'notice.dart';
import 'notices_controller.dart';

/// Lista pública de avisos. Se actualiza cada 60 segundos solo mientras la
/// pantalla está abierta y la app en primer plano; no hay notificaciones push.
class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key, required this.load, this.isDemo = false});

  final NoticesLoader load;
  final bool isDemo;

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen>
    with WidgetsBindingObserver {
  late final NoticesController _controller = NoticesController(widget.load);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.refresh();
    _controller.startAutoRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.refresh();
      _controller.startAutoRefresh();
    } else if (state == AppLifecycleState.paused) {
      _controller.stopAutoRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Avisos del servicio'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _controller.refresh,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final notices = _controller.notices;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.isDemo) const DemoDataBanner(),
              if (_controller.hasError)
                ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: const Text('No se pudieron actualizar los avisos.'),
                  trailing: TextButton(
                    onPressed: _controller.refresh,
                    child: const Text('Reintentar'),
                  ),
                ),
              if (notices.isEmpty && _controller.isLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (notices.isEmpty && !_controller.hasError)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Sin avisos por ahora.',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final notice in notices)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      Icons.campaign_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(notice.message),
                    subtitle: Text(
                      formatLocalDateTime(notice.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Se actualiza cada minuto mientras esta pantalla está abierta.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
