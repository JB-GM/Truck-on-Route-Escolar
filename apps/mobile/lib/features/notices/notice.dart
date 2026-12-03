/// Aviso público del servicio según specs/02-contrato.md (`GET /public/notices`).
class Notice {
  const Notice({
    required this.id,
    required this.routeId,
    required this.message,
    required this.createdAt,
  });

  factory Notice.fromJson(Map<String, Object?> json) => Notice(
    id: json['id']! as String,
    routeId: json['route_id']! as String,
    message: json['message']! as String,
    createdAt: DateTime.parse(json['created_at']! as String).toUtc(),
  );

  final String id;
  final String routeId;
  final String message;
  final DateTime createdAt;

  /// Lee la respuesta de lista `{"items": [...]}`.
  static List<Notice> listFromJson(Map<String, Object?> json) => [
    for (final item in json['items']! as List<Object?>)
      Notice.fromJson(item! as Map<String, Object?>),
  ];
}

/// Fecha y hora local con el formato dd/mm/aaaa hh:mm.
String formatLocalDateTime(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
