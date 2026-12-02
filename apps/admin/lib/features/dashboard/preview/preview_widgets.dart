import 'package:flutter/material.dart';

abstract final class AdminColors {
  static const forest = Color(0xFF123D30);
  static const green = Color(0xFF19734F);
  static const mint = Color(0xFFE6F2E9);
  static const background = Color(0xFFF4F7F5);
  static const ink = Color(0xFF172D25);
  static const muted = Color(0xFF687B70);
  static const line = Color(0xFFDEE7E1);
  static const amber = Color(0xFF99610D);
}

ThemeData adminPreviewTheme() {
  final base = ThemeData(
    colorSchemeSeed: AdminColors.green,
    useMaterial3: true,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AdminColors.background,
    dividerColor: AdminColors.line,
    textTheme: base.textTheme
        .apply(bodyColor: AdminColors.ink, displayColor: AdminColors.ink)
        .copyWith(
          headlineMedium: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -.6,
            color: AdminColors.ink,
          ),
          titleLarge: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AdminColors.ink,
          ),
        ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminColors.line),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AdminColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminColors.forest,
        minimumSize: const Size(0, 44),
        side: const BorderSide(color: AdminColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
  );
}

void pendingAction(BuildContext context, String action) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'Función pendiente: $action. Esta vista no guarda ni envía datos.',
        ),
      ),
    );
}

class PreviewAction extends StatelessWidget {
  const PreviewAction(
    this.label, {
    super.key,
    this.icon = Icons.add,
    this.onPressed,
    this.outlined = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final action = onPressed ?? () => pendingAction(context, label);
    return outlined
        ? OutlinedButton.icon(
            onPressed: action,
            icon: Icon(icon, size: 18),
            label: Text(label),
          )
        : FilledButton.icon(
            onPressed: action,
            icon: Icon(icon, size: 18),
            label: Text(label),
          );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.subtitle, {super.key, this.action});
  final String title, subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: AdminColors.muted)),
          ],
        );
        if (constraints.maxWidth < 660) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (action != null) ...[const SizedBox(height: 16), action!],
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            if (action != null) ...[const SizedBox(width: 16), action!],
          ],
        );
      },
    ),
  );
}

class PreviewCard extends StatelessWidget {
  const PreviewCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.action,
    this.padding = 20,
  });
  final Widget child;
  final String? title, subtitle;
  final Widget? action;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AdminColors.line),
    ),
    child: Padding(
      padding: EdgeInsets.all(padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  title!,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                ?action,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 12, color: AdminColors.muted),
              ),
            ],
            const SizedBox(height: 18),
          ],
          child,
        ],
      ),
    ),
  );
}

enum TagTone { green, amber, blue, neutral }

class StatusTag extends StatelessWidget {
  const StatusTag(this.text, {super.key, this.tone = TagTone.green});
  final String text;
  final TagTone tone;
  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      TagTone.green => AdminColors.green,
      TagTone.amber => AdminColors.amber,
      TagTone.blue => const Color(0xFF386CA0),
      TagTone.neutral => AdminColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

TagTone tripTone(String status) => switch (status) {
  'En pausa' => TagTone.amber,
  'Programado' => TagTone.blue,
  _ => TagTone.green,
};

class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.first,
    required this.second,
    this.firstFlex = 2,
  });
  final Widget first, second;
  final int firstFlex;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 1000) {
        return Column(children: [first, const SizedBox(height: 20), second]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: firstFlex, child: first),
          const SizedBox(width: 20),
          Expanded(child: second),
        ],
      );
    },
  );
}

class PreviewTable extends StatelessWidget {
  const PreviewTable({super.key, required this.columns, required this.rows});
  final List<String> columns;
  final List<List<Widget>> rows;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: constraints.maxWidth),
        child: DataTable(
          headingRowColor: const WidgetStatePropertyAll(AdminColors.background),
          horizontalMargin: 16,
          columnSpacing: 28,
          dataRowMinHeight: 64,
          dataRowMaxHeight: 76,
          columns: columns
              .map(
                (label) => DataColumn(
                  label: Text(
                    label,
                    style: const TextStyle(
                      color: AdminColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
          rows: rows
              .map(
                (row) =>
                    DataRow(cells: row.map((cell) => DataCell(cell)).toList()),
              )
              .toList(),
        ),
      ),
    ),
  );
}

Future<void> previewForm(
  BuildContext context,
  String title,
  List<(String, String)> fields, {
  String saveLabel = 'Guardar cambios',
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title),
    scrollable: true,
    content: SizedBox(
      width: 480,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Formulario de diseño. La función está pendiente.',
            style: TextStyle(color: AdminColors.muted),
          ),
          const SizedBox(height: 20),
          for (final field in fields)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextFormField(
                initialValue: field.$2,
                decoration: InputDecoration(labelText: field.$1),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          Navigator.pop(dialogContext);
          pendingAction(context, saveLabel);
        },
        child: Text(saveLabel),
      ),
    ],
  ),
);
