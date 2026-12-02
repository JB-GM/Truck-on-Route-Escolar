import 'package:flutter/material.dart';

import 'preview_data.dart';
import 'preview_map.dart';
import 'preview_widgets.dart';

class DashboardOverview extends StatelessWidget {
  const DashboardOverview({
    super.key,
    required this.onNavigate,
    required this.loadTiles,
  });
  final ValueChanged<DashboardSection> onNavigate;
  final bool loadTiles;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PageHeading(
        'Resumen de la jornada',
        'Una vista general de las rutas, las unidades y la comunicación.',
        action: PreviewAction(
          'Ver programación',
          icon: Icons.calendar_month_outlined,
          onPressed: () => onNavigate(DashboardSection.schedule),
        ),
      ),
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 1050
              ? 4
              : constraints.maxWidth >= 560
              ? 2
              : 1;
          final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _Metric(
                'Camiones en recorrido',
                '2 de 4',
                'Unidades del ejemplo',
                Icons.local_shipping_outlined,
                width,
              ),
              _Metric(
                'Rutas programadas',
                '4',
                'Jornada ilustrativa',
                Icons.route_outlined,
                width,
              ),
              _Metric(
                'Choferes asignados',
                '4',
                'Perfiles de ejemplo',
                Icons.badge_outlined,
                width,
              ),
              _Metric(
                'Recorridos en pausa',
                '1',
                'Descarga de unidad',
                Icons.pause_circle_outline,
                width,
                amber: true,
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 24),
      TwoColumns(
        first: PreviewCard(
          title: 'Mapa de operación',
          subtitle: 'Vista de ejemplo en Ciudad de México',
          action: TextButton(
            onPressed: () => onNavigate(DashboardSection.monitoring),
            child: const Text('Abrir monitoreo →'),
          ),
          child: Column(
            children: [
              PreviewMap(trip: previewTrips.first, loadTiles: loadTiles),
              const MapLegend(),
            ],
          ),
        ),
        second: PreviewCard(
          title: 'Actividad de la jornada',
          subtitle: 'Eventos ficticios para mostrar el diseño',
          child: Column(
            children: [
              _Activity(
                Icons.pause_rounded,
                'Pausa de recolección',
                'Unidad 03 · Zona Industrial',
                '09:35',
                amber: true,
              ),
              _Activity(
                Icons.chat_bubble_outline,
                'Mensaje de un chofer',
                'Carlos Pérez · Centro Norte',
                '09:20',
              ),
              _Activity(
                Icons.route_outlined,
                'Recorrido iniciado',
                'Unidad 02 · Las Flores',
                '07:30',
              ),
              _Activity(
                Icons.check_circle_outline,
                'Asignaciones preparadas',
                '4 recorridos de ejemplo',
                '06:45',
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => onNavigate(DashboardSection.messages),
                child: const Text('Ver mensajes'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),
      PreviewCard(
        title: 'Recorridos de la jornada',
        subtitle: 'Asignaciones y estados de muestra',
        padding: 16,
        child: PreviewTable(
          columns: const ['Ruta', 'Camión', 'Chofer', 'Inicio', 'Estado'],
          rows: [
            for (final trip in previewTrips)
              [
                Text(
                  trip.route,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(trip.truck),
                Text(trip.driver),
                Text(trip.time),
                StatusTag(trip.status, tone: tripTone(trip.status)),
              ],
          ],
        ),
      ),
    ],
  );
}

class _Metric extends StatelessWidget {
  const _Metric(
    this.label,
    this.value,
    this.note,
    this.icon,
    this.width, {
    this.amber = false,
  });
  final String label, value, note;
  final IconData icon;
  final double width;
  final bool amber;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: PreviewCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AdminColors.muted,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: amber ? const Color(0xFFFFF3DF) : AdminColors.mint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: amber ? AdminColors.amber : AdminColors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(color: AdminColors.muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class _Activity extends StatelessWidget {
  const _Activity(
    this.icon,
    this.title,
    this.subtitle,
    this.time, {
    this.amber = false,
  });
  final IconData icon;
  final String title, subtitle, time;
  final bool amber;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: amber ? const Color(0xFFFFF3DF) : AdminColors.mint,
          child: Icon(
            icon,
            size: 16,
            color: amber ? AdminColors.amber : AdminColors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AdminColors.muted),
              ),
              const SizedBox(height: 4),
              Text(
                time,
                style: const TextStyle(fontSize: 11, color: AdminColors.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
