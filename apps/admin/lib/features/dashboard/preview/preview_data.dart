import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

enum DashboardSection {
  overview('Resumen', Icons.space_dashboard_outlined),
  routes('Rutas', Icons.route_outlined),
  trucks('Camiones', Icons.local_shipping_outlined),
  drivers('Choferes', Icons.badge_outlined),
  schedule('Programación', Icons.calendar_month_outlined),
  monitoring('Monitoreo', Icons.map_outlined),
  messages('Mensajes', Icons.forum_outlined),
  notices('Avisos', Icons.campaign_outlined),
  settings('Configuración', Icons.settings_outlined);

  const DashboardSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class PreviewTrip {
  const PreviewTrip(
    this.code,
    this.route,
    this.truck,
    this.driver,
    this.time,
    this.status,
    this.progress,
    this.path,
  );

  final String code, route, truck, driver, time, status;
  final double progress;
  final List<LatLng> path;
}

// Datos ficticios de presentación. No son DTO ni respuestas de la API.
const previewTrips = [
  PreviewTrip(
    'R-01',
    'Centro Norte',
    'Unidad 01',
    'Carlos Pérez',
    '07:00',
    'En recorrido',
    .62,
    [
      LatLng(19.442, -99.144),
      LatLng(19.442, -99.136),
      LatLng(19.436, -99.136),
      LatLng(19.436, -99.128),
      LatLng(19.431, -99.128),
    ],
  ),
  PreviewTrip(
    'R-02',
    'Las Flores',
    'Unidad 02',
    'Ana López',
    '07:30',
    'En recorrido',
    .35,
    [
      LatLng(19.428, -99.145),
      LatLng(19.428, -99.138),
      LatLng(19.422, -99.138),
      LatLng(19.422, -99.131),
      LatLng(19.416, -99.131),
    ],
  ),
  PreviewTrip(
    'R-03',
    'Zona Industrial',
    'Unidad 03',
    'Luis García',
    '08:00',
    'En pausa',
    .50,
    [
      LatLng(19.451, -99.133),
      LatLng(19.451, -99.125),
      LatLng(19.446, -99.125),
      LatLng(19.446, -99.118),
      LatLng(19.440, -99.118),
    ],
  ),
  PreviewTrip(
    'R-04',
    'La Ribera',
    'Unidad 04',
    'Marta Ruiz',
    '11:00',
    'Programado',
    0,
    [
      LatLng(19.424, -99.120),
      LatLng(19.424, -99.113),
      LatLng(19.418, -99.113),
      LatLng(19.418, -99.107),
      LatLng(19.413, -99.107),
    ],
  ),
];

const previewNotices = [
  (
    'Pausa temporal de recolección',
    'Zona Industrial',
    'El servicio está en pausa por descarga de la unidad.',
    '09:35',
    'Publicado',
  ),
  (
    'Inicio de recorrido',
    'Centro Norte',
    'El camión ha iniciado su recorrido de recolección.',
    '07:00',
    'Publicado',
  ),
  (
    'Cambio de horario',
    'La Ribera',
    'La recolección está programada a partir de las 11:00.',
    'Ayer',
    'Borrador',
  ),
];

String previewInitials(String name) =>
    name.split(' ').take(2).map((word) => word[0]).join();
