import 'dart:io';

/// Servidor de demostración local con callback /auth/callback de PKCE.
Future<void> main(List<String> args) async {
  final root = Directory(args.isEmpty ? 'build/web' : args.first).absolute;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, 4200);
  stdout.writeln('Panel local: http://localhost:4200');
  await for (final request in server) {
    try {
      final segments = request.uri.pathSegments
          .where((s) => s.isNotEmpty)
          .toList();
      if (segments.any((s) => s == '.' || s == '..' || s.contains('\\'))) {
        request.response.statusCode = 400;
        await request.response.close();
        continue;
      }
      var file = File([root.path, ...segments].join(Platform.pathSeparator));
      if (!await file.exists()) file = File('${root.path}/index.html');
      final ext = file.path.split('.').last;
      request.response.headers.set(
        'content-type',
        {
              'html': 'text/html; charset=utf-8',
              'js': 'application/javascript',
              'json': 'application/json',
              'css': 'text/css',
              'wasm': 'application/wasm',
              'png': 'image/png',
              'svg': 'image/svg+xml',
              'ttf': 'font/ttf',
            }[ext] ??
            'application/octet-stream',
      );
      request.response.headers.set('cache-control', 'no-store');
      await request.response.addStream(file.openRead());
      await request.response.close();
    } catch (_) {
      request.response.statusCode = 500;
      await request.response.close();
    }
  }
}
