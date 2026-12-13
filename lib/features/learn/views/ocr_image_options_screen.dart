import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

typedef OcrImageOptions = ({int rotation, Rect crop, bool enhance});

/// Chọn vùng chữ trên ảnh sau khi xoay; tọa độ vùng cắt được chuẩn hóa.
class OcrImageOptionsScreen extends StatefulWidget {
  final File image;
  const OcrImageOptionsScreen({super.key, required this.image});

  @override
  State<OcrImageOptionsScreen> createState() => _OcrImageOptionsScreenState();
}

class _OcrImageOptionsScreenState extends State<OcrImageOptionsScreen> {
  int _turns = 0;
  RangeValues _horizontal = const RangeValues(0, 1);
  RangeValues _vertical = const RangeValues(0, 1);
  bool _enhance = true;
  double? _aspectRatio;
  bool _failed = false;
  late final ImageStream _imageStream;
  late final ImageStreamListener _imageListener;

  @override
  void initState() {
    super.initState();
    _imageStream = FileImage(widget.image).resolve(ImageConfiguration.empty);
    _imageListener = ImageStreamListener(
      (info, _) {
        if (mounted) {
          setState(() => _aspectRatio = info.image.width / info.image.height);
        }
        info.dispose();
      },
      onError: (_, _) {
        if (mounted) setState(() => _failed = true);
      },
    );
    _imageStream.addListener(_imageListener);
  }

  @override
  void dispose() {
    _imageStream.removeListener(_imageListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = _aspectRatio;
    return Scaffold(
      appBar: AppBar(title: const Text('Chuẩn bị ảnh quét')),
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Chọn vùng chứa chữ bằng hai thanh kéo. Xoay ảnh để chữ nằm thẳng trước khi nhận dạng.',
            ),
            const SizedBox(height: 12),
            if (_failed)
              const Text('Không đọc được ảnh. Hãy quay lại và chọn ảnh khác.')
            else if (ratio == null)
              const Center(child: CircularProgressIndicator())
            else
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 360,
                    maxWidth: 480,
                  ),
                  child: AspectRatio(
                    aspectRatio: _turns.isEven ? ratio : 1 / ratio,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RotatedBox(
                          quarterTurns: _turns,
                          child: Image.file(widget.image, fit: BoxFit.fill),
                        ),
                        Positioned.fill(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return Stack(
                                children: [
                                  Positioned(
                                    left:
                                        _horizontal.start *
                                        constraints.maxWidth,
                                    top:
                                        _vertical.start * constraints.maxHeight,
                                    width:
                                        (_horizontal.end - _horizontal.start) *
                                        constraints.maxWidth,
                                    height:
                                        (_vertical.end - _vertical.start) *
                                        constraints.maxHeight,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.12,
                                        ),
                                        border: Border.all(
                                          color: AppColors.primary,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Center(
              child: TextButton.icon(
                onPressed: ratio == null
                    ? null
                    : () => setState(() {
                        _turns = (_turns + 1) % 4;
                        _horizontal = const RangeValues(0, 1);
                        _vertical = const RangeValues(0, 1);
                      }),
                icon: const Icon(Icons.rotate_right_rounded),
                label: const Text('Xoay 90°'),
              ),
            ),
            const Text('Vùng ngang'),
            RangeSlider(
              values: _horizontal,
              divisions: 100,
              labels: RangeLabels(
                '${(_horizontal.start * 100).round()}%',
                '${(_horizontal.end * 100).round()}%',
              ),
              onChanged: (value) {
                if (value.end - value.start >= 0.1) {
                  setState(() => _horizontal = value);
                }
              },
            ),
            const Text('Vùng dọc'),
            RangeSlider(
              values: _vertical,
              divisions: 100,
              labels: RangeLabels(
                '${(_vertical.start * 100).round()}%',
                '${(_vertical.end * 100).round()}%',
              ),
              onChanged: (value) {
                if (value.end - value.start >= 0.1) {
                  setState(() => _vertical = value);
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tăng độ rõ chữ'),
              subtitle: const Text(
                'Chuyển ảnh xám và tăng tương phản. Có thể tắt khi ảnh đã rõ.',
              ),
              value: _enhance,
              onChanged: (value) => setState(() => _enhance = value),
            ),
            FilledButton.icon(
              onPressed: ratio == null
                  ? null
                  : () => Navigator.pop<OcrImageOptions>(context, (
                      rotation: _turns * 90,
                      crop: Rect.fromLTRB(
                        _horizontal.start,
                        _vertical.start,
                        _horizontal.end,
                        _vertical.end,
                      ),
                      enhance: _enhance,
                    )),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Nhận dạng vùng đã chọn'),
            ),
          ],
        ),
      ),
    );
  }
}
