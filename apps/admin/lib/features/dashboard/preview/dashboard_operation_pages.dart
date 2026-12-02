import 'package:flutter/material.dart';

import 'preview_data.dart';
import 'preview_map.dart';
import 'preview_widgets.dart';

class DashboardSchedule extends StatelessWidget {
  const DashboardSchedule({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PageHeading(
        'Programación de recorridos',
        'Prepara la jornada y las asignaciones de cada unidad.',
        action: PreviewAction(
          'Programar recorrido',
          onPressed: () => previewForm(context, 'Programar recorrido', const [
            ('Fecha', '02/12/2026'),
            ('Ruta', 'Centro Norte'),
            ('Camión', 'Unidad 01'),
            ('Chofer', 'Carlos Pérez'),
          ], saveLabel: 'Crear programación'),
        ),
      ),
      PreviewCard(
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 16,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jornada de ejemplo',
                  style: TextStyle(fontSize: 12, color: AdminColors.muted),
                ),
                SizedBox(height: 6),
                Text(
                  'Miércoles, 2 de diciembre',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const PreviewAction(
              'Cambiar fecha',
              icon: Icons.calendar_today_outlined,
              outlined: true,
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      PreviewCard(
        title: 'Asignaciones del día',
        subtitle: '4 recorridos de ejemplo · Sin guardar en el sistema',
        padding: 16,
        child: PreviewTable(
          columns: const [
            'Inicio',
            'Ruta',
            'Camión',
            'Chofer',
            'Estado',
            'Acciones',
          ],
          rows: [
            for (final trip in previewTrips)
              [
                Text(trip.time),
                Text(
                  trip.route,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(trip.truck),
                Text(trip.driver),
                StatusTag(trip.status, tone: tripTone(trip.status)),
                IconButton(
                  tooltip: 'Editar asignación ${trip.code}',
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () =>
                      previewForm(context, 'Detalle de asignación', [
                        ('Ruta', trip.route),
                        ('Camión', trip.truck),
                        ('Chofer', trip.driver),
                      ], saveLabel: 'Actualizar asignación'),
                ),
              ],
          ],
        ),
      ),
      const SizedBox(height: 20),
      const PreviewCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: AdminColors.green),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Cada recorrido tendrá una ruta, un camión y un chofer. La validación de conflictos y la programación están pendientes de integrar.',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class DashboardMonitoring extends StatefulWidget {
  const DashboardMonitoring({super.key, required this.loadTiles});
  final bool loadTiles;
  @override
  State<DashboardMonitoring> createState() => _DashboardMonitoringState();
}

class _DashboardMonitoringState extends State<DashboardMonitoring> {
  PreviewTrip _selected = previewTrips.first;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageHeading(
        'Monitoreo de recorridos',
        'Consulta el avance y las incidencias de la operación.',
      ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final trip in previewTrips)
            ChoiceChip(
              label: Text('${trip.code} · ${trip.route}'),
              selected: trip == _selected,
              onSelected: (_) => setState(() => _selected = trip),
            ),
        ],
      ),
      const SizedBox(height: 20),
      TwoColumns(
        first: PreviewCard(
          title: 'Ubicación de ejemplo',
          subtitle: 'Sin GPS en vivo · Trazado ilustrativo en CDMX',
          child: Column(
            children: [
              PreviewMap(
                trip: _selected,
                loadTiles: widget.loadTiles,
                height: 450,
              ),
              const MapLegend(),
            ],
          ),
        ),
        second: PreviewCard(
          title: 'Detalle del recorrido',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: StatusTag(
                  _selected.status,
                  tone: tripTone(_selected.status),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _selected.route,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              _Detail('Camión', _selected.truck, Icons.local_shipping_outlined),
              _Detail('Chofer', _selected.driver, Icons.person_outline),
              _Detail(
                'Inicio programado',
                _selected.time,
                Icons.schedule_outlined,
              ),
              const SizedBox(height: 12),
              Text(
                'Avance de ejemplo · ${(_selected.progress * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _selected.progress,
                  minHeight: 8,
                  color: AdminColors.green,
                  backgroundColor: AdminColors.mint,
                ),
              ),
              const SizedBox(height: 24),
              PreviewAction(
                _selected.status == 'En pausa'
                    ? 'Reanudar recorrido'
                    : 'Pausar recorrido',
                icon: Icons.pause_circle_outline,
                outlined: true,
              ),
              const SizedBox(height: 10),
              const PreviewAction(
                'Ajustar trazado',
                icon: Icons.edit_road_outlined,
                outlined: true,
              ),
              const SizedBox(height: 10),
              const PreviewAction(
                'Contactar al chofer',
                icon: Icons.chat_bubble_outline,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),
      const PreviewCard(
        title: 'Incidencia de ejemplo',
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: AdminColors.amber),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Unidad 03 en pausa por descarga. En el sistema real se conservará la última ubicación de recolección hasta reanudar el recorrido.',
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.title, this.value, this.icon);
  final String title, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      children: [
        Icon(icon, size: 20, color: AdminColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: AdminColors.muted),
              ),
              const SizedBox(height: 4),
              Text(value),
            ],
          ),
        ),
      ],
    ),
  );
}

class DashboardNotices extends StatelessWidget {
  const DashboardNotices({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PageHeading(
        'Avisos a la ciudadanía',
        'Información del servicio que aparecerá en la aplicación móvil.',
        action: PreviewAction(
          'Crear aviso',
          onPressed: () => previewForm(context, 'Nuevo aviso', const [
            ('Ruta destinataria', 'Centro Norte'),
            ('Mensaje del aviso', ''),
          ], saveLabel: 'Publicar aviso'),
        ),
      ),
      for (final notice in previewNotices)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: PreviewCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusTag(
                      notice.$5,
                      tone: notice.$5 == 'Borrador'
                          ? TagTone.neutral
                          : TagTone.green,
                    ),
                    Text(
                      '${notice.$2} · ${notice.$4}',
                      style: const TextStyle(
                        color: AdminColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  notice.$1,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  notice.$3,
                  style: const TextStyle(color: AdminColors.muted),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => previewForm(context, 'Editar aviso', [
                    ('Mensaje del aviso', notice.$3),
                  ]),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Editar aviso'),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class DashboardSettings extends StatelessWidget {
  const DashboardSettings({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageHeading(
        'Configuración del municipio',
        'Datos generales y contactos para la ciudadanía.',
      ),
      TwoColumns(
        firstFlex: 1,
        first: const PreviewCard(
          title: 'Información general',
          subtitle: 'Datos ficticios para visualizar el formulario',
          child: Column(
            children: [
              _SettingField('Nombre del municipio', 'Municipio de ejemplo'),
              _SettingField('Zona horaria', 'America/Mexico_City'),
              _SettingField('Nombre del servicio', 'Recolección de residuos'),
            ],
          ),
        ),
        second: const PreviewCard(
          title: 'Contacto ciudadano',
          subtitle: 'No se enviarán mensajes ni llamadas desde esta vista',
          child: Column(
            children: [
              _SettingField('Correo electrónico', 'contacto@example.com'),
              _SettingField('Teléfono', '+52 000 000 0000'),
              _SettingField('WhatsApp', '+52 000 000 0000'),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      const Align(
        alignment: Alignment.centerRight,
        child: PreviewAction(
          'Guardar configuración',
          icon: Icons.save_outlined,
        ),
      ),
    ],
  );
}

class _SettingField extends StatelessWidget {
  const _SettingField(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
    ),
  );
}
