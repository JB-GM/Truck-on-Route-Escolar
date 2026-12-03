// Misma lógica que apps/mobile/lib/features/chat/chat_controller.dart: las
// dos apps son paquetes separados. Mantener ambos archivos iguales.

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'chat_message.dart';

/// Obtiene los mensajes: datos de ejemplo ahora, GET messages después.
typedef ChatLoader = Future<List<ChatMessage>> Function();

/// Envía texto y devuelve el mensaje que el servidor confirmó (201).
typedef ChatSender = Future<ChatMessage> Function(String text);

/// Intervalo acordado en specs/50-comunicacion.md.
const chatRefreshInterval = Duration(seconds: 60);

/// El contrato devuelve los últimos 100 mensajes.
const maxVisibleMessages = 100;

enum ChatSendState { idle, sending, failed }

/// Estado del chat privado de un servicio entre chofer y administrador.
///
/// Un mensaje solo aparece en la lista cuando el servidor lo confirma. Si el
/// envío falla no se reintenta solo: la pantalla conserva el borrador.
class ChatController extends ChangeNotifier {
  ChatController({
    required this.load,
    required this.send,
    required String serviceStatus,
  }) : _status = serviceStatus;

  final ChatLoader load;
  final ChatSender send;
  String _status;
  List<ChatMessage> _messages = const [];
  bool _loading = false;
  bool _loadFailed = false;
  ChatSendState _sendState = ChatSendState.idle;
  String? _validationError;
  Timer? _timer;
  bool _disposed = false;

  /// Del más antiguo al más reciente, sin duplicados.
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _loading;
  bool get loadFailed => _loadFailed;
  ChatSendState get sendState => _sendState;
  String? get validationError => _validationError;
  String get serviceStatus => _status;
  bool get canSend => chatAcceptsMessages(_status);
  bool get isAutoRefreshing => _timer != null;

  void updateServiceStatus(String status) {
    _status = status;
    _notify();
  }

  Future<void> refresh() async {
    if (_loading || _disposed) return;
    _loading = true;
    _notify();
    try {
      _merge(await load());
      _loadFailed = false;
    } catch (_) {
      _loadFailed = true;
    } finally {
      _loading = false;
      _notify();
    }
  }

  /// Devuelve `true` solo si el servidor confirmó el mensaje.
  Future<bool> sendText(String text) async {
    if (_sendState == ChatSendState.sending || _disposed) return false;
    if (!canSend) {
      _validationError =
          'El recorrido terminó; ya no se pueden enviar mensajes.';
      _notify();
      return false;
    }
    final error = validateMessageText(text);
    if (error != null) {
      _validationError = error;
      _notify();
      return false;
    }
    _validationError = null;
    _sendState = ChatSendState.sending;
    _notify();
    try {
      _merge([await send(text.trim())]);
      _sendState = ChatSendState.idle;
      return true;
    } catch (_) {
      _sendState = ChatSendState.failed;
      return false;
    } finally {
      _notify();
    }
  }

  /// Refresca cada 60 segundos hasta [stopAutoRefresh] o [dispose].
  void startAutoRefresh() {
    _timer?.cancel();
    _timer = Timer.periodic(chatRefreshInterval, (_) => refresh());
  }

  void stopAutoRefresh() {
    _timer?.cancel();
    _timer = null;
  }

  void _merge(List<ChatMessage> incoming) {
    final byId = {for (final message in _messages) message.id: message};
    for (final message in incoming) {
      byId[message.id] = message;
    }
    final sorted = byId.values.toList()
      ..sort((a, b) {
        final byDate = a.createdAt.compareTo(b.createdAt);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    final start = sorted.length > maxVisibleMessages
        ? sorted.length - maxVisibleMessages
        : 0;
    _messages = List.unmodifiable(sorted.sublist(start));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stopAutoRefresh();
    super.dispose();
  }
}
