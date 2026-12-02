import 'package:flutter/material.dart';

import 'preview_data.dart';
import 'preview_widgets.dart';

class DashboardMessages extends StatefulWidget {
  const DashboardMessages({super.key});
  @override
  State<DashboardMessages> createState() => _DashboardMessagesState();
}

class _DashboardMessagesState extends State<DashboardMessages> {
  PreviewTrip _selected = previewTrips.first;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageHeading(
        'Mensajes con choferes',
        'Comunicación privada para atender situaciones durante la jornada.',
      ),
      TwoColumns(
        firstFlex: 1,
        first: PreviewCard(
          title: 'Conversaciones',
          padding: 12,
          child: Column(
            children: [
              for (final trip in previewTrips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: _selected == trip
                        ? AdminColors.mint
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Text(
                          previewInitials(trip.driver),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AdminColors.green,
                          ),
                        ),
                      ),
                      title: Text(
                        trip.driver,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${trip.truck} · ${trip.route}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AdminColors.muted,
                        ),
                      ),
                      onTap: () => setState(() => _selected = trip),
                    ),
                  ),
                ),
            ],
          ),
        ),
        second: PreviewCard(
          padding: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AdminColors.mint,
                      child: Text(
                        previewInitials(_selected.driver),
                        style: const TextStyle(color: AdminColors.green),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selected.driver,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${_selected.truck} · ${_selected.route}',
                            style: const TextStyle(
                              color: AdminColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Container(
                color: const Color(0xFFF8FAF8),
                padding: const EdgeInsets.all(20),
                child: const Column(
                  children: [
                    Center(
                      child: Text(
                        'Conversación de ejemplo',
                        style: TextStyle(
                          color: AdminColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    SizedBox(height: 20),
                    _MessageBubble(
                      'Buen día. Hay una calle cerrada cerca del mercado. ¿Podemos ajustar el recorrido?',
                      '09:15',
                      mine: false,
                    ),
                    _MessageBubble(
                      'Gracias por avisar. Revisaremos el tramo y te indicaremos por dónde continuar.',
                      '09:18',
                      mine: true,
                    ),
                    _MessageBubble(
                      'Adjunto una imagen de referencia.',
                      '09:19',
                      mine: false,
                      attachment: true,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Adjuntar imagen',
                      onPressed: () =>
                          pendingAction(context, 'Adjuntar imagen'),
                      icon: const Icon(Icons.attach_file),
                    ),
                    const SizedBox(width: 4),
                    const Expanded(
                      child: TextField(
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Escribe un mensaje…',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Enviar mensaje',
                      onPressed: () => pendingAction(context, 'Enviar mensaje'),
                      icon: const Icon(Icons.send_outlined),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 14),
                child: Text(
                  'El envío de texto e imágenes está pendiente.',
                  style: TextStyle(fontSize: 11, color: AdminColors.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble(
    this.text,
    this.time, {
    required this.mine,
    this.attachment = false,
  });
  final String text, time;
  final bool mine, attachment;
  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 350),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: mine ? AdminColors.mint : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(fontSize: 13, height: 1.5)),
          if (attachment)
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 220,
              height: 112,
              decoration: BoxDecoration(
                color: const Color(0xFFE9EEEA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image_outlined,
                    color: AdminColors.muted,
                    size: 30,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Imagen de ejemplo',
                    style: TextStyle(fontSize: 12, color: AdminColors.muted),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              time,
              style: const TextStyle(fontSize: 10, color: AdminColors.muted),
            ),
          ),
        ],
      ),
    ),
  );
}
