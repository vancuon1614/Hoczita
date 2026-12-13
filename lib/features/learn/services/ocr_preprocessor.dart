import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class OcrPreprocessor {
  OcrPreprocessor._();

  /// Vùng cắt chuẩn hóa [0, 1], tính trên ảnh sau khi xoay.
  static Future<File> preprocessForOcr(
    File inputFile, {
    bool grayscale = true,
    double contrast = 1.25,
    int rotateDegrees = 0,
    Rect crop = const Rect.fromLTWH(0, 0, 1, 1),
  }) async {
    final bytes = await inputFile.readAsBytes();
    final processed = await compute(_prepareImage, (
      bytes: bytes,
      grayscale: grayscale,
      contrast: contrast,
      rotation: rotateDegrees,
      crop: crop,
    ));
    if (processed == null) {
      if (rotateDegrees != 0 || crop != const Rect.fromLTWH(0, 0, 1, 1)) {
        throw UnsupportedError(
          'Định dạng ảnh chưa hỗ trợ cắt hoặc xoay. Hãy chọn ảnh JPEG/PNG.',
        );
      }
      return inputFile;
    }
    final tempDir = await getTemporaryDirectory();
    final workDir = await Directory(tempDir.path).createTemp('ocr_pre_');
    final outFile = File('${workDir.path}/scan.jpg');
    await outFile.writeAsBytes(processed);
    return outFile;
  }

  static Uint8List? _prepareImage(
    ({
      Uint8List bytes,
      bool grayscale,
      double contrast,
      int rotation,
      Rect crop,
    })
    options,
  ) {
    var decoded = img.decodeImage(options.bytes);
    if (decoded == null) return null;
    decoded = img.bakeOrientation(decoded);
    if (options.rotation != 0) {
      decoded = img.copyRotate(decoded, angle: options.rotation);
    }
    final crop = options.crop.intersect(const Rect.fromLTWH(0, 0, 1, 1));
    if (crop.isEmpty || !crop.isFinite) {
      throw ArgumentError('Vùng cắt ảnh không hợp lệ');
    }
    final left = (crop.left * decoded.width).floor().clamp(
      0,
      decoded.width - 1,
    );
    final top = (crop.top * decoded.height).floor().clamp(
      0,
      decoded.height - 1,
    );
    final right = (crop.right * decoded.width).ceil().clamp(
      left + 1,
      decoded.width,
    );
    final bottom = (crop.bottom * decoded.height).ceil().clamp(
      top + 1,
      decoded.height,
    );
    decoded = img.copyCrop(
      decoded,
      x: left,
      y: top,
      width: right - left,
      height: bottom - top,
    );
    // Giới hạn ảnh lớn để giảm bộ nhớ và thời gian nhận dạng, giữ nguyên ảnh nhỏ.
    if (math.max(decoded.width, decoded.height) > 2400) {
      decoded = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? 2400 : null,
        height: decoded.height > decoded.width ? 2400 : null,
        interpolation: img.Interpolation.average,
      );
    }
    if (options.grayscale) decoded = img.grayscale(decoded);
    if (options.contrast != 1.0) {
      decoded = img.adjustColor(decoded, contrast: options.contrast);
    }
    return img.encodeJpg(decoded, quality: 95);
  }
}
