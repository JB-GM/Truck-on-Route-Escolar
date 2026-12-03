import 'package:flutter/foundation.dart';

import '../catalog/routes/admin_route.dart';
import '../catalog/routes/demo_route_catalog.dart';
import '../catalog/trucks/demo_truck_catalog.dart';
import '../catalog/trucks/truck.dart';

/// Opciones ficticias de presentación; no son cuentas ni DTO de identidad.
class DemoDriverOption {
  const DemoDriverOption(this.id, this.name, {this.active = true});
  final String id;
  final String name;
  final bool active;
}

const demoDriverOptions = [
  DemoDriverOption('demo-driver-01', 'Chofer de ejemplo 01'),
  DemoDriverOption('demo-driver-02', 'Chofer de ejemplo 02'),
  DemoDriverOption(
    'demo-driver-03',
    'Chofer de ejemplo 03 (inactivo)',
    active: false,
  ),
];

enum DemoServiceStatus {
  scheduled('Programado'),
  active('En recorrido'),
  paused('En pausa'),
  completed('Finalizado'),
  cancelled('Cancelado');

  const DemoServiceStatus(this.label);
  final String label;
}

String serviceDateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime? parseServiceDate(String value) {
  final text = value.trim();
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final year = int.parse(text.substring(0, 4));
  if (year < 1) return null;
  final date = DateTime(
    year,
    int.parse(text.substring(5, 7)),
    int.parse(text.substring(8, 10)),
  );
  return serviceDateText(date) == text ? date : null;
}

/// Instantánea local de demostración; no serializa ni sustituye al DTO Service.
@immutable
class DemoScheduledService {
  const DemoScheduledService({
    required this.id,
    required this.date,
    required this.route,
    required this.truck,
    required this.driver,
    this.status = DemoServiceStatus.scheduled,
  });
  final String id;
  final String date;
  final AdminRoute route;
  final Truck truck;
  final DemoDriverOption driver;
  final DemoServiceStatus status;
}

class DemoSchedule extends ChangeNotifier {
  DemoSchedule({
    required this.routes,
    required this.trucks,
    List<DemoDriverOption> drivers = demoDriverOptions,
    List<DemoScheduledService> initialServices = const [],
  }) : drivers = List.unmodifiable(drivers),
       _services = [...initialServices];

  final DemoRouteCatalog routes;
  final DemoTruckCatalog trucks;
  final List<DemoDriverOption> drivers;
  final List<DemoScheduledService> _services;
  int _nextId = 1;
  String _selectedDate = serviceDateText(DateTime.now());
  String get selectedDate => _selectedDate;

  /// Jornada visible; se conserva al navegar junto con los datos locales.
  void selectDate(String value) {
    final date = parseServiceDate(value);
    if (date == null) throw const FormatException('Fecha inválida.');
    final normalized = serviceDateText(date);
    if (_selectedDate == normalized) return;
    _selectedDate = normalized;
    notifyListeners();
  }

  List<DemoScheduledService> get services => List.unmodifiable(_services);

  List<DemoScheduledService> onDate(String date) =>
      services.where((service) => service.date == date).toList();

  DemoScheduledService save({
    String? id,
    required String date,
    required String routeId,
    required String truckId,
    required String driverId,
  }) {
    final parsed = parseServiceDate(date);
    if (parsed == null) {
      throw const FormatException('Escribe una fecha válida: YYYY-MM-DD.');
    }
    final normalizedDate = serviceDateText(parsed);
    final existing = id == null ? null : _find(id);
    if (existing != null && existing.status != DemoServiceStatus.scheduled) {
      throw StateError('Solo puedes editar recorridos programados.');
    }
    if (existing != null && existing.route.id != routeId) {
      throw StateError('La ruta de un recorrido programado no se cambia.');
    }
    final selectedRoutes = routes.routes.where(
      (route) => route.id == routeId && route.active,
    );
    final selectedTrucks = trucks.trucks.where(
      (truck) => truck.id == truckId && truck.active,
    );
    final selectedDrivers = drivers.where(
      (driver) => driver.id == driverId && driver.active,
    );
    if (selectedRoutes.isEmpty ||
        selectedTrucks.isEmpty ||
        selectedDrivers.isEmpty) {
      throw StateError('Selecciona una ruta, un camión y un chofer activos.');
    }
    for (final other in _services) {
      if (other.id == id || other.status == DemoServiceStatus.cancelled) {
        continue;
      }
      final busy =
          other.status == DemoServiceStatus.active ||
          other.status == DemoServiceStatus.paused;
      if (other.date != normalizedDate && !busy) continue;
      final resource = other.route.id == routeId
          ? 'ruta'
          : other.truck.id == truckId
          ? 'camión'
          : other.driver.id == driverId
          ? 'chofer'
          : null;
      if (resource != null) {
        throw StateError(
          busy && other.date != normalizedDate
              ? 'El recurso ($resource) tiene un recorrido en ejecución de otro día.'
              : 'El recurso ($resource) ya está asignado ese día.',
        );
      }
    }
    String newId() {
      String candidate;
      do {
        candidate =
            '00000000-0000-4000-8003-${(_nextId++).toString().padLeft(12, '0')}';
      } while (_services.any((service) => service.id == candidate));
      return candidate;
    }

    final service = DemoScheduledService(
      id: existing?.id ?? newId(),
      date: normalizedDate,
      // AdminRoute y sus listas son inmutables; editar catálogo crea otro objeto.
      route: existing?.route ?? selectedRoutes.single,
      truck: selectedTrucks.single,
      driver: selectedDrivers.single,
    );
    if (existing == null) {
      _services.add(service);
    } else {
      _services[_services.indexOf(existing)] = service;
    }
    notifyListeners();
    return service;
  }

  void cancel(String id) {
    final service = _find(id);
    if (service.status != DemoServiceStatus.scheduled) {
      throw StateError(
        'Solo puedes cancelar recorridos programados en esta demostración.',
      );
    }
    _services[_services.indexOf(service)] = DemoScheduledService(
      id: service.id,
      date: service.date,
      route: service.route,
      truck: service.truck,
      driver: service.driver,
      status: DemoServiceStatus.cancelled,
    );
    notifyListeners();
  }

  DemoScheduledService _find(String id) => _services.firstWhere(
    (service) => service.id == id,
    orElse: () => throw StateError('Recorrido no encontrado.'),
  );
}
