import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class OcrPreprocessor {
  OcrPreprocessor._();

  /// Tiền xử lý ảnh cơ bản cho OCR:
  /// - Chuyển ảnh xám (grayscale)
  /// - Tăng tương phản (contrast)
  /// - Tuỳ chọn xoay góc (90, 180, 270)
  static Future<File> preprocessForOcr(
    File inputFile, {
    bool grayscale = true,
    double contrast = 1.25,
    int rotateDegrees = 0,
  }) async {
    final bytes = await inputFile.readAsBytes();
    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) return inputFile;

    if (rotateDegrees != 0) {
      decoded = img.copyRotate(decoded, angle: rotateDegrees);
    }
    if (grayscale) {
      decoded = img.grayscale(decoded);
    }
    if (contrast != 1.0) {
      decoded = img.adjustColor(decoded, contrast: contrast);
    }

    final tempDir = await getTemporaryDirectory();
    final outPath =
        '${tempDir.path}/ocr_pre_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final outFile = File(outPath);
    await outFile.writeAsBytes(img.encodeJpg(decoded, quality: 92));
    return outFile;
  }
}
