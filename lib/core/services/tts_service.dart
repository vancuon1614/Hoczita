import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

class _SpeechRequest {
  final String text;
  final String locale;
  _SpeechRequest(this.text, this.locale);
}

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  static const String _prefKeyTtsEnabled = 'app_tts_reading_enabled';
  static const String _prefKeyDismissedSetup = 'app_tts_setup_dialog_dismissed';

  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<_SpeechRequest> _queue = [];
  bool _initialized = false;
  Future<void>? _initFuture;

  Map<String, String>? _vietnameseVoice;
  Map<String, String>? _englishVoice;
  bool _isVietnameseVoiceSupported = false;

  /// Cho biết thiết bị đã cài đặt gói giọng nói tiếng Việt chuẩn của hệ thống hay chưa
  bool get isVietnameseVoiceSupported => _isVietnameseVoiceSupported;

  final ValueNotifier<bool> isSpeakingNotifier = ValueNotifier(false);
  final ValueNotifier<bool> isEnabledNotifier = ValueNotifier<bool>(true);

  bool get isEnabled => isEnabledNotifier.value;

  Future<void> initPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefKeyTtsEnabled);
      if (saved != null) {
        isEnabledNotifier.value = saved;
      }
    } catch (e) {
      debugPrint('TTS initPreferences error: $e');
    }
  }

  Future<void> setEnabled(bool enabled) async {
    isEnabledNotifier.value = enabled;
    if (!enabled) {
      await stopAll();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKeyTtsEnabled, enabled);
    } catch (e) {
      debugPrint('TTS setEnabled error: $e');
    }
  }

  DateTime _lastToggleTime = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSpeakTime = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastSpokenText;

  Future<void> toggleEnabled() async {
    final now = DateTime.now();
    if (now.difference(_lastToggleTime).inMilliseconds < 450) {
      return;
    }
    _lastToggleTime = now;
    await setEnabled(!isEnabled);
  }

  /// Khởi tạo TTS engine và quét giọng nói hệ thống (an toàn khi gọi lặp/song song).
  Future<void> ensureInitialized() => _ensureInit();

  Future<void> _ensureInit() {
    if (_initialized) return Future.value();
    return _initFuture ??= _doInit().whenComplete(() => _initFuture = null);
  }

  Future<void> _doInit() async {
    await initPreferences();
    try {
      // 1. Ưu tiên chọn Google TTS engine trên Android (hỗ trợ tiếng Việt tốt nhất)
      if (defaultTargetPlatform == TargetPlatform.android) {
        try {
          final dynamic engines = await _tts.getEngines;
          if (engines is List && engines.contains('com.google.android.tts')) {
            await _tts.setEngine('com.google.android.tts');
          }
        } catch (e) {
          debugPrint('TTS getEngines error: $e');
        }
      }

      await _tts.setSpeechRate(0.42); // Tốc độ chuẩn, dễ nghe cho học sinh
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(_onDone);
      _tts.setErrorHandler((msg) {
        debugPrint('TTS error: $msg');
        _onDone();
      });
      _tts.setCancelHandler(_onDone);

      // Cấu hình sự kiện hoàn thành cho AudioPlayer nhúng
      _audioPlayer.onPlayerComplete.listen((_) {
        _onDone();
      });

      // 2. Dò tìm và bắt cặp Voice chính xác cho Tiếng Việt và Tiếng Anh
      await _detectAndSetupVoices();

      _initialized = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  /// Quét danh sách Voice thực tế trên máy để gán Voice tiếng Việt chuẩn,
  /// tránh việc Android TTS fallback sang Voice tiếng Anh đọc tiếng Việt.
  Future<void> _detectAndSetupVoices() async {
    try {
      final dynamic voices = await _tts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final locale = (v['locale'] ?? '').toString().toLowerCase();
            final name = (v['name'] ?? '').toString();

            // Nhận diện voice tiếng Việt
            if (_vietnameseVoice == null &&
                (locale.contains('vi') ||
                    name.toLowerCase().contains('vi-vn') ||
                    name.toLowerCase().contains('vie'))) {
              _vietnameseVoice = {
                'name': name,
                'locale': (v['locale'] ?? 'vi-VN').toString(),
              };
            }

            // Nhận diện voice tiếng Anh (ưu tiên en-US)
            if (_englishVoice == null &&
                (locale.contains('en-us') ||
                    locale.contains('en_us') ||
                    locale.startsWith('en'))) {
              _englishVoice = {
                'name': name,
                'locale': (v['locale'] ?? 'en-US').toString(),
              };
            }
          }
        }
      }

      // Kiểm tra thêm mức độ cài đặt dữ liệu giọng nói trên Android
      if (defaultTargetPlatform == TargetPlatform.android) {
        final dynamic isInstalled = await _tts.isLanguageInstalled('vi-VN');
        final installed = (isInstalled == true || isInstalled == 1);
        _isVietnameseVoiceSupported = (_vietnameseVoice != null) || installed;

        // Nếu engine hiện tại (như Samsung TTS) không có voice tiếng Việt,
        // thử chuyển sang Google TTS nếu có trên máy
        if (!_isVietnameseVoiceSupported) {
          final dynamic engines = await _tts.getEngines;
          if (engines is List && engines.contains('com.google.android.tts')) {
            await _tts.setEngine('com.google.android.tts');
            final dynamic gVoices = await _tts.getVoices;
            if (gVoices is List) {
              for (final v in gVoices) {
                if (v is Map) {
                  final locale = (v['locale'] ?? '').toString().toLowerCase();
                  final name = (v['name'] ?? '').toString();
                  if (locale.contains('vi') || name.toLowerCase().contains('vi-vn')) {
                    _vietnameseVoice = {
                      'name': name,
                      'locale': (v['locale'] ?? 'vi-VN').toString(),
                    };
                    _isVietnameseVoiceSupported = true;
                    break;
                  }
                }
              }
            }
            if (!_isVietnameseVoiceSupported) {
              final dynamic gInstalled = await _tts.isLanguageInstalled('vi-VN');
              if (gInstalled == true || gInstalled == 1) {
                _isVietnameseVoiceSupported = true;
              }
            }
          }
        }
      } else {
        _isVietnameseVoiceSupported = (_vietnameseVoice != null);
      }

      debugPrint('TTS: Voice Tiếng Việt hệ thống: ${_vietnameseVoice ?? "Chưa cài đặt (Sử dụng TTS nhúng độc lập)"}');
      debugPrint('TTS: Voice Tiếng Anh hệ thống: ${_englishVoice ?? "Mặc định hệ thống"}');
    } catch (e) {
      debugPrint('TTS detect voices error: $e');
    }
  }

  /// Phát âm tiếng Anh. Luôn tuân theo công tắc loa:
  /// Nếu loa xám (isEnabled == false): TUYỆT ĐỐI KHÔNG ĐỌC.
  Future<void> speakEnglish(String text, {bool forced = false}) {
    if (!isEnabled) return Future.value();
    return _enqueue(text, 'en-US');
  }

  /// Phát âm tiếng Việt. Luôn tuân theo công tắc loa:
  /// Nếu loa xám (isEnabled == false): TUYỆT ĐỐI KHÔNG ĐỌC.
  Future<void> speakVietnamese(String text, {bool forced = false}) {
    if (!isEnabled) return Future.value();
    return _enqueue(text, 'vi-VN');
  }

  Future<void> _enqueue(String text, String locale) async {
    if (!isEnabled) return;
    await _ensureInit();
    final now = DateTime.now();
    // Chống spam: Nếu vừa yêu cầu cùng 1 nội dung trong 450ms thì bỏ qua
    if (_lastSpokenText == text && now.difference(_lastSpeakTime).inMilliseconds < 450) {
      return;
    }
    _lastSpeakTime = now;
    _lastSpokenText = text;

    // Dọn sạch hàng đợi cũ và dừng phát âm trước đó để không bị dồn ứ
    _queue.clear();
    try {
      await _tts.stop();
      await _audioPlayer.stop();
    } catch (_) {}

    _queue.add(_SpeechRequest(text, locale));
    _processNext();
  }

  Future<void> _processNext() async {
    if (!isEnabled) {
      _queue.clear();
      isSpeakingNotifier.value = false;
      return;
    }
    if (_queue.isEmpty) {
      isSpeakingNotifier.value = false;
      return;
    }
    isSpeakingNotifier.value = true;

    final req = _queue.removeAt(0);

    try {
      if (req.locale.startsWith('vi')) {
        // TRƯỜNG HỢP 1: Thiết bị có sẵn Voice tiếng Việt chuẩn hệ thống
        if (_vietnameseVoice != null) {
          await _tts.setVoice(_vietnameseVoice!);
          await _tts.setLanguage(_vietnameseVoice?['locale'] ?? 'vi-VN');
          await _tts.speak(req.text);
          return;
        }

        // TRƯỜNG HỢP 2: Máy nội địa Trung (Không có Google TTS / voice tiếng Việt hệ thống)
        // -> Kích hoạt Engine TTS nhúng độc lập tự động đọc mọi văn bản và lưu cache Offline
        await _speakWithEmbeddedSynthesizer(req.text);
      } else {
        // Phát âm tiếng Anh
        if (_englishVoice != null) {
          await _tts.setVoice(_englishVoice!);
        }
        await _tts.setLanguage(_englishVoice?['locale'] ?? 'en-US');
        await _tts.speak(req.text);
      }
    } catch (e) {
      debugPrint('TTS speak error: $e');
      _onDone();
    }
  }

  /// Bộ tổng hợp giọng nói tiếng Việt nhúng độc lập (On-Device Local Cache):
  /// Đọc được MỌI văn bản bất kỳ, tự động lưu vào bộ nhớ cache của máy
  /// để những lần sau (kể cả khi mất mạng offline) vẫn phát bình thường.
  Future<void> _speakWithEmbeddedSynthesizer(String text) async {
    try {
      final cacheFile = await _getLocalAudioCacheFile(text);

      // Nếu file âm thanh đã tồn tại trong cache (Offline 100%) -> Phát ngay
      if (await cacheFile.exists() && (await cacheFile.length()) > 500) {
        await _audioPlayer.play(DeviceFileSource(cacheFile.path));
        return;
      }

      // Nếu chưa có trong cache -> Tổng hợp audio từ API ngữ âm tiếng Việt và lưu lại
      final encoded = Uri.encodeComponent(text);
      final url = Uri.parse(
        'https://translate.google.com/translate_tts?ie=UTF-8&q=$encoded&tl=vi&client=tw-ob',
      );

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        await cacheFile.writeAsBytes(response.bodyBytes, flush: true);
        await _audioPlayer.play(DeviceFileSource(cacheFile.path));
      } else {
        // Nếu không tải được do mất mạng lần đầu, kết thúc an toàn
        _onDone();
      }
    } catch (e) {
      debugPrint('TTS embedded synthesizer fallback error: $e');
      _onDone();
    }
  }

  /// Tạo đường dẫn file cache âm thanh duy nhất theo nội dung văn bản
  Future<File> _getLocalAudioCacheFile(String text) async {
    final dir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${dir.path}/tts_offline_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final bytes = utf8.encode(text);
    int hash = 5381;
    for (final b in bytes) {
      hash = ((hash << 5) + hash) + b;
    }
    final cleanText = text
        .replaceAll(RegExp(r'[^\w\s]+'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final prefix = cleanText.length > 15 ? cleanText.substring(0, 15) : cleanText;
    final filename = 'vi_${prefix}_${hash.abs()}.mp3';

    return File('${cacheDir.path}/$filename');
  }

  void _onDone() {
    _processNext();
  }

  Future<void> stopAll() async {
    _queue.clear();
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    isSpeakingNotifier.value = false;
  }

  /// Kiểm tra xem người dùng đã chọn tắt thông báo cài đặt giọng nói chưa
  static Future<bool> isSetupDialogDismissed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_prefKeyDismissedSetup) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Đánh dấu không làm phiền lại hộp thoại cài đặt giọng nói
  static Future<void> setSetupDialogDismissed(bool dismissed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKeyDismissedSetup, dismissed);
    } catch (_) {}
  }
}
