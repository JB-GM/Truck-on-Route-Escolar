import 'driver_models.dart';

/// DATOS DE EJEMPLO para desarrollar la pantalla sin API (AGENTS.md).
///
/// No representan una asignación real. Se sustituyen por GET
/// /driver/assignment cuando estén listos el JWT (tarea 2) y los servicios
/// (migración 021 del administrador).
DriverAssignment sampleAssignment() => const DriverAssignment(
  serviceId: 'ejemplo-servicio',
  serviceDate: '2026-12-03',
  status: ServiceStatus.scheduled,
  points: [
    ServicePoint(
      id: 'ejemplo-punto-1',
      name: 'Punto de ejemplo 1',
      sequence: 1,
    ),
    ServicePoint(
      id: 'ejemplo-punto-2',
      name: 'Punto de ejemplo 2',
      sequence: 2,
    ),
  ],
);
