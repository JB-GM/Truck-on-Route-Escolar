import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_map_controller.dart';
import 'package:truck_on_route_mobile/features/citizen_map/citizen_route_map.dart';
import 'package:truck_on_route_mobile/features/citizen_map/map_view_data.dart';
import 'package:truck_on_route_mobile/features/citizen_map/public_route_models.dart';

const failedTilesText = tilesUnavailableText;

/// Teselas que nunca cargan (sin red o proveedor caído).
class _FailingTileProvider extends TileProvider {
  int requested = 0;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    requested++;
    return const _FailingImage();
  }
}

/// Teselas que cargan bien (imagen de 1×1).
class _OkTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      const _OkImage();
}

/// Teselas que fallan hasta que [online] pasa a true (vuelve la red).
class _SwitchableTileProvider extends TileProvider {
  bool online = false;
  int okRequests = 0;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    if (!online) return const _FailingImage();
    okRequests++;
    return const _OkImage();
  }
}

class _FailingImage extends ImageProvider<_FailingImage> {
  const _FailingImage();

  @override
  Future<_FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    Future<ImageInfo>.error(Exception('tesela no disponible')),
  );
}

class _OkImage extends ImageProvider<_OkImage> {
  const _OkImage();

  @override
  Future<_OkImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_OkImage key, ImageDecoderCallback decode) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      const Rect.fromLTWH(0, 0, 1, 1),
      Paint()..color = const Color(0xFFCCCCCC),
    );
    return OneFrameImageStreamCompleter(
      recorder
          .endRecording()
          .toImage(1, 1)
          .then((image) => ImageInfo(image: image)),
    );
  }
}

CitizenMapViewData viewData() => CitizenMapViewData.fromDetail(
  PublicRouteDetail.fromJson({
    'id': 'r1',
    'name': 'Ruta Centro',
    'path': const [
      [-99.134, 19.432],
      [-99.133, 19.432],
      [-99.130, 19.432],
    ],
    'points': const [
      {
        'id': 'p1',
        'name': 'Mercado',
        'latitude': 19.432,
        'longitude': -99.131,
        'sequence': 1,
        'status': 'pending',
      },
    ],
    'service': {
      'id': 's1',
      'status': 'active',
      'truck_label': 'Camión 1',
      'revision': 1,
      'position': {
        'latitude': 19.432,
        'longitude': -99.1325,
        'recorded_at': '2026-12-05T18:00:00Z',
        'progress': 0.5,
      },
      'stale': false,
      'eta_by_point': const [
        {'point_id': 'p1', 'eta_minutes': 2},
      ],
    },
  }),
  display: TruckDisplay.live,
  etaMinutesFor: (_) => 2,
);

void main() {
  Future<void> pumpMap(WidgetTester tester, TileProvider provider) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CitizenRouteMap(
            data: viewData(),
            routeId: 'r1',
            tileProvider: provider,
          ),
        ),
      ),
    );
    // Cámara, petición de teselas y su resultado.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }

  testWidgets('M1: si las teselas fallan avisa y conserva ruta y '
      'atribución', (tester) async {
    final provider = _FailingTileProvider();
    await pumpMap(tester, provider);
    expect(provider.requested, greaterThan(0));
    expect(find.text(failedTilesText), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.byTooltip('Mercado'), findsOneWidget);
    expect(find.byTooltip('Camión 1'), findsOneWidget);
  });

  testWidgets('M1: si vuelve la red en la misma ruta se quita el aviso', (
    tester,
  ) async {
    final provider = _SwitchableTileProvider();
    await pumpMap(tester, provider);
    expect(find.text(failedTilesText), findsOneWidget);

    // Vuelve la red y el ciudadano mueve el mapa: se piden teselas nuevas.
    provider.online = true;
    await tester.drag(find.byType(FlutterMap), const Offset(-600, -400));
    for (var i = 0; i < 4; i++) {
      // Decodificar la imagen de prueba usa tiempo real.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    // El aviso se quita en el cuadro siguiente a la carga.
    await tester.pump();

    expect(provider.okRequests, greaterThan(0));
    expect(find.text(failedTilesText), findsNothing);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets('M1: con teselas correctas no muestra el aviso', (tester) async {
    await pumpMap(tester, _OkTileProvider());
    expect(find.text(failedTilesText), findsNothing);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
  });
}
