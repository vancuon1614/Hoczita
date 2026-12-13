import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:hoczita_app/features/learn/services/ocr_preprocessor.dart';
import 'package:hoczita_app/features/learn/services/custom_flashcard_service.dart';
import 'package:hoczita_app/features/learn/views/ocr_image_options_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('ocr_processing_test_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => directory.path,
        );
  });
  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('camera EXIF orientation is applied before OCR', () async {
    final image = img.Image(width: 80, height: 40);
    image.exif.imageIfd.orientation = 6;
    final input = File('${directory.path}/camera.jpg');
    await input.writeAsBytes(img.encodeJpg(image));
    final result = await OcrPreprocessor.preprocessForOcr(input);
    final decoded = img.decodeImage(await result.readAsBytes())!;
    expect([decoded.width, decoded.height], [40, 80]);
  });

  test('Vietnamese candidates retain accents', () {
    final words = CustomFlashcardService.instance.extractCandidateWords(
      'Nước nước Ánh sáng',
    );
    expect(words, ['Nước', 'Ánh', 'sáng']);
  });

  test('large photos are bounded without enlarging small photos', () async {
    final input = File('${directory.path}/large.png');
    await input.writeAsBytes(
      img.encodePng(img.Image(width: 3000, height: 300)),
    );
    final result = await OcrPreprocessor.preprocessForOcr(input);
    final decoded = img.decodeImage(await result.readAsBytes())!;
    expect([decoded.width, decoded.height], [2400, 240]);
  });

  test(
    'math keeps decimals, operators and Vietnamese instructions per line',
    () {
      expect(
        CustomFlashcardService.instance.extractCandidateWords(
          '  2,5 × 4 = 10\nTính diện tích hình vuông\n2,5 × 4 = 10',
          subject: 'Toán học',
        ),
        ['2,5 × 4 = 10', 'Tính diện tích hình vuông'],
      );
    },
  );

  test('science preserves accented sentences and measurement units', () {
    expect(
      CustomFlashcardService.instance.extractCandidateWords(
        'Nước sôi ở 100°C.\nÁnh sáng giúp cây quang hợp.',
        subject: 'Khoa học',
      ),
      ['Nước sôi ở 100°C.', 'Ánh sáng giúp cây quang hợp.'],
    );
  });

  test(
    'crop coordinates apply after rotation without changing source',
    () async {
      final input = File('${directory.path}/crop.png');
      await input.writeAsBytes(img.encodePng(img.Image(width: 80, height: 40)));
      final result = await OcrPreprocessor.preprocessForOcr(
        input,
        rotateDegrees: 90,
        crop: const Rect.fromLTWH(0, 0, 0.5, 1),
        grayscale: false,
        contrast: 1,
      );
      final decoded = img.decodeImage(await result.readAsBytes())!;
      expect([decoded.width, decoded.height], [20, 80]);
      expect(img.decodeImage(await input.readAsBytes())!.width, 80);
    },
  );

  test('unsupported image falls back to original file', () async {
    final input = File('${directory.path}/unsupported');
    await input.writeAsBytes([1, 2, 3]);
    expect(await OcrPreprocessor.preprocessForOcr(input), input);
  });

  test('unsupported images never silently ignore a requested crop', () async {
    final input = File('${directory.path}/unsupported-crop');
    await input.writeAsBytes([1, 2, 3]);
    await expectLater(
      OcrPreprocessor.preprocessForOcr(
        input,
        crop: const Rect.fromLTWH(0, 0, 0.5, 1),
      ),
      throwsUnsupportedError,
    );
  });

  test(
    'disabling enhancement preserves color while grayscale removes it',
    () async {
      final image = img.Image(width: 40, height: 40);
      img.fill(image, color: img.ColorRgb8(210, 30, 30));
      final input = File('${directory.path}/color.png');
      await input.writeAsBytes(img.encodePng(image));
      final colorFile = await OcrPreprocessor.preprocessForOcr(
        input,
        grayscale: false,
        contrast: 1,
      );
      final grayFile = await OcrPreprocessor.preprocessForOcr(input);
      final color = img
          .decodeImage(await colorFile.readAsBytes())!
          .getPixel(20, 20);
      final gray = img
          .decodeImage(await grayFile.readAsBytes())!
          .getPixel(20, 20);
      expect(color.r - color.g, greaterThan(150));
      expect((gray.r - gray.g).abs(), lessThan(3));
    },
  );

  testWidgets(
    'image preparation returns rotation and selected crop on a short screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final input = File('${directory.path}/preview.png');
      await tester.runAsync(
        () =>
            input.writeAsBytes(img.encodePng(img.Image(width: 80, height: 40))),
      );
      OcrImageOptions? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () async {
                    selected = await Navigator.push<OcrImageOptions>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OcrImageOptionsScreen(image: input),
                      ),
                    );
                  },
                  child: const Text('Chọn ảnh'),
                ),
              );
            },
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          FileImage(input),
          tester.element(find.text('Chọn ảnh')),
        ),
      );
      await tester.tap(find.text('Chọn ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xoay 90°'));
      await tester.pump();
      final slider = tester.widget<RangeSlider>(find.byType(RangeSlider).first);
      slider.onChanged!(const RangeValues(0.25, 0.75));
      await tester.pump();
      final submit = find.text('Nhận dạng vùng đã chọn');
      await tester.scrollUntilVisible(
        submit,
        180,
        scrollable: find.byType(Scrollable),
      );
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(selected?.rotation, 90);
      expect(selected?.crop, const Rect.fromLTRB(0.25, 0, 0.75, 1));
      expect(tester.takeException(), isNull);
    },
  );
}
