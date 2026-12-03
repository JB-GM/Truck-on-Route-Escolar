import 'package:flutter/material.dart';

/// Umbral acordado en specs/50-comunicacion.md.
const proximityAlertMinutes = 5;

/// Decide cuándo mostrar el aviso local de cercanía al ciudadano.
///
/// Aviso dentro de la app (no push) cuando la llegada aproximada al punto
/// seleccionado es de [proximityAlertMinutes] minutos o menos, **una sola vez
/// por punto y servicio en la sesión**. La sesión dura lo que vive esta
/// instancia: crear una por ejecución de la app, no guardarla en disco.
class ProximityAlertTracker {
  final Set<String> _alerted = {};

  /// `true` solo la primera vez que el punto llega al umbral en esta sesión.
  /// `etaMinutes` null (pausa, sin GPS, posición antigua o punto atendido)
  /// nunca avisa.
  bool shouldAlert({
    required String serviceId,
    required String pointId,
    required int? etaMinutes,
  }) {
    if (etaMinutes == null || etaMinutes > proximityAlertMinutes) {
      return false;
    }
    return _alerted.add(_key(serviceId, pointId));
  }

  bool wasAlerted({required String serviceId, required String pointId}) =>
      _alerted.contains(_key(serviceId, pointId));

  String _key(String serviceId, String pointId) => '$serviceId/$pointId';
}

/// Texto del aviso. La llegada siempre se presenta como aproximada.
String proximityAlertMessage({
  required String pointName,
  required int minutes,
}) => minutes <= 0
    ? 'El camión está por llegar a $pointName (aproximado).'
    : 'El camión llegará a $pointName en unos $minutes min (aproximado).';

/// Muestra el aviso local de cercanía con un `SnackBar`.
void showProximityAlert(
  BuildContext context, {
  required String pointName,
  required int minutes,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(
          proximityAlertMessage(pointName: pointName, minutes: minutes),
        ),
      ),
    );
}
