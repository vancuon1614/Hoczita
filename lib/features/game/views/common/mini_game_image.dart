import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';

class GameImageSource {
  static Future<Map<String, dynamic>>? _manifest;

  static Future<ImageProvider> providerFor(String source) async {
    if (!source.startsWith('https://') && !source.startsWith('http://')) {
      return AssetImage(source);
    }
    final manifest = await (_manifest ??= _loadManifest());
    final url = manifest[source] as String? ?? source;
    return ResizeImage(
      CachedNetworkImageProvider(url),
      width: 480,
      height: 480,
      policy: ResizeImagePolicy.fit,
    );
  }

  static Future<Map<String, dynamic>> _loadManifest() async {
    try {
      return jsonDecode(
            await rootBundle.loadString('assets/data/game_image_manifest.json'),
          )
          as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  static Future<void> prefetch(
    BuildContext context,
    Iterable<String> sources,
  ) async {
    for (final source in sources.take(2)) {
      final provider = await providerFor(source);
      if (!context.mounted) return;
      await precacheImage(provider, context, onError: (_, _) {});
    }
  }
}

class MiniGameImage extends StatefulWidget {
  final String source;
  final ValueChanged<bool>? onReadyChanged;
  final ImageProvider? provider;
  final bool english;

  const MiniGameImage({
    super.key,
    required this.source,
    this.onReadyChanged,
    this.provider,
    this.english = true,
  });

  @override
  State<MiniGameImage> createState() => _MiniGameImageState();
}

class _MiniGameImageState extends State<MiniGameImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageProvider? _provider;
  Timer? _timeout;
  int _generation = 0;
  bool _ready = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream == null && !_failed) unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant MiniGameImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.provider != widget.provider) {
      unawaited(_load());
    }
  }

  void _clearListener() {
    _timeout?.cancel();
    if (_listener != null) _stream?.removeListener(_listener!);
    _stream = null;
    _listener = null;
  }

  void _notify(bool ready, int generation) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation) {
        widget.onReadyChanged?.call(ready);
      }
    });
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _clearListener();
    _ready = false;
    _failed = false;
    _notify(false, generation);
    try {
      final provider =
          widget.provider ?? await GameImageSource.providerFor(widget.source);
      if (!mounted || generation != _generation) return;
      _provider = provider;
      _stream = provider.resolve(createLocalImageConfiguration(context));
      _listener = ImageStreamListener((info, _) {
        info.dispose();
        if (!mounted || generation != _generation || _failed) return;
        _timeout?.cancel();
        setState(() => _ready = true);
        _notify(true, generation);
      }, onError: (Object error, StackTrace? stack) => _fail(generation));
      _timeout = Timer(const Duration(seconds: 15), () => _fail(generation));
      _stream!.addListener(_listener!);
    } catch (_) {
      _fail(generation);
    }
  }

  void _fail(int generation) {
    if (!mounted || generation != _generation) return;
    _clearListener();
    setState(() {
      _ready = false;
      _failed = true;
    });
    _notify(false, generation);
  }

  @override
  void dispose() {
    _generation++;
    _clearListener();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return Image(
        image: _provider!,
        fit: BoxFit.contain,
        gaplessPlayback: false,
      );
    }
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: _failed
            ? TextButton(
                onPressed: () {
                  setState(() => _failed = false);
                  unawaited(_load());
                },
                child: Text(widget.english ? 'Retry' : 'Thử lại'),
              )
            : SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  semanticsLabel: widget.english
                      ? 'Loading image'
                      : 'Đang tải ảnh',
                ),
              ),
      ),
    );
  }
}
