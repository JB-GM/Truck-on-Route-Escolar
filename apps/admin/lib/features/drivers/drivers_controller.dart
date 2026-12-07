import 'package:flutter/foundation.dart';

import 'drivers_api.dart';

/// Estado de la pantalla de choferes. La contraseña temporal no se guarda
/// aquí: se devuelve una sola vez a quien llama a [create].
class DriversListController extends ChangeNotifier {
  DriversListController(this.api);

  final DriversApi api;

  List<Driver> _drivers = const [];
  bool _loading = false;
  String? _error;
  bool _disposed = false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<Driver> get drivers => _drivers;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    _notify();
    try {
      _drivers = await api.list();
    } on DriversApiException catch (e) {
      _error = e.message;
    } finally {
      _loading = false;
      _notify();
    }
  }

  /// Lanza [DriversApiException] para que el formulario muestre el error.
  Future<CreatedDriver> create({
    required String username,
    required String name,
    required String phone,
  }) async {
    final created = await api.create(
      username: username,
      name: name,
      phone: phone,
    );
    _replace(created.driver);
    return created;
  }

  Future<Driver> update(
    String id, {
    String? name,
    String? phone,
    bool? active,
  }) async {
    final updated = await api.update(
      id,
      name: name,
      phone: phone,
      active: active,
    );
    _replace(updated);
    return updated;
  }

  /// Lanza [DriversApiException] si falla. Devuelve la contraseña nueva.
  Future<String> resetPassword(String id) => api.resetPassword(id);

  void _replace(Driver driver) {
    final index = _drivers.indexWhere((d) => d.id == driver.id);
    _drivers = [
      for (final d in _drivers) d.id == driver.id ? driver : d,
      if (index < 0) driver,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _notify();
  }
}
