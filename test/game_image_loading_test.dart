import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/game/views/common/mini_game_image.dart';

class ControlledImage extends ImageProvider<ControlledImage> {
  final result = Completer<ImageInfo>();

  @override
  Future<ControlledImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ControlledImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(result.future);
}

void main() {
  testWidgets('timeout offers retry and retry can load successfully', (
    tester,
  ) async {
    final provider = ControlledImage();
    final states = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MiniGameImage(
          source: 'https://example.com/slow.webp',
          provider: provider,
          onReadyChanged: states.add,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Retry'), findsOneWidget);
    expect(states.contains(true), isFalse);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(Colors.blue, ui.BlendMode.src);
    final picture = recorder.endRecording();
    final decoded = await tester.runAsync(() => picture.toImage(2, 1));
    provider.result.complete(ImageInfo(image: decoded!));
    await tester.pump();
    await tester.pump();
    expect(states.last, isTrue);
    expect(find.text('Retry'), findsNothing);
    picture.dispose();
  });
  testWidgets('image waits neutrally then reports ready after decoding', (
    tester,
  ) async {
    final provider = ControlledImage();
    final states = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MiniGameImage(
          source: 'https://example.com/test.webp',
          provider: provider,
          onReadyChanged: states.add,
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(states.contains(true), isFalse);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(Colors.blue, ui.BlendMode.src);
    final picture = recorder.endRecording();
    final decoded = await tester.runAsync(() => picture.toImage(1, 1));
    provider.result.complete(ImageInfo(image: decoded!));
    await tester.pump();
    await tester.pump();
    expect(states.last, isTrue);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    picture.dispose();
  });

  testWidgets('image failure shows retry and never announces readiness', (
    tester,
  ) async {
    final provider = ControlledImage();
    final states = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: MiniGameImage(
          source: 'https://example.com/missing.webp',
          provider: provider,
          onReadyChanged: states.add,
        ),
      ),
    );
    provider.result.completeError(Exception('offline'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Retry'), findsOneWidget);
    expect(states.contains(true), isFalse);
    expect(tester.takeException(), isNull);
  });
}
