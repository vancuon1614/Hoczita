import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/features/learn/models/custom_flashcard.dart';
import 'package:hoczita_app/features/learn/views/widgets/custom_flashcard_image.dart';

Future<void> waitForImageState(
  WidgetTester tester,
  bool Function() ready,
) async {
  await tester.runAsync(() async {
    final watch = Stopwatch()..start();
    while (!ready() && watch.elapsed < const Duration(seconds: 5)) {
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  });
  await tester.pump();
  expect(ready(), isTrue);
}

void main() {
  late File wide;
  late File portrait;
  late File corrupt;
  late Uint8List bytes;
  setUpAll(() async {
    final directory = Directory('build/t69-image-fixtures');
    await directory.create(recursive: true);
    Future<File> make(String name, int width, int height) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..color = Colors.red,
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = await File(
        '${directory.path}/$name.png',
      ).writeAsBytes(png!.buffer.asUint8List(), flush: true);
      image.dispose();
      picture.dispose();
      return file;
    }

    wide = await make('wide', 80, 40);
    portrait = await make('portrait', 40, 80);
    corrupt = await File(
      '${directory.path}/broken.jpg',
    ).writeAsString('not an image');
    bytes = await wide.readAsBytes();
  });

  CustomFlashcard card({String? local, String? remote, String id = 'card'}) =>
      CustomFlashcard(
        id: id,
        userId: 'student',
        documentId: 'doc',
        word: 'Apple',
        meaning: 'Quả táo',
        localImagePath: local,
        imagePath: remote,
        createdAt: DateTime(2026),
      );
  Widget app(CustomFlashcardImage child) => MaterialApp(
    home: Scaffold(
      body: Center(child: SizedBox(width: 300, child: child)),
    ),
  );
  bool decoded() => find
      .byType(RawImage)
      .evaluate()
      .any((element) => (element.widget as RawImage).image != null);
  ImageProvider<Object> provider(String _) => MemoryImage(bytes);

  testWidgets('no attachment uses no image frame or stock illustration', (
    tester,
  ) async {
    await tester.pumpWidget(app(CustomFlashcardImage(card: card())));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('custom-flashcard-image-frame')), findsNothing);
    expect(find.byType(Image), findsNothing);
  });

  for (final kind in ['wide', 'portrait']) {
    testWidgets(
      '$kind local illustration keeps its aspect and never requests Storage',
      (tester) async {
        var calls = 0;
        final local = kind == 'wide' ? wide : portrait;
        await tester.pumpWidget(
          app(
            CustomFlashcardImage(
              card: card(local: local.path, remote: 'remote.jpg'),
              signedUrlResolver: (_) async {
                calls++;
                return 'https://example.test/unused';
              },
              imageProviderForUrl: provider,
            ),
          ),
        );
        await waitForImageState(tester, decoded);
        final image = tester.widget<Image>(find.byType(Image));
        expect(image.fit, BoxFit.contain);
        final resized = image.image as ResizeImage;
        expect((resized.imageProvider as FileImage).file.path, local.path);
        final render = tester.renderObject<RenderImage>(find.byType(RawImage));
        expect(
          render.image!.width / render.image!.height,
          closeTo(kind == 'wide' ? 2 : 0.5, 0.01),
        );
        expect(calls, 0);
        expect(
          tester
              .getSize(find.byKey(const Key('custom-flashcard-image-frame')))
              .height,
          180,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final state in ['missing', 'corrupt']) {
    testWidgets(
      '$state local image falls back to the attached Storage path once',
      (tester) async {
        var calls = 0;
        await tester.pumpWidget(
          app(
            CustomFlashcardImage(
              card: card(
                local: state == 'missing'
                    ? 'build/t69-image-fixtures/missing.png'
                    : corrupt.path,
                remote: 'student/attached.jpg',
              ),
              signedUrlResolver: (path) async {
                calls++;
                expect(path, 'student/attached.jpg');
                return 'https://example.test/signed';
              },
              imageProviderForUrl: provider,
            ),
          ),
        );
        await waitForImageState(tester, decoded);
        expect(calls, 1);
        expect(
          tester.widget<Image>(find.byType(Image).last).fit,
          BoxFit.contain,
        );
        final underlying =
            (tester.widget<Image>(find.byType(Image).last).image as ResizeImage)
                .imageProvider;
        expect(underlying, isA<MemoryImage>());
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('failed signing has a clean retry action and then recovers', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        CustomFlashcardImage(
          card: card(remote: 'attached.jpg'),
          signedUrlResolver: (_) async {
            if (++calls == 1) throw const SocketException('offline');
            return 'https://example.test/retry';
          },
          imageProviderForUrl: provider,
        ),
      ),
    );
    await waitForImageState(
      tester,
      () => find.text('Chưa tải được ảnh. Thử lại').evaluate().isNotEmpty,
    );
    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('Chưa tải được ảnh. Thử lại'));
    await waitForImageState(tester, decoded);
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets('unavailable or undecodable remote image stops loading cleanly', (
    tester,
  ) async {
    for (final invalid in [false, true]) {
      await tester.pumpWidget(
        app(
          CustomFlashcardImage(
            key: ValueKey(invalid),
            card: card(remote: 'attached.jpg'),
            signedUrlResolver: (_) async =>
                invalid ? 'https://example.test/bad' : null,
            imageProviderForUrl: (_) =>
                MemoryImage(Uint8List.fromList([1, 2, 3])),
          ),
        ),
      );
      await waitForImageState(
        tester,
        () => find.text('Chưa tải được ảnh. Thử lại').evaluate().isNotEmpty,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets(
    'rebuilds reuse the URL, but attachment changes cannot show stale images',
    (tester) async {
      final a = Completer<String?>();
      final b = Completer<String?>();
      final requested = <String>[];
      final shown = <String>[];
      Future<String?> resolve(String path) {
        requested.add(path);
        return path == 'a.jpg' ? a.future : b.future;
      }

      ImageProvider<Object> imageProvider(String url) {
        shown.add(url);
        return MemoryImage(bytes);
      }

      Widget view(String path) => app(
        CustomFlashcardImage(
          card: card(remote: path),
          signedUrlResolver: resolve,
          imageProviderForUrl: imageProvider,
        ),
      );
      await tester.pumpWidget(view('a.jpg'));
      await waitForImageState(tester, () => requested.length == 1);
      await tester.pumpWidget(view('a.jpg'));
      await tester.pump();
      expect(requested, ['a.jpg']);
      await tester.pumpWidget(view('b.jpg'));
      await waitForImageState(tester, () => requested.length == 2);
      a.complete('https://example.test/a');
      await tester.pump();
      expect(shown, isEmpty);
      b.complete('https://example.test/b');
      await waitForImageState(tester, decoded);
      expect(shown, isNotEmpty);
      expect(shown.every((url) => url.endsWith('/b')), true);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('one slow signed URL does not block other cards', (tester) async {
    final slow = Completer<String?>();
    final paths = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final id in ['slow', 'fast'])
                SizedBox(
                  width: 300,
                  child: CustomFlashcardImage(
                    card: card(remote: '$id.jpg', id: id),
                    maxHeight: 120,
                    signedUrlResolver: (path) {
                      paths.add(path);
                      return path.startsWith('slow')
                          ? slow.future
                          : Future.value('https://example.test/fast');
                    },
                    imageProviderForUrl: provider,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await waitForImageState(tester, decoded);
    expect(paths, containsAll(['slow.jpg', 'fast.jpg']));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    slow.complete(null);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('unmount during signing does not update disposed state', (
    tester,
  ) async {
    final pending = Completer<String?>();
    var requested = false;
    await tester.pumpWidget(
      app(
        CustomFlashcardImage(
          card: card(remote: 'attached.jpg'),
          signedUrlResolver: (_) {
            requested = true;
            return pending.future;
          },
          imageProviderForUrl: provider,
        ),
      ),
    );
    await waitForImageState(tester, () => requested);
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete('https://example.test/late');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
