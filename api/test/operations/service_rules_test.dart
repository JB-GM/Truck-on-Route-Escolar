import 'package:test/test.dart';
import 'package:truck_on_route_api/src/modules/operations/service_rules.dart';

Matcher _ruleError(int statusCode, String code) => throwsA(
  isA<ServiceRuleException>()
      .having((e) => e.statusCode, 'statusCode', statusCode)
      .having((e) => e.code, 'code', code),
);

void main() {
  final now = DateTime.utc(2026, 12, 3, 15);

  group('transiciones', () {
    test('las transiciones válidas cambian el estado', () {
      final cases = {
        (ServiceStatus.scheduled, ServiceAction.start): ServiceStatus.active,
        (ServiceStatus.active, ServiceAction.pause): ServiceStatus.paused,
        (ServiceStatus.paused, ServiceAction.resume): ServiceStatus.active,
        (ServiceStatus.active, ServiceAction.complete): ServiceStatus.completed,
        (ServiceStatus.paused, ServiceAction.complete): ServiceStatus.completed,
      };
      cases.forEach((input, expected) {
        final result = applyAction(input.$1, input.$2, reason: 'Descarga');
        expect(result.status, expected, reason: '$input');
        expect(result.changed, isTrue, reason: '$input');
      });
    });

    test('repetir una acción aplicada no duplica efectos', () {
      final cases = [
        (ServiceStatus.active, ServiceAction.start),
        (ServiceStatus.paused, ServiceAction.pause),
        (ServiceStatus.active, ServiceAction.resume),
        (ServiceStatus.completed, ServiceAction.complete),
      ];
      for (final (status, action) in cases) {
        final result = applyAction(status, action, reason: 'Descarga');
        expect(result.status, status);
        expect(result.changed, isFalse);
      }
    });

    test('las demás transiciones son conflicto 409', () {
      final cases = [
        (ServiceStatus.scheduled, ServiceAction.pause),
        (ServiceStatus.scheduled, ServiceAction.resume),
        (ServiceStatus.scheduled, ServiceAction.complete),
        (ServiceStatus.paused, ServiceAction.start),
        (ServiceStatus.completed, ServiceAction.start),
        (ServiceStatus.completed, ServiceAction.resume),
        (ServiceStatus.cancelled, ServiceAction.start),
        (ServiceStatus.cancelled, ServiceAction.complete),
      ];
      for (final (status, action) in cases) {
        expect(
          () => applyAction(status, action, reason: 'Descarga'),
          _ruleError(409, 'conflict'),
          reason: '$status $action',
        );
      }
    });

    test('pausar exige motivo de 1 a 300 caracteres', () {
      expect(
        () => applyAction(ServiceStatus.active, ServiceAction.pause),
        _ruleError(400, 'validation_error'),
      );
      expect(
        () => applyAction(
          ServiceStatus.active,
          ServiceAction.pause,
          reason: 'a' * 301,
        ),
        _ruleError(400, 'validation_error'),
      );
    });

    test('convierte el estado del contrato', () {
      expect(ServiceStatus.parse('paused'), ServiceStatus.paused);
      expect(() => ServiceStatus.parse('running'), throwsArgumentError);
    });
  });

  group('posición GPS', () {
    void validate({
      ServiceStatus status = ServiceStatus.active,
      double latitude = 19.4,
      double longitude = -99.1,
      DateTime? recordedAt,
      DateTime? lastRecordedAt,
    }) => validatePosition(
      status: status,
      latitude: latitude,
      longitude: longitude,
      recordedAt: recordedAt ?? now,
      now: now,
      lastRecordedAt: lastRecordedAt,
    );

    test('acepta una posición válida durante el recorrido', () {
      expect(
        () =>
            validate(lastRecordedAt: now.subtract(const Duration(minutes: 1))),
        returnsNormally,
      );
    });

    test('durante la pausa se rechaza con 409', () {
      expect(
        () => validate(status: ServiceStatus.paused),
        _ruleError(409, 'conflict'),
      );
    });

    test('fuera del recorrido activo se rechaza con 409', () {
      for (final status in [
        ServiceStatus.scheduled,
        ServiceStatus.completed,
        ServiceStatus.cancelled,
      ]) {
        expect(() => validate(status: status), _ruleError(409, 'conflict'));
      }
    });

    test('coordenadas incorrectas se rechazan con 400', () {
      expect(() => validate(latitude: 91), _ruleError(400, 'validation_error'));
      expect(
        () => validate(longitude: -181),
        _ruleError(400, 'validation_error'),
      );
      expect(
        () => validate(latitude: double.nan),
        _ruleError(400, 'validation_error'),
      );
    });

    test('más de 2 minutos en el futuro se rechaza con 400', () {
      expect(
        () => validate(recordedAt: now.add(const Duration(minutes: 2))),
        returnsNormally,
      );
      expect(
        () => validate(recordedAt: now.add(const Duration(minutes: 3))),
        _ruleError(400, 'validation_error'),
      );
    });

    test('anterior o igual a la última guardada se rechaza con 409', () {
      expect(() => validate(lastRecordedAt: now), _ruleError(409, 'conflict'));
      expect(
        () => validate(lastRecordedAt: now.add(const Duration(seconds: 1))),
        _ruleError(409, 'conflict'),
      );
    });
  });

  group('puntos del servicio', () {
    test('atendido no lleva motivo', () {
      expect(validatePointUpdate(PointStatus.attended, null), isNull);
      expect(
        () => validatePointUpdate(PointStatus.attended, 'Algo'),
        _ruleError(400, 'validation_error'),
      );
    });

    test('omitido requiere motivo', () {
      expect(
        validatePointUpdate(PointStatus.skipped, '  Calle cerrada '),
        'Calle cerrada',
      );
      expect(
        () => validatePointUpdate(PointStatus.skipped, ' '),
        _ruleError(400, 'validation_error'),
      );
    });

    test('pending no es un cambio válido', () {
      expect(
        () => validatePointUpdate(PointStatus.pending, null),
        _ruleError(400, 'validation_error'),
      );
    });
  });

  test('el error usa el formato del contrato', () {
    const error = ServiceRuleException.conflict('Mensaje');
    expect(error.toJson(), {
      'error': {'code': 'conflict', 'message': 'Mensaje'},
    });
  });
}
