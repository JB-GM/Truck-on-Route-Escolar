import 'package:postgres/postgres.dart';

typedef WithConnection = Future<T> Function<T>(
  Future<T> Function(Connection) action,
);

/// Escrituras de catálogo, asignaciones y operación comparten esta transacción.
/// El bloqueo se libera con commit/rollback. Adecuado para los 10 camiones del MVP.
class Database {
  Database(this._withConnection);
  final WithConnection _withConnection;
  static const writeLock = 7301004;
  Future<T> read<T>(Future<T> Function(Session) action) =>
      _withConnection(action);
  Future<T> write<T>(Future<T> Function(Session) action) => _withConnection(
    (connection) => connection.runTx((tx) async {
      await tx.execute('SELECT pg_advisory_xact_lock($writeLock)');
      return action(tx);
    }),
  );
}
