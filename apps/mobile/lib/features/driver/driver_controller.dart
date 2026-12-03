import 'package:flutter/foundation.dart';

import 'driver_models.dart';

/// Valida un motivo obligatorio de 1 a 300 caracteres (specs/02-contrato.md).
String? validateReason(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Escribe el motivo';
  if (text.length > 300) return 'Máximo 300 caracteres';
  return null;
}

/// Estado de la pantalla del chofer.
///
/// Por ahora trabaja solo con datos locales. Al integrar la API (cuando existan
/// el JWT de la tarea 2 y los servicios de la migración 021), cada acción se
/// enviará al servidor y solo cambiará el estado si la respuesta es correcta.
class DriverController extends ChangeNotifier {
  DriverController({DriverAssignment? assignment, this.isSampleData = false})
    : _assignment = assignment;

  DriverAssignment? _assignment;

  /// `true` mientras la pantalla muestra datos de ejemplo y no datos reales.
  final bool isSampleData;

  DriverAssignment? get assignment => _assignment;

  ServiceStatus? get _status => _assignment?.status;

  bool get canStart => _status == ServiceStatus.scheduled;
  bool get canPause => _status == ServiceStatus.active;
  bool get canResume => _status == ServiceStatus.paused;
  bool get canComplete =>
      _status == ServiceStatus.active || _status == ServiceStatus.paused;

  /// Atender puntos no depende de pulsar finalizar (spec 30).
  bool get canMarkPoints => canComplete;

  void start() => _transition(canStart, ServiceStatus.active);

  void pause(String reason) {
    _require(canPause);
    _requireReason(reason);
    _transition(true, ServiceStatus.paused);
  }

  void resume() => _transition(canResume, ServiceStatus.active);

  void complete() => _transition(canComplete, ServiceStatus.completed);

  void markPoint(String pointId, PointStatus status, {String? reason}) {
    _require(canMarkPoints);
    if (status == PointStatus.pending) {
      throw ArgumentError.value(status, 'status', 'Usa attended o skipped');
    }
    if (status == PointStatus.skipped) _requireReason(reason);
    final points = [
      for (final point in _assignment!.points)
        point.id == pointId
            ? point.withStatus(
                status,
                reason: status == PointStatus.skipped ? reason!.trim() : null,
              )
            : point,
    ];
    _assignment = _assignment!.copyWith(points: points);
    notifyListeners();
  }

  void _transition(bool allowed, ServiceStatus next) {
    _require(allowed);
    _assignment = _assignment!.copyWith(status: next);
    notifyListeners();
  }

  void _require(bool allowed) {
    if (!allowed) throw StateError('Acción no permitida en este estado');
  }

  void _requireReason(String? reason) {
    final error = validateReason(reason);
    if (error != null) throw ArgumentError(error);
  }
}
