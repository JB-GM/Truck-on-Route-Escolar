import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';
import 'package:shelf/shelf.dart';
import 'package:truck_on_route_api/app.dart';

void main() {
  test('OpenAPI publicado coincide con YAML y referencias resuelven', () async {
    final doc = jsonDecode(
      File('openapi.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(
      jsonDecode(jsonEncode(loadYaml(File('openapi.yaml').readAsStringSync()))),
      doc,
    );
    final ids = <String>{};
    for (final item in (doc['paths'] as Map).values) {
      for (final op in (item as Map).entries) {
        if (!['get', 'post', 'patch', 'put'].contains(op.key)) continue;
        expect(ids.add(op.value['operationId'] as String), isTrue);
      }
    }
    void check(dynamic x) {
      if (x is Map) {
        if (x.containsKey(r'$ref')) {
          dynamic v = doc;
          for (final key in (x[r'$ref'] as String).split('/').skip(1)) {
            v = v[key];
            expect(v, isNotNull);
          }
        }
        for (final v in x.values) {
          check(v);
        }
      } else if (x is List) {
        for (final v in x) {
          check(v);
        }
      }
    }

    check(doc);
    final handler = createHandler(
      checkDatabase: () async => true,
      openApi: doc,
    );
    final response = await handler(
      Request('GET', Uri.parse('http://api.test/openapi.json')),
    );
    expect(response.statusCode, 200);
    expect(jsonDecode(await response.readAsString()), doc);
  });
}
