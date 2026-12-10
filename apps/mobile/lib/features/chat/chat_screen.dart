import 'package:flutter/material.dart';

import '../contact/demo_data_banner.dart';
import '../notices/notice.dart';
import 'chat_controller.dart';
import 'chat_message.dart';

/// Chat privado de un servicio (chofer ↔ administración), spec 50.
///
/// Muestra emisor, texto o imagen y hora; refresca cada 60 segundos o al
/// enviar. Si el envío falla conserva el borrador para reintento manual y
/// nunca muestra el mensaje como entregado sin confirmación del servidor.
/// Adjuntar imágenes queda pendiente de `image_picker` (tarea 2, #3).
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.controller,
    required this.currentUserId,
    this.otherPartyLabel = 'Administración',
    this.isDemo = false,
  });

  final ChatController controller;

  /// `sub` de quien usa la pantalla, para distinguir sus mensajes.
  final String currentUserId;
  final String otherPartyLabel;
  final bool isDemo;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _draft = TextEditingController();

  ChatController get _chat => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _chat.refresh();
    _chat.startAutoRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _chat.refresh();
      _chat.startAutoRefresh();
    } else if (state == AppLifecycleState.paused) {
      _chat.stopAutoRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _chat.stopAutoRefresh();
    _draft.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _draft.text;
    final sent = await _chat.sendText(text);
    if (sent && mounted && _draft.text == text) _draft.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mensajes con ${widget.otherPartyLabel.toLowerCase()}'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _chat.refresh,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _chat,
        builder: (context, _) {
          final messages = _chat.messages;
          final sending = _chat.sendState == ChatSendState.sending;
          final colors = Theme.of(context).colorScheme;
          return Column(
            children: [
              if (widget.isDemo)
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: DemoDataBanner(),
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
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final message in messages)
                            _MessageBubble(
                              message: message,
                              mine: message.senderId == widget.currentUserId,
                              otherPartyLabel: widget.otherPartyLabel,
                            ),
                        ],
                      ),
              ),
              if (sending) const LinearProgressIndicator(),
              if (_chat.sendState == ChatSendState.failed)
                _StatusText(
                  'No se envió. Tu mensaje sigue en el cuadro; '
                  'revisa la conexión y vuelve a intentarlo.',
                  color: colors.error,
                ),
              if (_chat.validationError case final error?)
                _StatusText(error, color: colors.error),
              if (!_chat.canSend)
                const _StatusText(
                  'El recorrido terminó: puedes leer los mensajes, '
                  'pero ya no enviar nuevos.',
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const IconButton(
                        tooltip: 'Adjuntar imagen (próximamente)',
                        icon: Icon(Icons.add_photo_alternate_outlined),
                        onPressed: null,
                      ),
                      Expanded(
                        child: TextField(
                          controller: _draft,
                          enabled: _chat.canSend,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: maxMessageLength,
                          decoration: const InputDecoration(
                            hintText: 'Escribe un mensaje',
                            counterText: '',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Enviar',
                        icon: const Icon(Icons.send),
                        onPressed: _chat.canSend && !sending ? _send : null,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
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
        constraints: const BoxConstraints(maxWidth: 320),
        child: Card(
          color: mine
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mine ? 'Tú' : otherPartyLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: mine
                        ? theme.colorScheme.primary
                        : theme.colorScheme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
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
                  formatLocalDateTime(message.createdAt),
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

class _StatusText extends StatelessWidget {
  const _StatusText(this.text, {this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Text(text, style: TextStyle(color: color)),
  );
}
