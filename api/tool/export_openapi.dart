import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

/// YAML es la fuente; exportar antes del commit al modificar el contrato.
void main() {
  final doc = loadYaml(File('openapi.yaml').readAsStringSync());
  File(
    'openapi.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(doc)}\n');
  stdout.writeln('Contrato exportado a openapi.json.');
}
