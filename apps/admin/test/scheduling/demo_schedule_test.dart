import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:truck_on_route_admin/features/catalog/routes/admin_route.dart';
import 'package:truck_on_route_admin/features/catalog/routes/demo_route_catalog.dart';
import 'package:truck_on_route_admin/features/catalog/trucks/demo_truck_catalog.dart';
import 'package:truck_on_route_admin/features/scheduling/demo_schedule.dart';

void main() {
  late DemoRouteCatalog routes;
  late DemoTruckCatalog trucks;
  late DemoSchedule schedule;
  setUp(() {
    routes = DemoRouteCatalog();
    trucks = DemoTruckCatalog(includeExamples: false);
    for (var i = 1; i <= 2; i++) {
      routes.save(
        name: 'Ruta $i',
        path: const [LatLng(19, -99), LatLng(19.001, -99)],
        points: const [CollectionPoint(name: 'Mercado', vertexIndex: 1)],
        active: true,
      );
      trucks.save(label: 'Unidad $i', plate: 'DEM-00$i', active: true);
    }
    schedule = DemoSchedule(routes: routes, trucks: trucks);
  });
  tearDown(() {
    schedule.dispose();
    routes.dispose();
    trucks.dispose();
  });

  DemoScheduledService save({
    String? id,
    String date = '2026-12-03',
    int route = 0,
    int truck = 0,
    int driver = 0,
  }) => schedule.save(
    id: id,
    date: date,
    routeId: routes.routes[route].id,
    truckId: trucks.trucks[truck].id,
    driverId: schedule.drivers[driver].id,
  );

  test('fecha estricta, bisiesto y normalización sin cambiar día', () {
    expect(parseServiceDate('2028-02-29'), isNotNull);
    for (final invalid in [
      '2026-02-29',
      '2026-04-31',
      '2026-13-01',
      '2026-00-01',
      '2026-12-00',
      '2026-1-03',
      '03/12/2026',
      '0000-01-01',
      '',
    ]) {
      expect(parseServiceDate(invalid), isNull, reason: invalid);
    }
    expect(() => save(date: '2026-02-30'), throwsFormatException);
    expect(save(date: ' 2026-12-03 ').date, '2026-12-03');
  });

  test('crear programado conserva copia al editar el catálogo', () {
    final service = save();
    final route = routes.routes.first;
    routes.save(
      id: route.id,
      name: 'Nuevo nombre',
      path: const [LatLng(20, -99), LatLng(20.001, -99)],
      points: const [CollectionPoint(name: 'Otro punto', vertexIndex: 0)],
      active: true,
    );
    expect(service.status, DemoServiceStatus.scheduled);
    expect(service.route.name, 'Ruta 1');
    expect(service.route.path.first.latitude, 19);
    expect(service.route.points.single.name, 'Mercado');
    expect(() => service.route.points.clear(), throwsUnsupportedError);
    final edited = save(
      id: service.id,
      date: '2026-12-04',
      truck: 1,
      driver: 1,
    );
    expect(edited.id, service.id);
    expect(identical(edited.route, service.route), true);
    expect(schedule.services.length, 1);
  });

  test('conflictos separados de ruta, camión y chofer no crean registros', () {
    save();
    expect(() => save(truck: 1, driver: 1), throwsStateError);
    expect(() => save(route: 1, driver: 1), throwsStateError);
    expect(() => save(route: 1, truck: 1), throwsStateError);
    expect(schedule.services.length, 1);
    expect(
      save(route: 1, truck: 1, driver: 1).status,
      DemoServiceStatus.scheduled,
    );
  });

  test('edición ignora su reserva propia y rechaza reserva de otro', () {
    final service = save();
    save(route: 1, truck: 1, driver: 1);
    expect(save(id: service.id).id, service.id);
    expect(() => save(id: service.id, truck: 1), throwsStateError);
    expect(() => save(id: service.id, route: 1), throwsStateError);
    expect(schedule.services.first.truck.id, trucks.trucks.first.id);
    expect(() => save(id: 'inexistente'), throwsStateError);
  });

  test('otro día permite recursos programados pero no active/paused', () {
    final service = save();
    expect(save(date: '2026-12-04').date, '2026-12-04');
    for (final status in [DemoServiceStatus.active, DemoServiceStatus.paused]) {
      final busy = DemoSchedule(
        routes: routes,
        trucks: trucks,
        initialServices: [
          DemoScheduledService(
            id: 'busy',
            date: service.date,
            route: service.route,
            truck: service.truck,
            driver: service.driver,
            status: status,
          ),
        ],
      );
      addTearDown(busy.dispose);
      expect(
        () => busy.save(
          date: '2026-12-05',
          routeId: routes.routes.first.id,
          truckId: trucks.trucks[1].id,
          driverId: busy.drivers[1].id,
        ),
        throwsStateError,
      );
      expect(
        () => busy.save(
          date: '2026-12-05',
          routeId: routes.routes[1].id,
          truckId: trucks.trucks.first.id,
          driverId: busy.drivers[1].id,
        ),
        throwsStateError,
      );
      expect(
        () => busy.save(
          date: '2026-12-05',
          routeId: routes.routes[1].id,
          truckId: trucks.trucks[1].id,
          driverId: busy.drivers.first.id,
        ),
        throwsStateError,
      );
    }
  });

  test('finalizado reserva el mismo día y no se edita ni cancela', () {
    final service = save();
    final finished = DemoSchedule(
      routes: routes,
      trucks: trucks,
      initialServices: [
        DemoScheduledService(
          id: 'done',
          date: service.date,
          route: service.route,
          truck: service.truck,
          driver: service.driver,
          status: DemoServiceStatus.completed,
        ),
      ],
    );
    addTearDown(finished.dispose);
    expect(
      () => finished.save(
        date: service.date,
        routeId: service.route.id,
        truckId: service.truck.id,
        driverId: service.driver.id,
      ),
      throwsStateError,
    );
    expect(
      () => finished.save(
        id: 'done',
        date: '2026-12-04',
        routeId: service.route.id,
        truckId: service.truck.id,
        driverId: service.driver.id,
      ),
      throwsStateError,
    );
    expect(() => finished.cancel('done'), throwsStateError);
  });

  test('cancelar mantiene registro y libera reserva', () {
    final service = save();
    schedule.cancel(service.id);
    final next = save();
    expect(next.id, isNot(service.id));
    expect(schedule.services.first.status, DemoServiceStatus.cancelled);
    expect(schedule.onDate('2026-12-03').length, 2);
    expect(schedule.onDate('2026-12-04'), isEmpty);
    expect(() => schedule.cancel(service.id), throwsStateError);
    expect(() => save(id: service.id), throwsStateError);
  });

  test('inactivos y recursos inexistentes se rechazan', () {
    final truck = trucks.trucks.first;
    trucks.save(
      id: truck.id,
      label: truck.label,
      plate: truck.plate,
      active: false,
    );
    expect(() => save(), throwsStateError);
    expect(() => save(truck: 1, driver: 2), throwsStateError);
    final route = routes.routes.first;
    routes.save(
      id: route.id,
      name: route.name,
      path: route.path,
      points: route.points,
      active: false,
    );
    expect(() => save(truck: 1), throwsStateError);
    expect(
      () => schedule.save(
        date: '2026-12-03',
        routeId: 'inexistente',
        truckId: trucks.trucks[1].id,
        driverId: schedule.drivers.first.id,
      ),
      throwsStateError,
    );
    expect(schedule.services, isEmpty);
  });
}
