import 'package:flutter/material.dart';

import 'chat_controller.dart';
import 'chat_message.dart';

/// Panel de conversación del administrador con el chofer de un servicio.
///
/// No incluye `Scaffold` para poder colocarlo dentro de una tarjeta del panel
/// de administración (tarea 1). Muestra emisor, texto o imagen y hora;
/// refresca cada 60 segundos o al enviar. Si el envío falla conserva el
/// borrador. Adjuntar y ver imágenes reales queda pendiente del JWT (#3).
class ChatPanel extends StatefulWidget {
  const ChatPanel({
    super.key,
    required this.controller,
    required this.currentUserId,
    this.otherPartyLabel = 'Chofer',
    this.isDemo = false,
  });

  final ChatController controller;

  /// `sub` del administrador, para distinguir sus mensajes.
  final String currentUserId;
  final String otherPartyLabel;
  final bool isDemo;

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _draft = TextEditingController();

  ChatController get _chat => widget.controller;

  @override
  void initState() {
    super.initState();
    _chat.refresh();
    _chat.startAutoRefresh();
  }

  @override
  void didUpdateWidget(ChatPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.stopAutoRefresh();
      _draft.clear();
      _chat.refresh();
      _chat.startAutoRefresh();
    }
  }

  @override
  void dispose() {
    _chat.stopAutoRefresh();
    _draft.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final sent = await _chat.sendText(_draft.text);
    if (sent && mounted) _draft.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) {
        final messages = _chat.messages;
        final sending = _chat.sendState == ChatSendState.sending;
        final colors = Theme.of(context).colorScheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.isDemo)
              _Note(
                'Datos de ejemplo: todavía no se conecta con la API.',
                color: colors.onTertiaryContainer,
                background: colors.tertiaryContainer,
              ),
            if (_chat.loadFailed)
              ListTile(
                leading: const Icon(Icons.cloud_off_outlined),
                title: const Text('No se pudieron actualizar los mensajes.'),
                trailing: TextButton(
                  onPressed: _chat.refresh,
                  child: const Text('Reintentar'),
                ),
              ),
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: _chat.isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Todavía no hay mensajes.'),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (final message in messages)
                          _Bubble(
                            message: message,
                            mine: message.senderId == widget.currentUserId,
                            otherPartyLabel: widget.otherPartyLabel,
                          ),
                      ],
                    ),
            ),
            if (sending) const LinearProgressIndicator(),
            if (_chat.sendState == ChatSendState.failed)
              _Note(
                'No se envió. El mensaje sigue en el cuadro; '
                'revisa la conexión y vuelve a intentarlo.',
                color: colors.error,
              ),
            if (_chat.validationError case final error?)
              _Note(error, color: colors.error),
            if (!_chat.canSend)
              const _Note(
                'El recorrido terminó: puedes leer los mensajes, '
                'pero ya no enviar nuevos.',
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const IconButton(
                    tooltip: 'Adjuntar imagen (pendiente)',
                    icon: Icon(Icons.attach_file),
                    onPressed: null,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _draft,
                      enabled: _chat.canSend,
                      minLines: 1,
                      maxLines: 3,
                      maxLength: maxMessageLength,
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje…',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar mensaje',
                    icon: const Icon(Icons.send_outlined),
                    onPressed: _chat.canSend && !sending ? _send : null,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Hora local hh:mm de un mensaje.
String formatChatTime(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.hour)}:${two(local.minute)}';
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.otherPartyLabel,
  });

  final ChatMessage message;
  final bool mine;
  final String otherPartyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          color: mine
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mine ? 'Administración' : otherPartyLabel,
                  style: theme.textTheme.labelMedium,
                ),
                if (message.text case final text?) Text(text),
                if (message.hasImage)
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.image_outlined, size: 18),
                      SizedBox(width: 4),
                      Text('Imagen adjunta'),
                    ],
                  ),
                Text(
                  formatChatTime(message.createdAt),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.color, this.background});

  final String text;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) => Container(
    color: background,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    child: Text(text, style: TextStyle(color: color)),
  );
}
