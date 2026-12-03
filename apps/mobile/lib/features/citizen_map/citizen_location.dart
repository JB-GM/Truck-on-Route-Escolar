import 'package:geolocator/geolocator.dart';

/// Resultado de pedir la ubicación del ciudadano.
enum LocationOutcome {
  /// Hay coordenadas válidas.
  found,

  /// El ciudadano rechazó el permiso (puede volver a pedirse a petición suya).
  denied,

  /// Permiso bloqueado: no se abre Ajustes ni se insiste (spec 40).
  blocked,

  /// GPS apagado en el dispositivo.
  serviceDisabled,

  /// Falló o tardó demasiado la lectura.
  unavailable,
}

class CitizenLocation {
  const CitizenLocation(this.outcome, {this.latitude, this.longitude});

  final LocationOutcome outcome;
  final double? latitude;
  final double? longitude;
}

/// Pide la ubicación una vez. Se inyecta en la pantalla para probarla.
typedef LocationProvider = Future<CitizenLocation> Function();

/// Ubicación actual con geolocator. Solo se usa en memoria para pedir la ruta
/// más cercana; no se guarda ni se envía a otro lugar.
Future<CitizenLocation> currentCitizenLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const CitizenLocation(LocationOutcome.serviceDisabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
        return const CitizenLocation(LocationOutcome.denied);
      case LocationPermission.deniedForever:
        return const CitizenLocation(LocationOutcome.blocked);
      case LocationPermission.whileInUse:
      case LocationPermission.always:
      case LocationPermission.unableToDetermine:
        break;
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return CitizenLocation(
      LocationOutcome.found,
      latitude: position.latitude,
      longitude: position.longitude,
    );
  } on Exception {
    return const CitizenLocation(LocationOutcome.unavailable);
  }
}
