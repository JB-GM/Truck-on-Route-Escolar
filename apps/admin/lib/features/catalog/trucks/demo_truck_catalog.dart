import 'package:flutter/foundation.dart';

import 'truck.dart';

/// Datos ficticios en memoria. No representa una sesión ni una API autenticada.
class DemoTruckCatalog extends ChangeNotifier {
  DemoTruckCatalog({bool includeExamples = true}) {
    if (includeExamples) {
      save(label: 'Unidad de ejemplo 01', plate: 'DEMO-001', active: true);
      save(label: 'Unidad de ejemplo 02', plate: 'DEMO-002', active: false);
    }
  }

  final List<Truck> _trucks = [];
  int _nextId = 1;

  List<Truck> get trucks => List.unmodifiable(_trucks);

  String? validateLabel(String? value) {
    final label = value?.trim() ?? '';
    if (label.isEmpty) return 'Escribe el nombre del camión.';
    if (label.length > 60) return 'Usa un máximo de 60 caracteres.';
    return null;
  }

  String? validatePlate(String? value, {String? excludingId}) {
    final plate = value?.trim().toUpperCase() ?? '';
    if (plate.isEmpty) return 'Escribe la matrícula.';
    if (plate.length > 20) return 'Usa un máximo de 20 caracteres.';
    if (_trucks.any(
      (truck) => truck.id != excludingId && truck.plate == plate,
    )) {
      return 'Ya existe un camión con esa matrícula.';
    }
    return null;
  }

  void save({
    String? id,
    required String label,
    required String plate,
    required bool active,
  }) {
    final error = validateLabel(label) ?? validatePlate(plate, excludingId: id);
    if (error != null) throw ArgumentError(error);
    final index = id == null
        ? -1
        : _trucks.indexWhere((truck) => truck.id == id);
    if (id != null && index == -1) throw StateError('Camión no encontrado.');
    final truck = Truck(
      id:
          id ??
          '00000000-0000-4000-8000-${(_nextId++).toString().padLeft(12, '0')}',
      label: label.trim(),
      plate: plate.trim().toUpperCase(),
      active: active,
    );
    if (index == -1) {
      _trucks.add(truck);
    } else {
      _trucks[index] = truck;
    }
    notifyListeners();
  }
}
