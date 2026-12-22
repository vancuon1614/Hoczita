import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../models/custom_flashcard.dart';
import '../../services/scanned_document_service.dart';

/// The user's attached illustration, never a stock image inferred from a word.
/// Resolves Storage only when the local file is absent or cannot be decoded.
class CustomFlashcardImage extends StatefulWidget {
  const CustomFlashcardImage({
    super.key,
    required this.card,
    this.maxHeight = 180,
    this.signedUrlResolver,
    this.imageProviderForUrl,
  }) : assert(maxHeight > 0);

  final CustomFlashcard card;
  final double maxHeight;
  final Future<String?> Function(String path)? signedUrlResolver;
  final ImageProvider<Object> Function(String url)? imageProviderForUrl;

  @override
  State<CustomFlashcardImage> createState() => _CustomFlashcardImageState();
}

class _CustomFlashcardImageState extends State<CustomFlashcardImage> {
  late Future<bool> _localExists;
  Future<String?>? _remoteUrl;

  @override
  void initState() {
    super.initState();
    _resetSource();
  }

  @override
  void didUpdateWidget(covariant CustomFlashcardImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.id != widget.card.id ||
        oldWidget.card.userId != widget.card.userId ||
        oldWidget.card.localImagePath != widget.card.localImagePath ||
        oldWidget.card.imagePath != widget.card.imagePath ||
        oldWidget.signedUrlResolver != widget.signedUrlResolver ||
        oldWidget.imageProviderForUrl != widget.imageProviderForUrl) {
      _resetSource();
    }
  }

  void _resetSource() {
    _remoteUrl = null;
    final path = widget.card.localImagePath;
    _localExists = path == null || path.trim().isEmpty
        ? Future.value(false)
        : File(path).exists().catchError((_) => false);
  }

  Widget _loading() => const Center(
    child: SizedBox.square(
      dimension: 22,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        semanticsLabel: 'Đang tải ảnh minh họa',
      ),
    ),
  );

  Widget _failure() => Center(
    child: TextButton(
      onPressed: () => setState(_resetSource),
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      child: const Text(
        'Chưa tải được ảnh. Thử lại',
        textAlign: TextAlign.center,
      ),
    ),
  );

  Widget _picture(
    ImageProvider<Object> provider,
    int decodeWidth, {
    bool local = false,
  }) => Image(
    image: ResizeImage.resizeIfNeeded(decodeWidth, null, provider),
    fit: BoxFit.contain,
    width: double.infinity,
    height: double.infinity,
    excludeFromSemantics: true,
    frameBuilder: (_, child, frame, synchronous) =>
        synchronous || frame != null ? child : _loading(),
    errorBuilder: (_, _, _) => local ? _remote(decodeWidth) : _failure(),
  );

  Future<String?> _resolveUrl(String path) async {
    try {
      return await (widget.signedUrlResolver?.call(path) ??
              ScannedDocumentService.instance.getSignedImageUrl(path))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      return null;
    }
  }

  Widget _remote(int decodeWidth) {
    final path = widget.card.imagePath?.trim();
    if (path == null || path.isEmpty) return _failure();
    _remoteUrl ??= _resolveUrl(path);
    return FutureBuilder<String?>(
      future: _remoteUrl,
      builder: (_, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return _loading();
        final url = snapshot.data;
        if (url == null || url.isEmpty) return _failure();
        final provider =
            widget.imageProviderForUrl?.call(url) ??
            CachedNetworkImageProvider(
              url,
              cacheKey: 'flashcard:${widget.card.userId}:$path',
            );
        return _picture(provider, decodeWidth);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLocal = widget.card.localImagePath?.trim().isNotEmpty ?? false;
    final hasRemote = widget.card.imagePath?.trim().isNotEmpty ?? false;
    if (!hasLocal && !hasRemote) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 280.0;
        final height = math.min(widget.maxHeight, width * 0.75);
        final decodeWidth = (width * MediaQuery.devicePixelRatioOf(context))
            .ceil()
            .clamp(1, 1024);
        return Semantics(
          image: true,
          label: 'Ảnh minh họa: ${widget.card.word}',
          child: Container(
            key: const Key('custom-flashcard-image-frame'),
            width: double.infinity,
            height: height,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: FutureBuilder<bool>(
                future: _localExists,
                builder: (_, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return _loading();
                  }
                  if (snapshot.data != true) return _remote(decodeWidth);
                  return _picture(
                    FileImage(File(widget.card.localImagePath!)),
                    decodeWidth,
                    local: true,
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
