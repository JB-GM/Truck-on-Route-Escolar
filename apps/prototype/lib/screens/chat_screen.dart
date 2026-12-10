import 'package:flutter/material.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draft = TextEditingController();

  static const _messages = [
    (text: 'Buenos días, ya inicié el recorrido.', mine: true, time: '07:05'),
    (
      text: 'Gracias. Hay un cambio en el punto 3, ve directo a Juárez #8.',
      mine: false,
      time: '07:12',
    ),
    (text: 'Entendido, ya estoy en camino.', mine: true, time: '07:15'),
  ];

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mensajes con administración'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final msg in _messages)
                  Align(
                    alignment: msg.mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: Card(
                        color: msg.mine
                            ? colors.primaryContainer
                            : colors.surfaceContainerHighest,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg.mine ? 'Tú' : 'Administración',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              Text(msg.text),
                              Text(
                                msg.time,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const IconButton(
                    tooltip: 'Adjuntar imagen',
                    icon: Icon(Icons.add_photo_alternate_outlined),
                    onPressed: null,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _draft,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Enviar',
                    icon: const Icon(Icons.send),
                    onPressed: () => _draft.clear(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
