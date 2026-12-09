import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_client.dart';

/// Texto que queda en el editor cuando el servidor confirma el envío de [sent].
///
/// Solo se quita lo que se envió: si mientras tanto se agregó texto al final se
/// conserva lo agregado; si se reemplazó, se conserva completo.
String draftAfterSend(String current, String sent) {
  if (current == sent) return '';
  if (sent.isNotEmpty && current.startsWith(sent)) {
    return current.substring(sent.length).trimLeft();
  }
  return current;
}

/// Texto de error para la persona. Si el servidor respondió, se usa su mensaje
/// ([ApiError]); si no hubo respuesta (sin red, servidor caído, tiempo agotado)
/// se muestra un texto fijo, nunca la excepción técnica con URL o ids.
String chatErrorText(Object error) => error is ApiError
    ? error.message
    : 'Sin conexión con el servidor. Revisa la red y vuelve a intentarlo.';

/// Conversación real: bytes protegidos con Authorization, nunca URL pública.
class ConnectedChat extends StatefulWidget {
  const ConnectedChat({
    super.key,
    required this.api,
    required this.serviceId,
    required this.userId,
    required this.status,
    this.embedded = false,
    this.statusLoader,
  });
  final ApiClient api;
  final String serviceId, userId, status;
  final bool embedded;
  final Future<String> Function()? statusLoader;
  @override
  State<ConnectedChat> createState() => _ConnectedChatState();
}

class _ConnectedChatState extends State<ConnectedChat> {
  final _draft = TextEditingController();
  final _images = <String, Future<Uint8List>>{};
  List<Map<String, dynamic>> _messages = [];
  Uint8List? _attachment;
  String _filename = 'image.jpg';
  String? _error;
  bool _loading = false, _sending = false;
  late String _status = widget.status;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool get _closed => {'completed', 'cancelled'}.contains(_status);
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop, onShow: _start);
    _start();
  }

  @override
  void didUpdateWidget(covariant ConnectedChat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) _status = widget.status;
  }

  void _start() {
    _stop();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _refresh());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final status = await widget.statusLoader?.call();
      final items = await widget.api.list(
        '/services/${widget.serviceId}/messages',
      );
      if (mounted) {
        setState(() {
          _messages = items;
          _error = null;
          if (status != null) _status = status;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = chatErrorText(e));
    } finally {
      _loading = false;
    }
  }

  Future<void> _pick() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw const ApiError(413, 'La imagen debe pesar como máximo 5 MB.');
      }
      if (mounted) {
        setState(() {
          _attachment = bytes;
          _filename = picked.name;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiError
              ? e.message
              : 'No se pudo cargar la imagen elegida.',
        );
      }
    }
  }

  Future<void> _send() async {
    if (_sending || _closed) return;
    if (_draft.text.trim().isEmpty && _attachment == null) return;
    // Lo que se envía queda fijo: lo escrito mientras la petición está
    // pendiente no se pierde al confirmarse el envío (C1, issue #6).
    final sentText = _draft.text;
    final sentImage = _attachment;
    setState(() => _sending = true);
    try {
      await widget.api.message(
        widget.serviceId,
        text: sentText,
        image: sentImage,
        filename: _filename,
      );
      if (!mounted) return;
      setState(() {
        final remaining = draftAfterSend(_draft.text, sentText);
        if (remaining != _draft.text) {
          _draft.value = TextEditingValue(
            text: remaining,
            selection: TextSelection.collapsed(offset: remaining.length),
          );
        }
        if (identical(_attachment, sentImage)) _attachment = null;
        _error = null;
      });
      await _refresh();
    } catch (e) {
      if (mounted) setState(() => _error = 'No se envió. ${chatErrorText(e)}');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Conversación del recorrido',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar mensajes',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Expanded(
          child: _messages.isEmpty
              ? const Center(child: Text('Aún no hay mensajes.'))
              : ListView.builder(
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final m = _messages[index];
                    final own = m['sender_id'] == widget.userId;
                    final time = DateTime.parse(m['created_at']).toLocal();
                    return Align(
                      alignment: own
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 380),
                        decoration: BoxDecoration(
                          color: own
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              own ? 'Tú' : 'Participante del recorrido',
                              style: const TextStyle(fontSize: 11),
                            ),
                            if (m['text'] != null) SelectableText(m['text']),
                            if (m['image_id'] case final String id)
                              FutureBuilder<Uint8List>(
                                future: _images.putIfAbsent(
                                  id,
                                  () => widget.api.image(id),
                                ),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData) {
                                    return InkWell(
                                      onTap: () => showDialog<void>(
                                        context: context,
                                        builder: (_) => Dialog(
                                          child: InteractiveViewer(
                                            child: Image.memory(snapshot.data!),
                                          ),
                                        ),
                                      ),
                                      child: Image.memory(
                                        snapshot.data!,
                                        height: 170,
                                        fit: BoxFit.contain,
                                      ),
                                    );
                                  }
                                  if (snapshot.hasError) {
                                    return TextButton(
                                      onPressed: () =>
                                          setState(() => _images.remove(id)),
                                      child: const Text('Reintentar imagen'),
                                    );
                                  }
                                  return const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(),
                                  );
                                },
                              ),
                            Text(
                              '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_closed)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Recorrido cerrado: conversación de solo lectura.'),
          )
        else
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                if (_attachment != null)
                  Row(
                    children: [
                      Image.memory(_attachment!, height: 55, width: 70),
                      const Expanded(child: Text('Imagen pendiente de enviar')),
                      IconButton(
                        tooltip: 'Quitar adjunto',
                        onPressed: _sending
                            ? null
                            : () => setState(() => _attachment = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Adjuntar imagen',
                      onPressed: _sending ? null : _pick,
                      icon: const Icon(Icons.attach_file),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _draft,
                        minLines: 1,
                        maxLines: 3,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          labelText: 'Mensaje',
                          counterText: '',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Enviar mensaje',
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
    return widget.embedded
        ? content
        : Scaffold(
            appBar: AppBar(title: const Text('Mensajes')),
            body: SafeArea(child: content),
          );
  }
}
