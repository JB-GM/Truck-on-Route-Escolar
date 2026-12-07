import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'drivers_api.dart';
import 'drivers_controller.dart';

final _usernamePattern = RegExp(r'^[a-zA-Z0-9._-]{3,50}$');

/// Gestión de choferes del administrador (spec 20, entrega 4).
///
/// Lista, alta con contraseña temporal mostrada una sola vez, edición de
/// nombre/teléfono y desactivación con confirmación. Todo pasa por la API;
/// la web no crea cuentas por su cuenta ni guarda contraseñas.
class DriversScreen extends StatefulWidget {
  const DriversScreen({super.key, required this.api, this.onChanged});
  final VoidCallback? onChanged;

  final DriversApi api;

  @override
  State<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends State<DriversScreen> {
  late final DriversListController _controller = DriversListController(
    widget.api,
  )..load();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _snack(String text) =>
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _create() async {
    final created = await showDialog<CreatedDriver>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DriverFormDialog(controller: _controller),
    );
    if (created == null || !mounted) return;
    widget.onChanged?.call();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TemporaryPasswordDialog(created: created),
    );
  }

  Future<void> _detail(Driver driver) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _DriverDetailDialog(
        driver: driver,
        onEdit: () async {
          Navigator.pop(context);
          await _edit(driver);
        },
        onResetPassword: () async {
          Navigator.pop(context);
          await _resetPassword(driver);
        },
      ),
    );
  }

  Future<void> _edit(Driver driver) async {
    final updated = await showDialog<Driver>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _DriverFormDialog(controller: _controller, driver: driver),
    );
    if (!mounted) return;
    if (updated != null) {
      widget.onChanged?.call();
      _snack('Datos de ${updated.name} actualizados.');
    }
  }

  Future<void> _resetPassword(Driver driver) async {
    final String password;
    try {
      password = await _controller.resetPassword(driver.id);
    } on DriversApiException catch (e) {
      if (mounted) _snack(e.message);
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TemporaryPasswordDialog(
        created: CreatedDriver(driver, password),
        isReset: true,
      ),
    );
  }

  Future<void> _setActive(Driver driver, bool active) async {
    if (!active) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('¿Desactivar a ${driver.name}?'),
          content: const Text(
            'El chofer perderá el acceso operativo al sistema de inmediato, '
            'aunque tenga una sesión abierta. Su cuenta queda deshabilitada '
            'y podrás reactivarla después.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Desactivar'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    try {
      await _controller.update(driver.id, active: active);
      if (!mounted) return;
      widget.onChanged?.call();
      _snack(
        active
            ? '${driver.name} fue reactivado.'
            : '${driver.name} fue desactivado.',
      );
    } on DriversApiException catch (e) {
      _snack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final drivers = _controller.drivers;
      // Va dentro del scroll del panel: sin Expanded ni ListView.
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Choferes',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: _controller.loading ? null : _controller.load,
                icon: const Icon(Icons.refresh),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _create,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Nuevo chofer'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Las cuentas de chofer solo las crea el administrador. Al '
            'crearlas se genera una contraseña temporal que se muestra una '
            'sola vez.',
          ),
          const SizedBox(height: 16),
          if (_controller.error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: Text(_controller.error!),
                trailing: TextButton(
                  onPressed: _controller.load,
                  child: const Text('Reintentar'),
                ),
              ),
            ),
          if (_controller.loading && drivers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (drivers.isEmpty && _controller.error == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Aún no hay choferes registrados.')),
            )
          else if (drivers.isNotEmpty)
            Card(
              child: Column(
                children: [
                  for (final driver in drivers) ...[
                    if (driver != drivers.first) const Divider(height: 1),
                    _DriverTile(
                      driver: driver,
                      onTap: () => _detail(driver),
                      onEdit: () => _edit(driver),
                      onToggle: () => _setActive(driver, !driver.active),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _DriverTile extends StatelessWidget {
  const _DriverTile({
    required this.driver,
    required this.onTap,
    required this.onEdit,
    required this.onToggle,
  });

  final Driver driver;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) => ListTile(
    leading: CircleAvatar(child: Text(_initials(driver.name))),
    title: Text(driver.name),
    subtitle: Text(driver.phone),
    onTap: onTap,
    trailing: Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Chip(label: Text(driver.active ? 'Activo' : 'Inactivo')),
        IconButton(
          tooltip: 'Editar',
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
        ),
        TextButton(
          onPressed: onToggle,
          child: Text(driver.active ? 'Desactivar' : 'Reactivar'),
        ),
      ],
    ),
  );
}

/// Muestra todos los datos del chofer. El administrador puede editar
/// o generar una nueva contraseña desde aquí.
class _DriverDetailDialog extends StatelessWidget {
  const _DriverDetailDialog({
    required this.driver,
    required this.onEdit,
    required this.onResetPassword,
  });

  final Driver driver;
  final VoidCallback onEdit;
  final VoidCallback onResetPassword;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          CircleAvatar(
            child: Text(
              driver.name
                  .trim()
                  .split(RegExp(r'\s+'))
                  .take(2)
                  .map((p) => p.isEmpty ? '' : p[0])
                  .join()
                  .toUpperCase(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(driver.name)),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DetailRow(
              label: 'Usuario',
              value: driver.username.isEmpty ? '—' : driver.username,
            ),
            const Divider(height: 24),
            _DetailRow(label: 'Nombre', value: driver.name),
            const SizedBox(height: 8),
            _DetailRow(label: 'Teléfono', value: driver.phone),
            const SizedBox(height: 8),
            _DetailRow(
              label: 'Estado',
              value: driver.active ? 'Activo' : 'Inactivo',
              valueColor: driver.active
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
            const Divider(height: 24),
            const Text(
              'Las contraseñas las gestiona el administrador. Usa el botón '
              '"Cambiar contraseña" para generar una nueva y entregarla al chofer.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        OutlinedButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar datos'),
        ),
        FilledButton.icon(
          onPressed: onResetPassword,
          icon: const Icon(Icons.lock_reset),
          label: const Text('Cambiar contraseña'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 90,
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
      Expanded(
        child: SelectableText(value, style: TextStyle(color: valueColor)),
      ),
    ],
  );
}

/// Alta (sin [driver]) o edición de nombre y teléfono.
class _DriverFormDialog extends StatefulWidget {
  const _DriverFormDialog({required this.controller, this.driver});

  final DriversListController controller;
  final Driver? driver;

  @override
  State<_DriverFormDialog> createState() => _DriverFormDialogState();
}

class _DriverFormDialogState extends State<_DriverFormDialog> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  late final _name = TextEditingController(text: widget.driver?.name);
  late final _phone = TextEditingController(text: widget.driver?.phone);
  bool _saving = false;
  String? _error;

  bool get _isNew => widget.driver == null;

  @override
  void dispose() {
    _username.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final name = _name.text.trim();
      final phone = _phone.text.trim();
      final Object result;
      if (_isNew) {
        result = await widget.controller.create(
          username: _username.text.trim(),
          name: name,
          phone: phone,
        );
      } else {
        final current = widget.driver!;
        if (name == current.name && phone == current.phone) {
          Navigator.pop(context);
          return;
        }
        result = await widget.controller.update(
          current.id,
          name: name == current.name ? null : name,
          phone: phone == current.phone ? null : phone,
        );
      }
      if (mounted) Navigator.pop(context, result);
    } on DriversApiException catch (e) {
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  String? _required(String? value, String field, int max) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe $field.';
    if (text.length > max) return 'Máximo $max caracteres.';
    return null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(_isNew ? 'Nuevo chofer' : 'Editar chofer'),
    content: SizedBox(
      width: 380,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isNew)
              TextFormField(
                controller: _username,
                decoration: const InputDecoration(
                  labelText: 'Nombre de usuario',
                  helperText: 'Letras, números, punto, guion o guion bajo',
                ),
                validator: (value) =>
                    _usernamePattern.hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Entre 3 y 50 caracteres: letras, números, . _ -',
              ),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
              validator: (value) => _required(value, 'el nombre', 100),
            ),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Teléfono'),
              keyboardType: TextInputType.phone,
              validator: (value) => _required(value, 'el teléfono', 30),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Guardando…' : (_isNew ? 'Crear' : 'Guardar')),
      ),
    ],
  );
}

/// Muestra la contraseña temporal una sola vez. Al cerrar se descarta.
class TemporaryPasswordDialog extends StatelessWidget {
  const TemporaryPasswordDialog({
    super.key,
    required this.created,
    this.isReset = false,
  });

  final CreatedDriver created;
  final bool isReset;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      isReset
          ? 'Nueva contraseña para ${created.driver.name}'
          : 'Chofer ${created.driver.name} creado',
    ),
    content: SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Entrega esta contraseña temporal al chofer. Se muestra una sola '
            'vez y no se guarda: al cerrar esta ventana no podrás volver a '
            'verla. Keycloak le pedirá cambiarla en su primer ingreso.',
          ),
          const SizedBox(height: 16),
          SelectableText(
            created.temporaryPassword,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton.icon(
        onPressed: () =>
            Clipboard.setData(ClipboardData(text: created.temporaryPassword)),
        icon: const Icon(Icons.copy),
        label: const Text('Copiar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Listo, ya la entregué'),
      ),
    ],
  );
}
