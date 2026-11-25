// Reproduce una liberación tardía que elimina el callback de creación de otra vista.
// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter_mobile/mapbox_maps_flutter_mobile.dart';
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface.dart'
    hide Size;

void main() {
  testWidgets('el cierre anterior no borra el callback de la vista siguiente', (
    tester,
  ) async {
    final release = Completer<void>();
    final suffixes = <int>[];
    addTearDown(() {
      if (!release.isCompleted) release.complete();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      for (final suffix in suffixes.toSet()) {
        messenger.setMockMethodCallHandler(
          MethodChannel('plugins.flutter.io.$suffix'),
          null,
        );
      }
    });
    var created = 0, releases = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method == 'create') {
        final bytes = call.arguments['params'] as Uint8List;
        final params = const StandardMessageCodec().decodeMessage(
          ByteData.sublistView(bytes),
        ) as Map;
        final suffix = params['channelSuffix'] as int;
        suffixes.add(suffix);
        messenger.setMockMethodCallHandler(
          MethodChannel('plugins.flutter.io.$suffix'),
          (call) async {
            if (call.method == 'platform#releaseMethodChannels' &&
                releases++ == 0)
              await release.future;
            return null;
          },
        );
      }
      return null;
    });
    Widget view() => WidgetsApp(
      color: const Color(0xff000000),
      builder: (_, _) => MapWidget(
        androidHostingMode: AndroidPlatformViewHostingMode.HC,
        onMapCreated: (_) => created++,
      ),
    );
    Future<void> notifyCreated() async {
      final replied = Completer<void>();
      tester.binding.channelBuffers.push(
        'plugins.flutter.io.${suffixes.last}',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('mapView#onMapCreated'),
        ),
        (_) => replied.complete(),
      );
      await replied.future;
      await tester.idle();
    }

    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    await notifyCreated();
    expect(created, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(suffixes[0], suffixes[1]);
    release.complete();
    await tester.idle();
    await notifyCreated();
    expect(
      created,
      2,
      reason: 'El callback del nuevo mapa debe seguir registrado',
    );
    await tester.pumpWidget(const SizedBox());
  });
}
