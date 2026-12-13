import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
// Mock the native boundary supplied by the existing image_picker dependency.
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

class _ImagePicker extends ImagePickerPlatform {
  final String path;
  _ImagePicker(this.path);

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path);
}

Future<void> scanTestDocument(WidgetTester tester, String text) async {
  final originalPicker = ImagePickerPlatform.instance;
  final directory = await tester.runAsync(
    () => Directory.systemTemp.createTemp('ocr_test_'),
  );
  final image = File('${directory!.path}/page.png');
  await tester.runAsync(
    () => image.writeAsBytes(img.encodePng(img.Image(width: 64, height: 64))),
  );
  ImagePickerPlatform.instance = _ImagePicker(image.path);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => directory.path,
  );
  messenger.setMockMethodCallHandler(
    const MethodChannel('google_mlkit_text_recognizer'),
    (call) async => call.method == 'vision#startTextRecognizer'
        ? {'text': text, 'blocks': <dynamic>[]}
        : null,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    ImagePickerPlatform.instance = originalPicker;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('google_mlkit_text_recognizer'),
      null,
    );
    await directory.delete(recursive: true);
  });
  await tester.ensureVisible(find.text('Chọn ảnh'));
  await tester.runAsync(
    () => precacheImage(
      FileImage(image),
      tester.element(find.byType(Scaffold).first),
    ),
  );
  await tester.tap(find.text('Chọn ảnh'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(milliseconds: 400));
  final recognize = find.text('Nhận dạng vùng đã chọn');
  await tester.scrollUntilVisible(
    recognize,
    300,
    scrollable: find.byType(Scrollable).last,
  );
  expect(
    tester
        .widget<FilledButton>(
          find.ancestor(
            of: recognize,
            matching: find.byWidgetPredicate(
              (widget) => widget is FilledButton,
            ),
          ),
        )
        .onPressed,
    isNotNull,
  );
  await tester.ensureVisible(recognize);
  await tester.pumpAndSettle();
  await tester.tap(recognize);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
  for (var attempt = 0; attempt < 30; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
  }
}
