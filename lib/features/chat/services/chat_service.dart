import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/vocab_sync_service.dart';
import '../../../core/providers/chat_context_provider.dart';
import '../../game/constants/game_content.dart';
import 'chat_scope_guard.dart';

class ChatReplyResult {
  final String text;
  final VocabItem? attachedVocab;

  const ChatReplyResult({required this.text, this.attachedVocab});
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final VocabItem? attachedVocab;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.attachedVocab,
  });
}

class ChatHistoryNotifier extends Notifier<List<ChatMessage>> {
  @override
  List<ChatMessage> build() {
    return [
      ChatMessage(
        id: 'welcome',
        text:
            'Chào bạn! Mình là HocDi, hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản. Bạn hãy nêu bài toán lớp 1–5 hoặc từ/câu tiếng Anh cần hỗ trợ nhé!',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    ];
  }

  void addMessage(ChatMessage message) {
    state = [...state, message];
  }

  void clearHistory() {
    state = [
      ChatMessage(
        id: 'welcome',
        text:
            'Chào bạn! Mình là HocDi, hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản. Bạn hãy nêu bài toán lớp 1–5 hoặc từ/câu tiếng Anh cần hỗ trợ nhé!',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    ];
  }
}

final chatHistoryProvider =
    NotifierProvider<ChatHistoryNotifier, List<ChatMessage>>(
      ChatHistoryNotifier.new,
    );

enum _StudySubject { none, math, english }

class ChatService {
  static final ChatService instance = ChatService._internal();
  ChatService._internal();

  @visibleForTesting
  DateTime Function() nowProvider = DateTime.now;
  @visibleForTesting
  String Function()? userIdProvider;
  Future<void>? _turnQueue;
  static const quickSuggestions = [
    'Nghĩa từ con mèo trong tiếng Anh',
    'Từ vựng tiếng Anh chủ đề vũ trụ',
    'Động vật dưới biển bằng tiếng Anh',
    '5 + 3 bằng mấy?',
  ];
  static const topicChoiceReply =
      'Bạn muốn học chủ đề Toán hay Tiếng Anh để HocDi hỗ trợ bạn nhé?';
  static const topicWarning =
      'Mình thấy bạn đang hỏi xen kẽ nhiều chủ đề khác nhau. Bạn vui lòng chọn một môn học trước (Toán cấp 1 hoặc Tiếng Anh cơ bản) để mình hỗ trợ bạn tốt nhất nhé.';

  Future<bool> claimDailySuggestions() {
    final userId = _disciplineUserId();
    final date = nowProvider().toLocal();
    final today = [
      date.year.toString().padLeft(4, '0'),
      date.month.toString().padLeft(2, '0'),
      date.day.toString().padLeft(2, '0'),
    ].join('-');
    return _serializeLocal(() async {
      final prefs = await SharedPreferences.getInstance();
      final key =
          'chat_suggestions_last_shown_date_v1:${Uri.encodeComponent(userId)}';
      if (prefs.getString(key) == today) return false;
      if (!await prefs.setString(key, today)) return false;
      return true;
    });
  }

  static const _switchQuestions = {
    _StudySubject.math:
        'Bạn muốn chuyển sang Toán cấp 1, đúng không? Hãy trả lời có hoặc không nhé.',
    _StudySubject.english:
        'Bạn muốn chuyển sang Tiếng Anh cơ bản, đúng không? Hãy trả lời có hoặc không nhé.',
  };

  _StudySubject _subjectOf(String message) {
    final value = normalizeCommonTypos(removeDiacritics(message));
    if (RegExp(
      r'\b(?:tieng anh|english|dich|translate|tu vung|phat am)\b',
    ).hasMatch(value)) {
      return _StudySubject.english;
    }
    if (RegExp(
      r'\b(?:phep (?:cong|tru|nhan|chia)|toan|phan so|so thap phan|chu vi|dien tich|hinh vuong|hinh chu nhat|hinh tron|hinh tam giac|tim x|so sanh|bang cuu chuong|dem so|don vi do|so tu nhien|so chan|so le)\b|\d\s*(?:[+*/:×÷<>=-]|x|cong|tru|nhan|chia)\s*\d',
    ).hasMatch(value)) {
      return _StudySubject.math;
    }
    if (RegExp(
          r'\b(?:nghia|to be|am is are|present simple|present continuous|hien tai don|hien tai tiep dien|so it|so nhieu|singular|plural)\b',
        ).hasMatch(value) ||
        _findVocabForDisplay(message) != null) {
      return _StudySubject.english;
    }
    return _StudySubject.none;
  }

  _StudySubject _historySubject(List<ChatMessage> history) {
    for (final item in history.reversed) {
      if (item.isUser &&
          RegExp(
            r'^(?:(?:minh|toi|em) )?(?:muon hoc|thich hoc|chuyen(?: mon)? sang|doi(?: mon)? sang|doi mon)\b',
          ).hasMatch(removeDiacritics(item.text))) {
        continue;
      }
      if (item.id == 'welcome' || _switchQuestions.containsValue(item.text)) {
        continue;
      }
      for (final subject in [_StudySubject.math, _StudySubject.english]) {
        if (!item.isUser && item.text == _subjectGuide(subject)) return subject;
      }
      if (item.isUser &&
          ChatScopeGuard.classify(item.text) == ChatScope.inScope) {
        final subject = _subjectOf(item.text);
        if (subject != _StudySubject.none) return subject;
      }
    }
    return _StudySubject.none;
  }

  String _subjectGuide(_StudySubject subject) => switch (subject) {
    _StudySubject.math =>
      'Mình sẽ cùng bạn học Toán cấp 1. Bạn hãy gửi một bài toán hoặc chọn nội dung cần ôn nhé!\n'
          '• Phép cộng là gì?\n• 5 + 3 bằng mấy?\n• Tính chu vi hình vuông.',
    _StudySubject.english =>
      'Mình sẽ cùng bạn học Tiếng Anh cơ bản. Bạn hãy gửi từ hoặc câu ngắn cần học nhé!\n'
          '• Thời tiết trong tiếng Anh là gì?\n• Dịch con mèo sang tiếng Anh.\n• Cách dùng am, is, are.',
    _StudySubject.none =>
      'Bạn muốn học Toán cấp 1 hay Tiếng Anh cơ bản? Hãy chọn một môn để bắt đầu nhé.',
  };

  ChatReplyResult _studyFallback(
    _StudySubject subject,
    List<ChatMessage> history,
  ) {
    final alreadyIntroduced = history.any(
      (item) =>
          !item.isUser &&
          item.text.contains('Toán cấp 1') &&
          item.text.contains('Tiếng Anh cơ bản'),
    );
    return ChatReplyResult(
      text: subject == _StudySubject.none && alreadyIntroduced
          ? 'Bạn hãy nêu rõ nội dung muốn học để mình hướng dẫn bước tiếp theo nhé.'
          : _subjectGuide(subject),
    );
  }

  String _disciplineUserId() {
    if (userIdProvider != null) return userIdProvider!();
    final db = SupabaseService.instance;
    if (db.isOfflineDemoMode) return 'demo_student';
    try {
      return db.client.auth.currentUser?.id ?? 'guest';
    } catch (_) {
      return 'guest';
    }
  }

  bool _hasMixedSubjects(String message) {
    final text = normalizeCommonTypos(removeDiacritics(message));
    final english = RegExp(
      r'\b(?:tieng anh|english|dich|translate|tu vung|phat am)\b',
    ).hasMatch(text);
    final calculation = RegExp(
      r'\d\s*(?:[+*/:×÷<>=-]|x|cong|tru|nhan|chia)\s*\d',
    ).hasMatch(text);
    final math = RegExp(
      r'\b(?:toan|phep (?:cong|tru|nhan|chia)|phan so|chu vi|dien tich)\b',
    ).hasMatch(text);
    final translation = RegExp(r'\b(?:dich|translate)\b').hasMatch(text);
    return english && (calculation || (math && !translation));
  }

  _StudySubject _requestedSubject(String normalized, _StudySubject previous) {
    final selected = ChatScopeGuard.subjectSelection(normalized);
    if (selected != null) return _StudySubject.values.byName(selected);
    final request = RegExp(
      r'^(?:(?:minh|toi|em) )?(?:(?:muon|thich) hoc|(?:hay )?(?:chuyen|doi)(?: mon)? sang)(?: mon)? (toan(?: cap 1| tieu hoc)?|tieng anh(?: co ban)?)$',
    ).firstMatch(normalized);
    if (request != null) {
      return request.group(1)!.startsWith('toan')
          ? _StudySubject.math
          : _StudySubject.english;
    }
    if (normalized == 'doi mon' && previous != _StudySubject.none) {
      return previous == _StudySubject.math
          ? _StudySubject.english
          : _StudySubject.math;
    }
    return _StudySubject.none;
  }

  Future<({_StudySubject subject, ChatReplyResult? reply})> _conversationTurn(
    String message,
    List<ChatMessage> history, {
    bool isQuickSuggestion = false,
  }) {
    if (ChatScopeGuard.classify(message) == ChatScope.outOfScope) {
      return Future.value((
        subject: _StudySubject.none,
        reply: const ChatReplyResult(text: ChatScopeGuard.refusalReply),
      ));
    }
    final userId = _disciplineUserId();
    return _serializeLocal(
      () => _prepareStudyTurn(
        message,
        history,
        userId,
        isQuickSuggestion: isQuickSuggestion,
      ),
    );
  }

  Future<T> _serializeLocal<T>(Future<T> Function() action) {
    final previous = _turnQueue;
    final completed = Completer<void>();
    _turnQueue = completed.future;
    return (() async {
      try {
        if (previous != null) await previous;
        return await action();
      } finally {
        completed.complete();
        if (identical(_turnQueue, completed.future)) _turnQueue = null;
      }
    })();
  }

  Future<({_StudySubject subject, ChatReplyResult? reply})> _prepareStudyTurn(
    String message,
    List<ChatMessage> history,
    String userId, {
    bool isQuickSuggestion = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'chat_study_discipline_v1:${Uri.encodeComponent(userId)}';
    var state = _StudyDiscipline();
    final saved = prefs.getString(key);
    if (saved != null) {
      try {
        state = _StudyDiscipline.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
      } catch (_) {
        // Discard a malformed local record without affecting another account.
      }
    } else {
      state.subject = _historySubject(history);
    }
    final now = nowProvider().millisecondsSinceEpoch;
    Future<void> save() async {
      if (!await prefs.setString(key, jsonEncode(state.toJson()))) {
        throw StateError('Unable to save study session');
      }
    }

    ChatReplyResult lockedReply() {
      final minutes = ((state.cooldownUntil - now) / 60000).ceil().clamp(1, 15);
      return ChatReplyResult(
        text:
            'Bạn đã chuyển chủ đề khá nhiều lần rồi, mình xin phép tạm nghỉ một chút (khoảng $minutes phút) rồi mình cùng tiếp tục học Toán cấp 1 hoặc Tiếng Anh cơ bản nhé.',
      );
    }

    if (state.cooldownUntil > now) {
      return (subject: state.subject, reply: lockedReply());
    }
    if (state.cooldownUntil != 0) {
      state.reset();
      await save();
    }
    final scope = ChatScopeGuard.classify(message);
    if (isQuickSuggestion &&
        quickSuggestions.contains(message.trim()) &&
        scope == ChatScope.inScope) {
      state.subject = _subjectOf(message);
      state.reset();
      await save();
      return (subject: state.subject, reply: null);
    }
    final normalized = normalizeCommonTypos(
      removeDiacritics(message),
    ).replaceAll(RegExp(r'[?!.,]+$'), '').trim();
    final selected = ChatScopeGuard.subjectSelection(message);
    if (selected != null && state.spamCount > 0) {
      state.subject = _StudySubject.values.byName(selected);
      state.reset();
      await save();
      return (
        subject: state.subject,
        reply: ChatReplyResult(text: _subjectGuide(state.subject)),
      );
    }
    final requested = _requestedSubject(normalized, state.subject);
    final last = history.lastOrNull;
    final pendingQuestion =
        last != null &&
        !last.isUser &&
        (_switchQuestions.containsValue(last.text) ||
            last.text == topicChoiceReply ||
            last.text.startsWith(topicWarning));
    final yes = RegExp(
      r'^(?:co|dung roi|ok|dong y|vang|yes)$',
    ).hasMatch(normalized);
    final no = RegExp(
      r'^(?:khong|khong doi|thoi|giu nguyen|no)$',
    ).hasMatch(normalized);
    Future<({_StudySubject subject, ChatReplyResult? reply})> accept(
      _StudySubject subject,
    ) async {
      state.subject = subject;
      state.reset();
      await save();
      return (
        subject: subject,
        reply: ChatReplyResult(text: _subjectGuide(subject)),
      );
    }

    if (pendingQuestion) {
      if (selected != null) {
        return accept(_StudySubject.values.byName(selected));
      }
      if (((yes && last.text == _switchQuestions[state.pending]) ||
              requested == state.pending) &&
          state.pending != _StudySubject.none) {
        return accept(state.pending);
      }
      if (no) return accept(state.subject);
    }
    final mixed = _hasMixedSubjects(message);
    if (scope == ChatScope.ambiguous &&
        requested == _StudySubject.none &&
        !mixed) {
      return (
        subject: state.subject,
        reply: const ChatReplyResult(text: ChatScopeGuard.clarificationReply),
      );
    }
    final current = requested != _StudySubject.none
        ? requested
        : _subjectOf(message);
    final sudden =
        state.subject != _StudySubject.none &&
        current != _StudySubject.none &&
        current != state.subject;
    final alternating =
        state.spamCount > 0 &&
        current != _StudySubject.none &&
        state.lastProbe != _StudySubject.none &&
        current != state.lastProbe;
    if (mixed || sudden || alternating) {
      state.spamCount++;
      state.lastProbe = current;
      state.pending = mixed ? _StudySubject.none : current;
      if (state.spamCount > 5) {
        state.cooldownUntil = now + const Duration(minutes: 15).inMilliseconds;
      }
      await save();
      if (state.spamCount > 5) {
        return (subject: state.subject, reply: lockedReply());
      }
      if (state.spamCount > 1) {
        return (
          subject: state.subject,
          reply: ChatReplyResult(
            text: '$topicWarning (Lần nhắc ${state.spamCount}/5).',
          ),
        );
      }
      final explicit = RegExp(
        r'\b(?:muon hoc|chuyen|doi)\b',
      ).hasMatch(normalized);
      return (
        subject: state.subject,
        reply: ChatReplyResult(
          text: !mixed && explicit
              ? _switchQuestions[current]!
              : topicChoiceReply,
        ),
      );
    }
    if (requested != _StudySubject.none) return accept(requested);
    if (current != _StudySubject.none) {
      state.subject = current;
      state.reset();
    } else {
      state.pending = _StudySubject.none;
    }
    await save();
    return (subject: state.subject, reply: null);
  }

  /// Cho phép test chèn danh sách từ vựng giả lập (mặc định dùng dữ liệu đồng bộ từ VocabSyncService)
  @visibleForTesting
  List<VocabItem>? vocabOverride;

  List<VocabItem> get _vocabItems {
    if (vocabOverride != null) return vocabOverride!;
    try {
      final list = VocabSyncService.instance.vocabList;
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return GameContent.defaultVocab;
  }

  List<VocabItem> _getVocabForCategory(String categoryId) {
    final cleanCat = categoryId.trim().toLowerCase();
    return _vocabItems
        .where((item) => item.category.trim().toLowerCase() == cleanCat)
        .toList();
  }

  /// Chuẩn hóa một số lỗi gõ Telex phổ biến (vd: "biếng anh" -> "tieng anh")
  static String normalizeCommonTypos(String unaccented) {
    return unaccented
        .replaceAll(
          RegExp(r'\b(bieng|tirng|teing|tiengs|tiesng|tiengf)\s+anh\b'),
          'tieng anh',
        )
        .replaceAll(RegExp(r'\bvu\s+tri\b'), 'vu tru')
        .replaceAll(RegExp(r'\bdon\s+vat\b'), 'dong vat')
        .replaceAll(RegExp(r'\bdo\s+chowi\b'), 'do choi')
        .replaceAll(RegExp(r'\bphep\s+coong\b'), 'phep cong');
  }

  // Từ điển mở rộng bao gồm các từ/cụm từ thông dụng nhất cho học sinh kèm ví dụ minh họa và bản dịch
  static const Map<String, List<String>> _commonExtendedDict = {
    // Động vật
    'con mèo': [
      'Cat',
      '/kæt/',
      'The cute cat likes sleeping on the soft sofa.',
      'Chú mèo đáng yêu thích ngủ trên ghế sofa êm ái.',
    ],
    'mèo': [
      'Cat',
      '/kæt/',
      'The cute cat likes sleeping on the soft sofa.',
      'Chú mèo đáng yêu thích ngủ trên ghế sofa êm ái.',
    ],
    'cat': [
      'Cat',
      '/kæt/',
      'The cute cat likes sleeping on the soft sofa.',
      'Chú mèo đáng yêu thích ngủ trên ghế sofa êm ái.',
    ],

    'con chó': [
      'Dog',
      '/dɒɡ/',
      'The loyal dog is playing happily with a red ball.',
      'Chú chó trung thành đang chơi đùa vui vẻ với quả bóng màu đỏ.',
    ],
    'chó': [
      'Dog',
      '/dɒɡ/',
      'The loyal dog is playing happily with a red ball.',
      'Chú chó trung thành đang chơi đùa vui vẻ với quả bóng màu đỏ.',
    ],
    'dog': [
      'Dog',
      '/dɒɡ/',
      'The loyal dog is playing happily with a red ball.',
      'Chú chó trung thành đang chơi đùa vui vẻ với quả bóng màu đỏ.',
    ],

    'con gà': [
      'Chicken',
      '/ˈtʃɪk.ɪn/',
      'The little yellow chicken is pecking grains in the garden.',
      'Chú gà con màu vàng đang mổ thóc trong khu vườn.',
    ],
    'con chim': [
      'Bird',
      '/bɜːd/',
      'The colorful bird sings sweet melodies in the morning.',
      'Chú chim nhiều màu sắc hót líu lo những giai điệu ngọt ngào mỗi sáng.',
    ],
    'con cá': [
      'Fish',
      '/fɪʃ/',
      'Goldfish swim quickly in the clear fish tank.',
      'Những chú cá vàng bơi lội nhanh thoăn thoắt trong bể nước trong vắt.',
    ],

    // Đồ ăn / Hoa quả
    'quả táo': [
      'Apple',
      '/ˈæp.əl/',
      'I eat a sweet red apple every morning.',
      'Mình ăn một quả táo đỏ ngọt ngào mỗi buổi sáng.',
    ],
    'táo': [
      'Apple',
      '/ˈæp.əl/',
      'I eat a sweet red apple every morning.',
      'Mình ăn một quả táo đỏ ngọt ngào mỗi buổi sáng.',
    ],
    'apple': [
      'Apple',
      '/ˈæp.əl/',
      'I eat a sweet red apple every morning.',
      'Mình ăn một quả táo đỏ ngọt ngào mỗi buổi sáng.',
    ],

    'quả chuối': [
      'Banana',
      '/bəˈnɑː.nə/',
      'Monkeys love eating ripe yellow bananas.',
      'Những chú khỉ rất thích ăn những quả chuối chín vàng.',
    ],
    'quả cam': [
      'Orange',
      '/ˈɒr.ɪndʒ/',
      'Fresh orange juice provides a lot of vitamin C.',
      'Nước cam tươi cung cấp rất nhiều vitamin C tốt cho sức khỏe.',
    ],
    'bánh mì': [
      'Bread',
      '/bred/',
      'We usually have warm bread and eggs for breakfast.',
      'Chúng mình thường ăn bánh mì nóng và trứng vào bữa sáng.',
    ],
    'sữa': [
      'Milk',
      '/mɪlk/',
      'Drinking fresh milk helps your bones grow strong and healthy.',
      'Uống sữa tươi giúp xương của bạn phát triển chắc khỏe.',
    ],

    // Thời tiết & Thiên nhiên
    'trời mưa': [
      'Rain',
      '/reɪn/',
      'It is raining outside, so don\'t forget to bring an umbrella.',
      'Ngoài trời đang mưa, bạn đừng quên mang theo ô nhé.',
    ],
    'mưa': [
      'Rain',
      '/reɪn/',
      'The cool rain makes all the flowers and trees grow fast.',
      'Cơn mưa mát lành làm cho cây cối và hoa lá lớn thật nhanh.',
    ],
    'mưa to': [
      'Heavy rain',
      '/ˈhevi reɪn/',
      'There is heavy rain today, please wear your raincoat carefully.',
      'Hôm nay trời mưa to, bạn nhớ mặc áo mưa cẩn thận nhé.',
    ],
    'mưa rất lớn': [
      'Rain heavily',
      '/reɪn ˈhevɪli/',
      'It will rain heavily tomorrow, stay safe at home.',
      'Ngày mai trời sẽ mưa rất lớn, bạn hãy ở trong nhà an toàn nhé.',
    ],
    'ngày mai trời mưa': [
      'It will rain tomorrow',
      '/ɪt wɪl reɪn təˈmɒrəʊ/',
      'The weather forecast says it will rain tomorrow.',
      'Dự báo thời tiết cho biết ngày mai trời sẽ mưa.',
    ],
    'ngày mai trời mưa to': [
      'It will rain heavily tomorrow',
      '/ɪt wɪl reɪn ˈhevɪli təˈmɒrəʊ/',
      'It will rain heavily tomorrow, remember to carry your umbrella.',
      'Ngày mai trời mưa to, bạn nhớ mang theo chiếc ô của mình nhé.',
    ],
    'ngày mai trời mưa rất lớn': [
      'Tomorrow it will rain very heavily',
      '/təˈmɒrəʊ ɪt wɪl reɪn ˈveri ˈhevɪli/',
      'Tomorrow it will rain very heavily in the city.',
      'Ngày mai trời sẽ mưa rất lớn tại thành phố.',
    ],
    'thời tiết': [
      'Weather',
      '/ˈweð.ər/',
      'The weather is very pleasant and cool this morning.',
      'Thời tiết sáng nay rất mát mẻ và dễ chịu.',
    ],
    'trời nắng': [
      'Sunny',
      '/ˈsʌn.i/',
      'It is sunny and bright, perfect for outdoor games.',
      'Trời nắng ráo và sáng sủa, rất thích hợp để chơi trò chơi ngoài trời.',
    ],
    'nắng': [
      'Sunny',
      '/ˈsʌn.i/',
      'Golden sunshine warms up the morning courtyard.',
      'Ánh nắng vàng sưởi ấm cả khoảng sân trường buổi sớm.',
    ],
    'cầu vồng': [
      'Rainbow',
      '/ˈreɪn.bəʊ/',
      'A breathtaking rainbow with seven colors appears after the shower.',
      'Một chiếc cầu vồng tuyệt đẹp với bảy sắc màu xuất hiện sau cơn mưa rào.',
    ],
    'trời gió': [
      'Windy',
      '/ˈwɪn.di/',
      'It is windy today, great for flying a kite.',
      'Hôm nay trời lộng gió, rất tuyệt để chúng mình đi thả diều.',
    ],
    'trời lạnh': [
      'Cold',
      '/kəʊld/',
      'It is very cold outside, remember to wear a warm coat.',
      'Ngoài trời rất lạnh, bạn nhớ mặc một chiếc áo khoác ấm nhé.',
    ],
    'trời nóng': [
      'Hot',
      '/hɒt/',
      'Summer afternoons are quite hot and sunny.',
      'Những buổi chiều mùa hè thường khá nóng và ngập tràn ánh nắng.',
    ],
    'bão': [
      'Storm',
      '/stɔːm/',
      'A heavy storm is coming, all the boats are returning to port.',
      'Một cơn bão lớn đang tới gần, mọi tàu thuyền đều đang về nơi trú ẩn.',
    ],

    // Trường học & Đời sống
    'trường học': [
      'School',
      '/skuːl/',
      'I love walking to school with my best friends.',
      'Mình rất thích đi bộ đến trường cùng những người bạn thân.',
    ],
    'trường': [
      'School',
      '/skuːl/',
      'I love walking to school with my best friends.',
      'Mình rất thích đi bộ đến trường cùng những người bạn thân.',
    ],
    'school': [
      'School',
      '/skuːl/',
      'I love walking to school with my best friends.',
      'Mình rất thích đi bộ đến trường cùng những người bạn thân.',
    ],

    'cuốn sách': [
      'Book',
      '/bʊk/',
      'This colorful story book has many funny pictures.',
      'Cuốn sách truyện tranh nhiều màu sắc này có rất nhiều bức tranh vui nhộn.',
    ],
    'sách': [
      'Book',
      '/bʊk/',
      'This colorful story book has many funny pictures.',
      'Cuốn sách truyện tranh nhiều màu sắc này có rất nhiều bức tranh vui nhộn.',
    ],
    'book': [
      'Book',
      '/bʊk/',
      'This colorful story book has many funny pictures.',
      'Cuốn sách truyện tranh nhiều màu sắc này có rất nhiều bức tranh vui nhộn.',
    ],

    'gia đình': [
      'Family',
      '/ˈfæm.əl.i/',
      'My family always has dinner together happily.',
      'Gia đình mình luôn ăn bữa tối cùng nhau thật vui vẻ.',
    ],
    'family': [
      'Family',
      '/ˈfæm.əl.i/',
      'My family always has dinner together happily.',
      'Gia đình mình luôn ăn bữa tối cùng nhau thật vui vẻ.',
    ],

    'mặt trời': [
      'Sun',
      '/sʌn/',
      'The bright morning sun shines over the green garden.',
      'Mặt trời buổi sáng rực rỡ chiếu sáng khắp khu vườn xanh ngát.',
    ],
    'sun': [
      'Sun',
      '/sʌn/',
      'The bright morning sun shines over the green garden.',
      'Mặt trời buổi sáng rực rỡ chiếu sáng khắp khu vườn xanh ngát.',
    ],

    'mặt trăng': [
      'Moon',
      '/muːn/',
      'The bright moon shines peacefully in the dark night.',
      'Mặt trăng sáng rực soi rọi yên bình trong đêm tối.',
    ],
    'moon': [
      'Moon',
      '/muːn/',
      'The bright moon shines peacefully in the dark night.',
      'Mặt trăng sáng rực soi rọi yên bình trong đêm tối.',
    ],

    'ngôi nhà': [
      'House',
      '/haʊs/',
      'Our lovely house is painted with warm yellow.',
      'Ngôi nhà đáng yêu của chúng mình được sơn màu vàng ấm áp.',
    ],
    'nhà': [
      'House',
      '/haʊs/',
      'Our lovely house is painted with warm yellow.',
      'Ngôi nhà đáng yêu của chúng mình được sơn màu vàng ấm áp.',
    ],
    'house': [
      'House',
      '/haʊs/',
      'Our lovely house is painted with warm yellow.',
      'Ngôi nhà đáng yêu của chúng mình được sơn màu vàng ấm áp.',
    ],

    'bạn bè': [
      'Friend',
      '/frend/',
      'A true friend always shares and helps each other.',
      'Một người bạn thật sự luôn sẻ chia và giúp đỡ lẫn nhau.',
    ],
    'bạn': [
      'Friend',
      '/frend/',
      'A true friend always shares and helps each other.',
      'Một người bạn thật sự luôn sẻ chia và giúp đỡ lẫn nhau.',
    ],
    'friend': [
      'Friend',
      '/frend/',
      'A true friend always shares and helps each other.',
      'Một người bạn thật sự luôn sẻ chia và giúp đỡ lẫn nhau.',
    ],

    'cây': [
      'Tree',
      '/triː/',
      'The big green tree gives us cool fresh shade.',
      'Cái cây xanh lớn tỏa cho chúng mình bóng mát dễ chịu.',
    ],
    'cái cây': [
      'Tree',
      '/triː/',
      'The big green tree gives us cool fresh shade.',
      'Cái cây xanh lớn tỏa cho chúng mình bóng mát dễ chịu.',
    ],
    'tree': [
      'Tree',
      '/triː/',
      'The big green tree gives us cool fresh shade.',
      'Cái cây xanh lớn tỏa cho chúng mình bóng mát dễ chịu.',
    ],

    'bông hoa': [
      'Flower',
      '/ˈflaʊ.ər/',
      'This red flower smells so sweet and fresh.',
      'Bông hoa màu đỏ này tỏa hương thơm ngát và dễ chịu.',
    ],
    'hoa': [
      'Flower',
      '/ˈflaʊ.ər/',
      'This red flower smells so sweet and fresh.',
      'Bông hoa màu đỏ này tỏa hương thơm ngát và dễ chịu.',
    ],
    'flower': [
      'Flower',
      '/ˈflaʊ.ər/',
      'This red flower smells so sweet and fresh.',
      'Bông hoa màu đỏ này tỏa hương thơm ngát và dễ chịu.',
    ],

    'bút chì': [
      'Pencil',
      '/ˈpen.səl/',
      'I use a sharp pencil to draw a cute puppy.',
      'Mình dùng cây bút chì chuốt nhọn để vẽ một chú cún con.',
    ],
    'pencil': [
      'Pencil',
      '/ˈpen.səl/',
      'I use a sharp pencil to draw a cute puppy.',
      'Mình dùng cây bút chì chuốt nhọn để vẽ một chú cún con.',
    ],

    'cây bút': [
      'Pen',
      '/pen/',
      'My teacher writes good marks with a blue pen.',
      'Cô giáo chấm điểm mười bằng một cây bút màu xanh.',
    ],
    'bút': [
      'Pen',
      '/pen/',
      'My teacher writes good marks with a blue pen.',
      'Cô giáo chấm điểm mười bằng một cây bút màu xanh.',
    ],
    'pen': [
      'Pen',
      '/pen/',
      'My teacher writes good marks with a blue pen.',
      'Cô giáo chấm điểm mười bằng một cây bút màu xanh.',
    ],

    // Màu sắc
    'màu đỏ': [
      'Red',
      '/red/',
      'The little girl is wearing a pretty red dress.',
      'Bé gái nhỏ đang mặc một chiếc váy màu đỏ rất xinh xắn.',
    ],
    'red': [
      'Red',
      '/red/',
      'The little girl is wearing a pretty red dress.',
      'Bé gái nhỏ đang mặc một chiếc váy màu đỏ rất xinh xắn.',
    ],

    'màu xanh dương': [
      'Blue',
      '/bluː/',
      'The clear sky is completely blue and sunny.',
      'Bầu trời quang đãng hoàn toàn xanh biếc và ngập tràn ánh nắng.',
    ],
    'màu xanh': [
      'Blue',
      '/bluː/',
      'The clear sky is completely blue and sunny.',
      'Bầu trời quang đãng hoàn toàn xanh biếc và ngập tràn ánh nắng.',
    ],
    'blue': [
      'Blue',
      '/bluː/',
      'The clear sky is completely blue and sunny.',
      'Bầu trời quang đãng hoàn toàn xanh biếc và ngập tràn ánh nắng.',
    ],

    'màu vàng': [
      'Yellow',
      '/ˈjel.əʊ/',
      'Ripe bananas usually have a bright yellow skin.',
      'Những quả chuối chín thường có lớp vỏ màu vàng tươi.',
    ],
    'yellow': [
      'Yellow',
      '/ˈjel.əʊ/',
      'Ripe bananas usually have a bright yellow skin.',
      'Những quả chuối chín thường có lớp vỏ màu vàng tươi.',
    ],
    'màu xanh lá': [
      'Green',
      '/ɡriːn/',
      'Fresh grass in spring is vibrant green.',
      'Bãi cỏ non vào mùa xuân mang sắc xanh lá đầy sức sống.',
    ],
    'green': [
      'Green',
      '/ɡriːn/',
      'Fresh grass in spring is vibrant green.',
      'Bãi cỏ non vào mùa xuân mang sắc xanh lá đầy sức sống.',
    ],

    // Thời gian & Lời nói hằng ngày
    'ngày mai': [
      'Tomorrow',
      '/təˈmɒr.əʊ/',
      'Tomorrow we will go on a school picnic.',
      'Ngày mai chúng mình sẽ đi dã ngoại cùng trường.',
    ],
    'tomorrow': [
      'Tomorrow',
      '/təˈmɒr.əʊ/',
      'Tomorrow we will go on a school picnic.',
      'Ngày mai chúng mình sẽ đi dã ngoại cùng trường.',
    ],
    'hôm nay': [
      'Today',
      '/təˈdeɪ/',
      'Today is a wonderful day to learn new things.',
      'Hôm nay là một ngày tuyệt vời để học những điều mới.',
    ],
    'today': [
      'Today',
      '/təˈdeɪ/',
      'Today is a wonderful day to learn new things.',
      'Hôm nay là một ngày tuyệt vời để học những điều mới.',
    ],
    'hôm qua': [
      'Yesterday',
      '/ˈjes.tə.deɪ/',
      'Yesterday I finished all my homework early.',
      'Hôm qua mình đã hoàn thành tất cả bài tập về nhà từ sớm.',
    ],
    'yesterday': [
      'Yesterday',
      '/ˈjes.tə.deɪ/',
      'Yesterday I finished all my homework early.',
      'Hôm qua mình đã hoàn thành tất cả bài tập về nhà từ sớm.',
    ],
    'buổi sáng': [
      'Morning',
      '/ˈmɔː.nɪŋ/',
      'Good morning! Have a productive study day.',
      'Chào buổi sáng! Chúc bạn có một ngày học tập thật hiệu quả.',
    ],
    'buổi tối': [
      'Evening',
      '/ˈiːv.nɪŋ/',
      'We read books together in the quiet evening.',
      'Chúng mình cùng nhau đọc sách vào buổi tối yên tĩnh.',
    ],
    'đi học': [
      'Go to school',
      '/ɡəʊ tuː skuːl/',
      'I wear my uniform and go to school at 7 AM.',
      'Mình mặc đồng phục và đi học lúc 7 giờ sáng.',
    ],
    'học bài': [
      'Study lessons',
      '/ˈstʌd.i ˈles.ənz/',
      'Students study their lessons diligently every day.',
      'Các bạn học sinh chăm chỉ học bài mỗi ngày.',
    ],
  };

  /// Chuyển đổi chuỗi tiếng Việt có dấu thành không dấu để so khớp linh hoạt
  static String removeDiacritics(String str) {
    var s = str.toLowerCase();
    const vietnamese = {
      'a': 'áàảãạăắằẳẵặâấầẩẫậ',
      'e': 'éèẻẽẹêếềểễệ',
      'i': 'íìỉĩị',
      'o': 'óòỏõọôốồổỗộơớờởỡợ',
      'u': 'úùủũụưứừửữự',
      'y': 'ýỳỷỹỵ',
      'd': 'đ',
    };
    for (final entry in vietnamese.entries) {
      for (final char in entry.value.split('')) {
        s = s.replaceAll(char, entry.key);
      }
    }
    return s;
  }

  /// Khôi phục dấu tiếng Việt cho các cụm từ phổ biến khi người dùng gõ không dấu
  static String restoreVietnameseAccents(String input) {
    var s = input.trim();
    final phraseMap = {
      'ngay mai troi mua rat lon': 'ngày mai trời mưa rất lớn',
      'ngay mai troi mua to': 'ngày mai trời mưa to',
      'ngay mai troi mua': 'ngày mai trời mưa',
      'troi mua rat lon': 'trời mưa rất lớn',
      'troi mua to': 'trời mưa to',
      'troi mua': 'trời mưa',
      'mua rat lon': 'mưa rất lớn',
      'mua to': 'mưa to',
      'mua nho': 'mưa nhỏ',
      'troi nang': 'trời nắng',
      'troi lanh': 'trời lạnh',
      'troi nong': 'trời nóng',
      'troi gio': 'trời gió',
      'cau vong': 'cầu vồng',
      'thoi tiet': 'thời tiết',
      'ngay mai': 'ngày mai',
      'hom nay': 'hôm nay',
      'hom qua': 'hôm qua',
      'di hoc': 'đi học',
      'hoc bai': 'học bài',
      'an com': 'ăn cơm',
      'uong nuoc': 'uống nước',
      'di ngu': 'đi ngủ',
      'thuc day': 'thức dậy',
      'con meo': 'con mèo',
      'con cho': 'con chó',
      'con ga': 'con gà',
      'con chim': 'con chim',
      'con ca': 'con cá',
      'qua tao': 'quả táo',
      'qua chuoi': 'quả chuối',
      'qua cam': 'quả cam',
      'truong hoc': 'trường học',
      'cuon sach': 'cuốn sách',
      'gia dinh': 'gia đình',
      'ban be': 'bạn bè',
      'mat troi': 'mặt trời',
      'mat trang': 'mặt trăng',
      'ngoi nha': 'ngôi nhà',
      'bong hoa': 'bông hoa',
      'but chi': 'bút chì',
      'cay but': 'cây bút',
      'phep cong': 'phép cộng',
      'phep tru': 'phép trừ',
      'phep nhan': 'phép nhân',
      'hinh vuong': 'hình vuông',
      'hinh tron': 'hình tròn',
      'hinh tam giac': 'hình tam giác',
      'thich an tao': 'thích ăn táo',
      'an tao': 'ăn táo',
      'ngu tren ghe': 'ngủ trên ghế',
      'tren ghe': 'trên ghế',
      'thich': 'thích',
      'yeu': 'yêu',
      'chuc ban': 'chúc bạn',
      'tot lanh': 'tốt lành',
      'rat vui': 'rất vui',
      'di choi': 'đi chơi',
      'di bo': 'đi bộ',
      'nguoi ban': 'người bạn',
      'hoc sinh': 'học sinh',
      'giao vien': 'giáo viên',
      'thay co': 'thầy cô',
    };

    for (final entry in phraseMap.entries) {
      if (s.toLowerCase().contains(entry.key)) {
        s = s.replaceAll(RegExp(entry.key, caseSensitive: false), entry.value);
      }
    }
    return s;
  }

  /// Bóc tách chính xác phần nội dung cần dịch thuật (loại bỏ mọi tiền tố/hậu tố translate, dịch sang, tiếng anh...)
  String? _extractTranslationTarget(String message) {
    final String text = message.trim();
    final lower = text.toLowerCase();
    final normalizedUnaccented = normalizeCommonTypos(removeDiacritics(lower));

    final isTranslateIntent =
        lower.contains('translate') ||
        lower.contains('dịch') ||
        lower.contains('dich') ||
        normalizedUnaccented.contains('tieng anh') ||
        lower.contains('to english') ||
        lower.contains('into english');

    if (!isTranslateIntent) return null;

    // Nếu người dùng đang hỏi ví dụ, danh sách hoặc yêu cầu cụ thể theo chủ đề -> Không coi là dịch câu đơn thuần
    final isAskingExamples =
        normalizedUnaccented.contains('vi du') ||
        normalizedUnaccented.contains('ke ten') ||
        normalizedUnaccented.contains('liet ke') ||
        normalizedUnaccented.contains('danh sach') ||
        normalizedUnaccented.contains('cu the') ||
        normalizedUnaccented.contains('cac loai') ||
        normalizedUnaccented.contains('nhung loai') ||
        normalizedUnaccented.contains('cac con') ||
        normalizedUnaccented.contains('nhung con') ||
        normalizedUnaccented.contains('cac mon') ||
        normalizedUnaccented.contains('nhung mon') ||
        normalizedUnaccented.contains('tu vung') ||
        normalizedUnaccented.contains('chu de') ||
        normalizedUnaccented.contains('cho biet') ||
        normalizedUnaccented.contains('tren can') ||
        normalizedUnaccented.contains('duoi bien');

    if (isAskingExamples) return null;

    return _extractPatternTarget(
      text.replaceFirst(
        RegExp(r'^(?:nghĩa|nghia)\s+(?:từ|tu)\s+', caseSensitive: false),
        '',
      ),
    );
  }

  /// Dịch trực tuyến tự động qua Google Translate API
  Future<String?> _translateOnline(
    String text, {
    required String toLang,
  }) async {
    try {
      final encoded = Uri.encodeComponent(text);
      final url = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$toLang&dt=t&q=$encoded',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final segments = decoded[0] as List;
          final buffer = StringBuffer();
          for (final seg in segments) {
            if (seg is List && seg.isNotEmpty && seg[0] != null) {
              buffer.write(seg[0].toString());
            }
          }
          final result = buffer.toString().trim();
          if (result.isNotEmpty) {
            return result;
          }
        }
      }
    } catch (e) {
      debugPrint('[ChatService] Live translation error: $e');
    }
    return null;
  }

  /// Kiểm tra phản hồi từ Edge Function có hợp lệ hay không (tránh bị "bẫy im lặng")
  @visibleForTesting
  ChatReplyResult? parseRemoteReply(
    int status,
    dynamic data,
    String originalMessage,
  ) {
    if (status == 200 && data is Map<String, dynamic>) {
      final reply = data['reply'] as String?;
      if (reply != null &&
          (reply == ChatScopeGuard.refusalReply ||
              reply == ChatScopeGuard.clarificationReply ||
              ChatScopeGuard.classify(reply) == ChatScope.outOfScope)) {
        return ChatReplyResult(
          text: reply == ChatScopeGuard.clarificationReply
              ? ChatScopeGuard.clarificationReply
              : ChatScopeGuard.refusalReply,
        );
      }
      if (reply != null &&
          reply.trim().isNotEmpty &&
          !reply.contains('bận xíu') &&
          !reply.contains('chưa hiểu câu hỏi') &&
          !reply.startsWith('Error:') &&
          !reply.contains('error_')) {
        return ChatReplyResult(
          text: reply.trim(),
          attachedVocab: _findVocabForDisplay(originalMessage),
        );
      }
    }
    return null;
  }

  /// Gửi tin nhắn đến Edge Function chat-tutor và nhận phản hồi từ AI
  Future<ChatReplyResult> sendMessage({
    required String message,
    ChatContext? context,
    List<ChatMessage> history = const [],
    bool isQuickSuggestion = false,
  }) async {
    final turn = await _conversationTurn(
      message,
      history,
      isQuickSuggestion: isQuickSuggestion,
    );
    if (turn.reply != null) return turn.reply!;
    if (isQuickSuggestion && quickSuggestions.contains(message.trim())) {
      return _generateSmartPedagogicalReply(
        message,
        context,
        subject: turn.subject,
        history: history,
      );
    }
    final supabase = SupabaseService.instance;
    String? userId;
    if (supabase.isOfflineDemoMode || !supabase.isConfigured) {
      userId = 'demo_student';
    } else {
      try {
        userId = supabase.client.auth.currentUser?.id;
      } catch (_) {
        userId = 'demo_student';
      }
    }

    // 1. Nếu ở chế độ Offline Demo Mode hoặc chưa cấu hình Supabase -> Trả lời thông minh cục bộ
    if (supabase.isOfflineDemoMode || !supabase.isConfigured) {
      await Future.delayed(const Duration(milliseconds: 450));
      return await _generateSmartPedagogicalReply(
        message,
        context,
        subject: turn.subject,
        history: history,
      );
    }

    // Đóng gói tối đa 8 tin nhắn gần nhất cho hội thoại đa lượt
    final recentHistory = history
        .where((m) => m.id != 'welcome' && m.text.trim().isNotEmpty)
        .toList();
    final trimmedHistory = recentHistory.length > 8
        ? recentHistory.sublist(recentHistory.length - 8)
        : recentHistory;
    final serializedHistory = trimmedHistory
        .map((m) => {'role': m.isUser ? 'user' : 'model', 'text': m.text})
        .toList();

    // 2. Gọi Edge Function chat-tutor trên Supabase
    try {
      final response = await supabase.client.functions
          .invoke(
            'chat-tutor',
            body: {
              'userId': userId,
              'message': message,
              'history': serializedHistory,
              'context': context == null
                  ? null
                  : {'screenName': context.screenName, 'data': context.data},
            },
          )
          .timeout(const Duration(seconds: 10));

      final remoteReply = parseRemoteReply(
        response.status,
        response.data,
        message,
      );
      if (remoteReply != null) {
        return remoteReply;
      }

      // Nếu function trả về lỗi hoặc phản hồi rỗng -> Fallback mượt sang Local Engine
      return await _generateSmartPedagogicalReply(
        message,
        context,
        subject: turn.subject,
        history: history,
      );
    } catch (e) {
      debugPrint(
        'Error invoking chat-tutor: $e. Fallback to smart pedagogical response.',
      );
      return await _generateSmartPedagogicalReply(
        message,
        context,
        subject: turn.subject,
        history: history,
      );
    }
  }

  @visibleForTesting
  Future<ChatReplyResult> generateOfflineReplyForTest(
    String message, {
    ChatContext? context,
    List<ChatMessage> history = const [],
  }) async {
    final turn = await _conversationTurn(message, history);
    if (turn.reply != null) return Future.value(turn.reply!);
    return _generateSmartPedagogicalReply(
      message,
      context,
      subject: turn.subject,
      history: history,
    );
  }

  static const Map<String, String> _wordEmojis = {
    'dog': '🐶',
    'cat': '🐱',
    'lion': '🦁',
    'elephant': '🐘',
    'monkey': '🐵',
    'rabbit': '🐰',
    'bear': '🐻',
    'tiger': '🐯',
    'sheep': '🐑',
    'pig': '🐷',
    'apple': '🍎',
    'banana': '🍌',
    'orange': '🍊',
    'watermelon': '🍉',
    'strawberry': '🍓',
    'grape': '🍇',
    'mango': '🥭',
    'pineapple': '🍍',
    'peach': '🍑',
    'cherry': '🍒',
    'carrot': '🥕',
    'tomato': '🍅',
    'potato': '🥔',
    'corn': '🌽',
    'broccoli': '🥦',
    'pumpkin': '🎃',
    'onion': '🧅',
    'cucumber': '🥒',
    'mushroom': '🍄',
    'pea': '🫛',
    'car': '🚗',
    'airplane': '✈️',
    'train': '🚂',
    'bicycle': '🚲',
    'ship': '🚢',
    'helicopter': '🚁',
    'bus': '🚌',
    'truck': '🚚',
    'rocket': '🚀',
    'motorbike': '🏍️',
    'book': '📖',
    'pen': '🖊️',
    'pencil': '✏️',
    'backpack': '🎒',
    'eraser': '🧽',
    'ruler': '📏',
    'scissors': '✂️',
    'globe': '🌍',
    'desk': '🪑',
    'chair': '💺',
    'sofa': '🛋️',
    'bed': '🛏️',
    'table': '🪑',
    'lamp': '💡',
    'clock': '⏰',
    'key': '🔑',
    'cup': '🥤',
    'door': '🚪',
    'window': '🪟',
    'mirror': '🪞',
    'sun': '☀️',
    'moon': '🌙',
    'star': '⭐',
    'cloud': '☁️',
    'rainbow': '🌈',
    'tree': '🌳',
    'flower': '🌸',
    'rain': '🌧️',
    'snow': '❄️',
    'wind': '🌬️',
    'astronaut': '👩‍🚀',
    'spaceship': '🛸',
    'earth': '🌍',
    'mars': '🪐',
    'rover': '🤖',
    'ufo': '🛸',
    'telescope': '🔭',
    'satellite': '🛰️',
    'meteor': '☄️',
    'spacesuit': '🧑‍🚀',
    'fish': '🐟',
    'shark': '🦈',
    'whale': '🐋',
    'dolphin': '🐬',
    'octopus': '🐙',
    'crab': '🦀',
    'starfish': '⭐',
    'turtle': '🐢',
    'seahorse': '🧜',
    'jellyfish': '🪼',
    'soccer': '⚽',
    'basketball': '🏀',
    'kite': '🪁',
    'slide': '🛝',
    'balloon': '🎈',
    'doll': '🪆',
    'teddy': '🧸',
    'robot': '🤖',
    'yo-yo': '🪀',
    'swing': '🎠',
    'shirt': '👕',
    'pants': '👖',
    'dress': '👗',
    'hat': '🧢',
    'shoes': '👟',
    'socks': '🧦',
    'jacket': '🧥',
    'glasses': '👓',
    'scarf': '🧣',
    'boots': '🥾',
    'bread': '🍞',
    'milk': '🥛',
    'ice cream': '🍦',
    'lollipop': '🍭',
    'cake': '🎂',
    'pizza': '🍕',
    'egg': '🥚',
    'cheese': '🧀',
    'burger': '🍔',
    'juice': '🧃',
  };

  static const List<_TopicSpec> _topicSpecs = [
    _TopicSpec(
      categoryId: 'fruits',
      defaultTitleVi: 'Hoa Quả',
      titleEn: 'Fruits',
      defaultEmoji: '🍎',
      keywords: ['hoa qua', 'trai cay', 'fruit'],
      requireListIntent: false,
      tip:
          'Bạn thích ăn quả gì nhất? Hãy thử nói câu *"I like apples / bananas"* để luyện tập nhé!',
    ),
    _TopicSpec(
      categoryId: 'vegatable',
      defaultTitleVi: 'Rau Củ',
      titleEn: 'Vegetables',
      defaultEmoji: '🥕',
      keywords: ['rau cu', 'rau qua', 'loai rau', 'vegetable', 'vegatable'],
      requireListIntent: false,
      tip:
          'Ăn nhiều rau củ giúp cơ thể khỏe mạnh! Thử đặt câu *"I eat carrots and broccoli"* nhé!',
    ),
    _TopicSpec(
      categoryId: 'Transportation',
      defaultTitleVi: 'Phương Tiện Giao Thông',
      titleEn: 'Transportation',
      defaultEmoji: '🚗',
      keywords: ['phuong tien', 'xe co', 'giao thong', 'transport', 'vehicle'],
      requireListIntent: false,
      tip:
          'Hàng ngày bạn đến trường bằng phương tiện gì? Thử nói *"I go to school by bus / bicycle"* nhé!',
    ),
    _TopicSpec(
      categoryId: 'school',
      defaultTitleVi: 'Đồ Dùng Học Tập & Trường Học',
      titleEn: 'School Supplies',
      defaultEmoji: '🎒',
      keywords: ['do dung hoc tap', 'dung cu hoc tap'],
      listOnlyKeywords: ['truong hoc', 'lop hoc', 'school'],
      requireListIntent: false,
      tip:
          'Hãy nhìn vào góc học tập của bạn và gọi tên từng đồ vật bằng tiếng Anh nhé!',
    ),
    _TopicSpec(
      categoryId: 'home',
      defaultTitleVi: 'Đồ Vật Trong Nhà & Gia Đình',
      titleEn: 'Home & Family',
      defaultEmoji: '🏠',
      keywords: ['do dung trong nha', 'do vat trong nha', 'noi that'],
      listOnlyKeywords: [
        'gia dinh',
        'ngoi nha',
        'trong nha',
        'home',
        'furniture',
      ],
      requireListIntent: false,
      tip:
          'Bạn hãy đi quanh căn phòng và đọc to tên 3 đồ vật bằng tiếng Anh nhé!',
    ),
    _TopicSpec(
      categoryId: 'space',
      defaultTitleVi: 'Vũ Trụ',
      titleEn: 'Space & Planets',
      defaultEmoji: '🚀',
      keywords: [
        'vu tru',
        'hanh tinh',
        'khong gian',
        'phi hanh',
        'space',
        'planet',
      ],
      requireListIntent: true,
      tip:
          'Bạn có mơ ước trở thành phi hành gia (**Astronaut**) không? Hãy đọc to từ đó 3 lần nhé!',
    ),
    _TopicSpec(
      categoryId: 'toy',
      defaultTitleVi: 'Đồ Chơi',
      titleEn: 'Toys',
      defaultEmoji: '🧸',
      keywords: ['do choi', 'tro choi', 'toy'],
      requireListIntent: true,
      tip:
          'Món đồ chơi yêu thích của bạn là gì? Thử nói *"My favorite toy is robot"* nhé!',
    ),
    _TopicSpec(
      categoryId: 'clothing',
      defaultTitleVi: 'Trang Phục',
      titleEn: 'Clothing',
      defaultEmoji: '👕',
      keywords: ['trang phuc', 'quan ao', 'vay ao', 'clothing', 'clothes'],
      requireListIntent: true,
      tip:
          'Hôm nay bạn đang mặc trang phục gì? Thử nói *"I am wearing a shirt / hat"* nhé!',
    ),
    _TopicSpec(
      categoryId: 'food',
      defaultTitleVi: 'Món Ăn',
      titleEn: 'Food & Drinks',
      defaultEmoji: '🍕',
      keywords: ['mon an', 'do an', 'thuc an', 'bua an', 'food'],
      requireListIntent: true,
      tip:
          'Món ăn nào bạn thích nhất? Thử nói câu *"I love pizza and ice cream"* nhé!',
    ),
    _TopicSpec(
      categoryId: 'nature',
      defaultTitleVi: 'Thiên Nhiên',
      titleEn: 'Nature',
      defaultEmoji: '🌈',
      keywords: ['thien nhien', 'hien tuong tu nhien', 'nature'],
      requireListIntent: true,
      tip:
          'Mỗi sáng thức dậy, bạn thử nhìn ra cửa sổ xem hôm nay trời nắng (**Sun**) hay mưa (**Rain**) nhé!',
    ),
  ];

  bool _containsWholeWord(String text, String word) {
    if (word.isEmpty) return false;
    return RegExp(r'(^|\s+)' + RegExp.escape(word) + r'(\s+|$)').hasMatch(text);
  }

  /// Tìm VocabItem tương ứng với truy vấn ngắn hoặc tên tiếng Anh đã giải nghĩa (để hiển thị ảnh + loa)
  VocabItem? _findVocabForDisplay(String rawMessage) {
    final trimmed = rawMessage.trim();
    if (trimmed.isEmpty) return null;

    final unaccented = normalizeCommonTypos(
      removeDiacritics(trimmed.toLowerCase()),
    );
    if (unaccented.contains('vi du') ||
        unaccented.contains('ke ten') ||
        unaccented.contains('liet ke') ||
        unaccented.contains('cac loai') ||
        unaccented.contains('danh sach')) {
      return null;
    }

    final restored = restoreVietnameseAccents(trimmed);
    final extracted =
        _extractTranslationTarget(restored) ??
        _extractTranslationTarget(trimmed) ??
        _extractPatternTarget(restored.toLowerCase());
    final target = (extracted ?? restored).toLowerCase().trim();
    final targetUnacc = removeDiacritics(target);
    final isShort = target.split(RegExp(r'\s+')).length <= 3;

    // Kiểm tra xem cụm này có trong _commonExtendedDict để ánh xạ sang từ tiếng Anh chuẩn
    for (final entry in _commonExtendedDict.entries) {
      final key = entry.key;
      final keyUnacc = removeDiacritics(key);
      if (key == target ||
          keyUnacc == targetUnacc ||
          (isShort &&
              (_containsWholeWord(target, key) ||
                  _containsWholeWord(targetUnacc, keyUnacc)))) {
        final enLower = entry.value[0].toLowerCase();
        final linked = _findVocabByEnOrVi(
          enLower,
          enLower,
          allowWordBoundary: false,
        );
        if (linked != null) return linked;
      }
    }

    return _findVocabByEnOrVi(
      target,
      targetUnacc,
      allowWordBoundary: isShort || extracted != null,
    );
  }

  VocabItem? _findVocabByEnOrVi(
    String queryLower,
    String queryUnaccented, {
    required bool allowWordBoundary,
  }) {
    // Ưu tiên khớp chính xác tiếng Anh hoặc tiếng Việt trước
    for (final item in _vocabItems) {
      final enLower = item.en.trim().toLowerCase();
      final viLower = item.vi.trim().toLowerCase();
      final viUnacc = removeDiacritics(viLower);
      if (enLower == queryUnaccented ||
          viLower == queryLower ||
          viUnacc == queryUnaccented) {
        return item;
      }
    }

    if (!allowWordBoundary) return null;

    // Khớp theo ranh giới từ nguyên vẹn (tránh trùng chuỗi con như 'bằng' chứa 'bạn')
    for (final item in _vocabItems) {
      final enLower = item.en.trim().toLowerCase();
      final viLower = item.vi.trim().toLowerCase();
      final viUnacc = removeDiacritics(viLower);
      if (_containsWholeWord(queryUnaccented, enLower) ||
          (viLower.isNotEmpty &&
              (_containsWholeWord(queryLower, viLower) ||
                  _containsWholeWord(queryUnaccented, viUnacc)))) {
        return item;
      }
    }
    return null;
  }

  String _formatDynamicTopicReply({
    required String titleVi,
    required String titleEn,
    required String emoji,
    required List<VocabItem> items,
    required String tip,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        'Dưới đây là các từ vựng chủ đề **$titleVi** (**$titleEn**) trong tiếng Anh dành cho bạn nè: $emoji✨\n',
      );

    final previewItems = items.take(10).toList();
    for (var i = 0; i < previewItems.length; i++) {
      final item = previewItems[i];
      final wordEmoji = _wordEmojis[item.en.trim().toLowerCase()] ?? emoji;
      final ipa = (item.transcription != null && item.transcription!.isNotEmpty)
          ? ' (${item.transcription})'
          : '';
      buffer.writeln('${i + 1}. $wordEmoji **${item.en}**$ipa - *${item.vi}*');
      if (item.example != null && item.example!.isNotEmpty) {
        buffer.writeln('   • Ví dụ: *"${item.example}"*');
      }
      buffer.writeln();
    }

    buffer.write('💡 **Mẹo học tập:** $tip 🌟');
    return buffer.toString();
  }

  /// Xử lý các câu hỏi xin ví dụ, liệt kê từ vựng theo chủ đề (lấy động 12 chủ đề từ VocabSyncService)
  String? _handleTopicExamplesQuery(
    String rawMessage,
    String lowerRestored,
    String unaccented,
  ) {
    final isAskingExamples =
        unaccented.contains('vi du') ||
        unaccented.contains('ke ten') ||
        unaccented.contains('liet ke') ||
        unaccented.contains('cac loai') ||
        unaccented.contains('nhung loai') ||
        unaccented.contains('cac con') ||
        unaccented.contains('nhung con') ||
        unaccented.contains('cac mon') ||
        unaccented.contains('nhung mon') ||
        unaccented.contains('cac do') ||
        unaccented.contains('nhung do') ||
        unaccented.contains('danh sach') ||
        unaccented.contains('cu the') ||
        unaccented.contains('cho biet') ||
        unaccented.contains('tu vung') ||
        unaccented.contains('chu de') ||
        unaccented.contains('co gi');

    // 1. CHỦ ĐỀ ĐẶC THÙ: ĐỘNG VẬT TRÊN CẠN
    final isLandAnimals =
        unaccented.contains('tren can') ||
        unaccented.contains('o tren can') ||
        unaccented.contains('dong vat tren can') ||
        unaccented.contains('con vat tren can') ||
        unaccented.contains('land animal') ||
        (_containsWholeWord(unaccented, 'can') &&
            (unaccented.contains('dong vat') ||
                unaccented.contains('con vat')));

    if (isLandAnimals) {
      return 'Dưới đây là các loài động vật sống trên cạn (**Land Animals**) quen thuộc và sinh động trong tiếng Anh dành cho bạn nè: 🦁🐘🦒✨\n\n'
          '1. 🦁 **Lion** (/ˈlaɪ.ən/) - *Sư tử*\n'
          '   • Ví dụ: *"The majestic lion rests under the big shady tree."*\n'
          '   *(Chú sư tử oai phong nghỉ ngơi dưới bóng cây lớn.)*\n\n'
          '2. 🐘 **Elephant** (/ˈel.ɪ.fənt/) - *Con voi*\n'
          '   • Ví dụ: *"The gentle elephant sprays cool water with its trunk."*\n'
          '   *(Chú voi hiền lành dùng chiếc vòi dài phun nước mát rượi.)*\n\n'
          '3. 🦒 **Giraffe** (/dʒɪˈrɑːf/) - *Hươu cao cổ*\n'
          '   • Ví dụ: *"The tall giraffe reaches tender leaves on top of tall trees."*\n'
          '   *(Chú hươu cao cổ vươn tới những chiếc lá non trên ngọn cây cao.)*\n\n'
          '4. 🦓 **Zebra** (/ˈzeb.rə/) - *Ngựa vằn*\n'
          '   • Ví dụ: *"Zebras run together in the vast grassy savanna."*\n'
          '   *(Những chú ngựa vằn cùng nhau chạy trên thảo nguyên cỏ bạt ngàn.)*\n\n'
          '5. 🐵 **Monkey** (/ˈmʌŋ.ki/) - *Con khỉ*\n'
          '   • Ví dụ: *"The playful monkey swings skillfully through branches."*\n'
          '   *(Chú khỉ tinh nghịch đu thoăn thoắt qua các cành cây.)*\n\n'
          '6. 🐯 **Tiger** (/ˈtaɪ.ɡər/) - *Con hổ*\n'
          '   • Ví dụ: *"The tiger moves silently across the dense forest."*\n'
          '   *(Chú hổ di chuyển nhẹ nhàng, êm ái xuyên qua cánh rừng rậm.)*\n\n'
          '7. 🐻 **Bear** (/beər/) - *Con gấu*\n'
          '   • Ví dụ: *"The big brown bear loves sweet honey."*\n'
          '   *(Chú gấu nâu to lớn rất thích món mật ong ngọt ngào.)*\n\n'
          '8. 🦘 **Kangaroo** (/ˌkæŋ.ɡərˈuː/) - *Chuột túi*\n'
          '   • Ví dụ: *"The kangaroo carries her little baby in her pouch."*\n'
          '   *(Chuột túi mẹ âu yếm chở chú chuột túi con trong chiếc túi nhỏ.)*\n\n'
          '9. 🐰 **Rabbit** (/ˈræb.ɪt/) - *Con thỏ*\n'
          '   • Ví dụ: *"The lovely white rabbit hops fast across the meadow."*\n'
          '   *(Chú thỏ trắng xinh xắn nhảy thoăn thoắt trên đồng cỏ.)*\n\n'
          '10. 🐺 **Wolf** (/wʊlf/) - *Chó sói*\n'
          '   • Ví dụ: *"The grey wolf runs gracefully across the hills."*\n'
          '   *(Chú chó sói xám sải bước dũng mãnh qua những ngọn đồi.)*\n\n'
          '💡 **Mẹo học tập:** Bạn yêu thích loài động vật trên cạn nào nhất? Thử đọc to từ tiếng Anh đó 3 lần để ghi nhớ thật lâu nhé! 🌟🐾';
    }

    // 2. CHỦ ĐỀ: ĐỘNG VẬT DƯỚI BIỂN / ĐẠI DƯƠNG (Động từ VocabSyncService category: 'sea')
    final isSeaQuery =
        !isLandAnimals &&
        (unaccented.contains('duoi bien') ||
            unaccented.contains('o bien') ||
            unaccented.contains('duoi nuoc') ||
            unaccented.contains('sinh vat bien') ||
            unaccented.contains('bien ca') ||
            unaccented.contains('dai duong') ||
            unaccented.contains('sea animal') ||
            unaccented.contains('ocean') ||
            ((RegExp(r'\bbien\b').hasMatch(unaccented) ||
                    _containsWholeWord(unaccented, 'sea')) &&
                (unaccented.contains('dong vat') ||
                    unaccented.contains('con vat') ||
                    isAskingExamples)));

    if (isSeaQuery) {
      final seaItems = _getVocabForCategory('sea');
      if (seaItems.isNotEmpty) {
        return _formatDynamicTopicReply(
          titleVi: 'Động vật dưới biển',
          titleEn: 'Sea Animals',
          emoji: '🌊🐬',
          items: seaItems,
          tip:
              'Bạn thích sinh vật biển nào nhất? Hãy thử đọc to từ tiếng Anh đó 3 lần để ghi nhớ thật lâu nhé!',
        );
      }
    }

    // 3. CHỦ ĐỀ: ĐỘNG VẬT / THÚ CƯNG (Động từ VocabSyncService category: 'animal')
    final isAnimalQuery =
        (unaccented.contains('dong vat') ||
            unaccented.contains('con vat') ||
            unaccented.contains('thu cung') ||
            unaccented.contains('animal')) &&
        (isAskingExamples ||
            unaccented.contains('cu the') ||
            unaccented.contains('cac loai'));

    if (isAnimalQuery) {
      final animalItems = _getVocabForCategory('animal');
      if (animalItems.isNotEmpty) {
        return _formatDynamicTopicReply(
          titleVi: 'Động Vật',
          titleEn: 'Animals',
          emoji: '🐶🦁',
          items: animalItems,
          tip:
              'Bạn hãy chọn ra 3 loài vật yêu thích và bấm nút Loa để luyện phát âm thật chuẩn cùng HocDi nhé!',
        );
      }
    }

    // 4. CÁC CHỦ ĐỀ ĐỘNG KHÁC TỪ VOCAB_CONFIG (Hoa quả, Rau củ, Phương tiện, Trường học, Gia đình, Vũ trụ, Đồ chơi, Trang phục, Món ăn, Thiên nhiên)
    final hasAnyTopicTrigger =
        isAskingExamples || unaccented.contains('tieng anh');
    for (final spec in _topicSpecs) {
      final matchesDirect = spec.keywords.any((k) => unaccented.contains(k));
      final matchesListOnly = spec.listOnlyKeywords.any(
        (k) => unaccented.contains(k),
      );

      final triggered =
          (matchesDirect &&
              (spec.requireListIntent
                  ? isAskingExamples
                  : hasAnyTopicTrigger)) ||
          (matchesListOnly && isAskingExamples);

      if (triggered) {
        final items = _getVocabForCategory(spec.categoryId);
        if (items.isNotEmpty) {
          // Ưu tiên tên/emoji từ topics của VocabSyncService nếu đã đồng bộ từ Cloud
          String titleVi = spec.defaultTitleVi;
          String emoji = spec.defaultEmoji;
          try {
            final cloudTopics = VocabSyncService.instance.topics;
            for (final t in cloudTopics) {
              if ((t['id'] ?? '').toString().toLowerCase() ==
                  spec.categoryId.toLowerCase()) {
                final tTitle = (t['title'] ?? '').toString().trim();
                final tEmoji = (t['emoji'] ?? '').toString().trim();
                if (tTitle.isNotEmpty) titleVi = tTitle;
                if (tEmoji.isNotEmpty) emoji = tEmoji;
                break;
              }
            }
          } catch (_) {}

          return _formatDynamicTopicReply(
            titleVi: titleVi,
            titleEn: spec.titleEn,
            emoji: emoji,
            items: items,
            tip: spec.tip,
          );
        }
      }
    }

    // 5. CHỦ ĐỀ: MÀU SẮC
    if (unaccented.contains('mau sac') ||
        (unaccented.contains('mau') && isAskingExamples)) {
      return 'Dưới đây là các màu sắc rực rỡ (**Colors**) trong tiếng Anh dành cho bạn nè: 🎨🌈✨\n\n'
          '1. 🔴 **Red** (/red/) - *Màu đỏ*\n'
          '2. 🔵 **Blue** (/bluː/) - *Màu xanh dương*\n'
          '3. 🟢 **Green** (/ɡriːn/) - *Màu xanh lá cây*\n'
          '4. 🟡 **Yellow** (/ˈjel.əʊ/) - *Màu vàng*\n'
          '5. 🟠 **Orange** (/ˈɒr.ɪndʒ/) - *Màu cam*\n'
          '6. 🟣 **Purple** (/ˈpɜː.pəl/) - *Màu tím*\n'
          '7. 🌸 **Pink** (/pɪŋk/) - *Màu hồng*\n'
          '8. ⚫ **Black** (/blæk/) - *Màu đen*\n'
          '9. ⚪ **White** (/waɪt/) - *Màu trắng*\n\n'
          '💡 **Mẹo học tập:** Màu sắc bạn yêu thích nhất là gì? Thử nói *"My favorite color is blue"* nhé! ✨';
    }

    return null;
  }

  String _trimTranslationPunctuation(String value) => value
      .replaceAll(
        RegExp(
          r"""^[\s"'“”‘’«»()\[\]:;,.!?\-—]+|[\s"'“”‘’«»()\[\]:;,.!?\-—]+$""",
        ),
        '',
      )
      .trim();

  String? _extractPatternTarget(String message) {
    // Every pattern has exactly one capture: the payload, never an optional suffix.
    const language =
        r'(?:(?:tiếng|tieng|tirng|teing|biếng|bieng|tiéng)\s+(?:anh|việt|viet)|english|vietnamese)';
    const direction =
        r'(?:(?:ở|o)\s+(?:trong\s+)?|(?:trong|bằng|bang|sang|qua|ra|to|into)\s+)?';
    const question =
        r'(?:(?:(?:có|co)\s+)?(?:nghĩa|nghia)\s+(?:là|la)\s+(?:gì|gi)|(?:là|la)\s+(?:gì|gi)|(?:(?:viết|viet|nói|noi)\s+)?(?:như thế nào|nhu the nao|thế nào|the nao|sao))(?:\s+(?:vậy|vay|nhỉ|nhi|nhé|nhe|ạ|a))?';
    final patterns = [
      r'^(?:nghĩa|nghia|từ|tu|câu|cau)\s+' +
          language +
          r'(?:\s+(?:của|cua))?(?:\s+(?:từ|tu|câu|cau|đoạn|doan))?\s*[:—-]?\s+(.+?)(?:\s+' +
          question +
          r')?$',
      r'^(?:(?:hãy|hay|vui lòng|vui long|làm ơn|lam on|bạn ơi|ban oi)\s+)?(?:dịch|dich|translate)(?:\s+(?:giúp|giup|cho))?(?:\s+(?:mình|minh|tôi|toi|em))?(?:\s+(?:câu|cau|từ|tu|đoạn|doan)(?:\s+(?:này|nay|sau|dưới đây|duoi day))?)?(?:\s*[:—-]\s*|\s+)(.+)$',
      r'^(?:' +
          direction +
          language +
          r')\s*[:—-]?\s+(?:(?:từ|tu|câu|cau)\s+)?(.+)$',
      r'^(.+?)\s+(?:(?:dịch|dich|translate|viết|viet|nói|noi)(?:\s+(?:như thế nào|nhu the nao|thế nào|the nao|sao))?\s+)?' +
          direction +
          language +
          r'(?:\s+' +
          question +
          r')?$',
      r'^(.+?)\s+' + question + r'$',
      r'^(?:từ|tu|câu|cau)\s+(.+)$',
    ].map((pattern) => RegExp(pattern, caseSensitive: false)).toList();

    var candidate = _trimTranslationPunctuation(message);
    var extracted = false;
    for (var pass = 0; pass < 4; pass++) {
      var changed = false;
      for (final pattern in patterns) {
        final match = pattern.firstMatch(candidate);
        final payload = match?.group(1);
        if (payload == null) continue;
        final cleaned = _trimTranslationPunctuation(payload);
        if (cleaned.isEmpty || cleaned == candidate) continue;
        candidate = cleaned;
        extracted = changed = true;
        break;
      }
      if (!changed) break;
    }
    return extracted && candidate.isNotEmpty ? candidate : null;
  }

  ChatReplyResult? _lookupExtendedDict(
    String queryTarget,
    String queryTargetUnaccented, {
    required bool allowWordBoundary,
  }) {
    for (final entry in _commonExtendedDict.entries) {
      final key = entry.key;
      final keyUnaccented = removeDiacritics(key);
      final isEnglishMatch =
          entry.value[0].toLowerCase() == queryTargetUnaccented;
      final isExactMatch =
          (key == queryTarget ||
          keyUnaccented == queryTargetUnaccented ||
          isEnglishMatch);
      final isWordBoundaryMatch =
          allowWordBoundary &&
          (_containsWholeWord(queryTarget, key) ||
              _containsWholeWord(queryTargetUnaccented, keyUnaccented));

      if (isExactMatch || isWordBoundaryMatch) {
        final en = entry.value[0];
        final trans = entry.value[1];
        final exEn = entry.value[2];
        final exVi = entry.value[3];
        final linkedVocab = _findVocabByEnOrVi(
          en.toLowerCase(),
          en.toLowerCase(),
          allowWordBoundary: false,
        );

        if (isEnglishMatch) {
          return ChatReplyResult(
            text:
                '🔤 **$en** (Phiên âm: *$trans*)\n'
                '📖 Nghĩa tiếng Việt: **$key**\n\n'
                '🌟 **Ví dụ:** *"$exEn"*\n'
                'Dịch nghĩa: *"$exVi"*',
            attachedVocab: linkedVocab,
          );
        }

        final text =
            'Trong tiếng Anh, **${key.substring(0, 1).toUpperCase()}${key.substring(1)}** là:\n\n'
            '🔤 **$en** (Phiên âm: *$trans*)\n'
            '📖 Ý nghĩa: **${key.substring(0, 1).toUpperCase()}${key.substring(1)}**\n\n'
            '🌟 **Ví dụ minh họa sinh động:**\n'
            '• Tiếng Anh: *"$exEn"*\n'
            '• Dịch nghĩa: *"$exVi"*\n\n'
            '💡 **Mẹo học tập:** Bạn hãy luyện đọc to câu ví dụ 3 lần để khắc sâu vào trí nhớ nhé! HocDi tin bạn làm được! 🌟';

        return ChatReplyResult(text: text, attachedVocab: linkedVocab);
      }
    }
    return null;
  }

  ChatReplyResult _formatVocabItemReply(
    VocabItem item, {
    required bool queriedByEnglish,
  }) {
    final enCap = item.en.isNotEmpty
        ? '${item.en.substring(0, 1).toUpperCase()}${item.en.substring(1)}'
        : item.en;
    final trans = item.transcription?.trim() ?? '';
    final ex = item.example?.trim() ?? '';

    final buffer = StringBuffer();
    if (queriedByEnglish) {
      buffer.write('Từ vựng bạn cần tìm là:\n\n🔤 **$enCap**');
      if (trans.isNotEmpty) buffer.write(' (Phiên âm: *$trans*)');
      buffer.write('\n📖 Ý nghĩa: **${item.vi}**\n\n');
      if (ex.isNotEmpty) {
        buffer.write('🌟 **Ví dụ minh họa:**\n• Tiếng Anh: *"$ex"*\n\n');
      }
      buffer.write(
        '💡 **Mẹo học tập:** Bạn hãy bấm nút Loa để nghe và phát âm từ **$enCap** thật to và rõ ràng nhé! 🌟',
      );
    } else {
      buffer.write('Trong tiếng Anh, **${item.vi}** là:\n\n🔤 **$enCap**');
      if (trans.isNotEmpty) buffer.write(' (Phiên âm: *$trans*)');
      buffer.write('\n📖 Ý nghĩa: **${item.vi}**\n\n');
      if (ex.isNotEmpty) {
        buffer.write('🌟 **Ví dụ minh họa:**\n• Tiếng Anh: *"$ex"*\n\n');
      }
      buffer.write(
        '💡 **Mẹo học tập:** Bạn hãy ghi từ này vào sổ tay từ vựng và bấm nút Loa để luyện phát âm nhé! ✨',
      );
    }

    return ChatReplyResult(text: buffer.toString(), attachedVocab: item);
  }

  ChatReplyResult? _lookupSyncedVocab(
    String queryTarget,
    String queryTargetUnaccented, {
    required bool allowWordBoundary,
  }) {
    final matched = _findVocabByEnOrVi(
      queryTarget,
      queryTargetUnaccented,
      allowWordBoundary: allowWordBoundary,
    );
    if (matched == null) return null;

    final enLower = matched.en.trim().toLowerCase();
    final queriedByEnglish =
        enLower == queryTargetUnaccented ||
        (allowWordBoundary &&
            _containsWholeWord(queryTargetUnaccented, enLower));
    return _formatVocabItemReply(matched, queriedByEnglish: queriedByEnglish);
  }

  /// Phản hồi sư phạm ảo thông minh, luôn đưa ra định nghĩa và ví dụ minh họa sinh động
  Future<ChatReplyResult> _generateSmartPedagogicalReply(
    String rawMessage,
    ChatContext? context, {
    _StudySubject subject = _StudySubject.none,
    List<ChatMessage> history = const [],
  }) async {
    final scopeReply = ChatScopeGuard.replyFor(rawMessage);
    if (scopeReply != null) return ChatReplyResult(text: scopeReply);
    final lowerRaw = rawMessage.toLowerCase().trim();
    final unaccented = normalizeCommonTypos(removeDiacritics(lowerRaw));
    final restoredMessage = restoreVietnameseAccents(rawMessage);
    final lowerRestored = restoredMessage.toLowerCase().trim();

    // 0. XỬ LÝ YÊU CẦU CHO VÍ DỤ / LIỆT KÊ TỪ VỰNG THEO CHỦ ĐỀ (12 chủ đề động + động vật trên cạn + màu sắc)
    final topicReply = _handleTopicExamplesQuery(
      rawMessage,
      lowerRestored,
      unaccented,
    );
    if (topicReply != null) {
      return ChatReplyResult(text: topicReply);
    }

    if (subject != _StudySubject.english) {
      // 1. GIẢI THÍCH KHÁI NIỆM TOÁN HỌC KÈM VÍ DỤ MINH HỌA
      if (unaccented.contains('phep cong') ||
          unaccented.contains('cong la gi')) {
        return const ChatReplyResult(
          text:
              '**Phép cộng (+)** trong toán học là thao tác gộp hai hoặc nhiều nhóm đồ vật lại với nhau để biết có tất cả bao nhiêu bạn nhé! 🧮✨\n\n'
              '🌟 **Ví dụ minh họa cụ thể:**\n'
              '• Bạn có **2 quả táo** 🍎🍎 trong rổ.\n'
              '• Mẹ cho bạn thêm **3 quả táo** 🍎🍎🍎 nữa.\n'
              '➡️ Bạn gộp lại và thực hiện phép tính: **2 + 3 = 5** quả táo!\n\n'
              'Bạn hãy thử mở phần Luyện toán trên app để cùng HocDi thực hành thêm nhé! 🎉',
        );
      }

      if (unaccented.contains('phep tru') || unaccented.contains('tru la gi')) {
        return const ChatReplyResult(
          text:
              '**Phép trừ (-)** trong toán học là thao tác bớt đi một số lượng từ nhóm ban đầu để tìm số lượng còn lại bạn nhé! ➖✨\n\n'
              '🌟 **Ví dụ minh họa cụ thể:**\n'
              '• Bạn có **5 chiếc kẹo** 🍬🍬🍬🍬🍬.\n'
              '• Bạn tặng bạn thân **2 chiếc kẹo** 🍬🍬.\n'
              '➡️ Bạn thực hiện phép tính: **5 - 2 = 3** chiếc kẹo còn lại!\n\n'
              'Rất đơn giản và trực quan đúng không nè! Cùng làm thêm nhiều bài toán vui nha! 🌟',
        );
      }

      if (unaccented.contains('phep nhan') ||
          unaccented.contains('nhan la gi')) {
        return const ChatReplyResult(
          text:
              '**Phép nhân (×)** là cách viết ngắn gọn của phép cộng nhiều số giống nhau lặp đi lặp lại bạn nhé! ✖️✨\n\n'
              '🌟 **Ví dụ minh họa cụ thể:**\n'
              '• Bạn có **3 chiếc đĩa**, mỗi đĩa đựng **2 chiếc bánh quy** 🍪🍪.\n'
              '• Thay vì cộng 2 + 2 + 2, bạn tính: **2 × 3 = 6** chiếc bánh quy!\n\n'
              'Bạn có thể vào mini-game Bảng Cửu Chương để cùng HocDi đua top điểm cao nhé! 🚀',
        );
      }

      if (unaccented.contains('hinh vuong') ||
          unaccented.contains('vuong la gi')) {
        return const ChatReplyResult(
          text:
              '**Hình vuông** là hình học khép kín có **4 cạnh dài bằng nhau** và **4 góc vuông** bạn nhé! 🔲\n\n'
              '🌟 **Ví dụ minh họa:**\n'
              '• Viên gạch lát sàn nhà 🧱\n'
              '• Mặt của khối Rubik đồ chơi 🎲\n'
              '• Chiếc bánh chưng ngày Tết 🎋',
        );
      }

      if (unaccented.contains('hinh tron') ||
          unaccented.contains('tron la gi')) {
        return const ChatReplyResult(
          text:
              '**Hình tròn** là hình cong tròn trịa, không có góc hay cạnh nhọn nào bạn nhé! ⚪\n\n'
              '🌟 **Ví dụ minh họa:**\n'
              '• Mặt chiếc đồng hồ treo tường ⏰\n'
              '• Chiếc bánh xe đạp 🚲\n'
              '• Quả bóng đá mà bạn thường chơi ⚽',
        );
      }

      if (unaccented.contains('hinh tam giac') ||
          unaccented.contains('tam giac la gi')) {
        return const ChatReplyResult(
          text:
              '**Hình tam giác** là hình học có đúng **3 cạnh** và **3 góc** bạn nhé! 🔺\n\n'
              '🌟 **Ví dụ minh họa:**\n'
              '• Một miếng bánh pizza cắt lát 🍕\n'
              '• Mái nhà ngói đỏ tươi 🏠\n'
              '• Cây cờ lệnh thể thao 🚩',
        );
      }

      // 2. TÍNH TOÁN PHÉP TÍNH CỤ THỂ KÈM VÍ DỤ MINH HỌA
      final mathRegex = RegExp(
        r'(\d+)\s*([\+\-\*xX×]|cộng|trừ|nhân|cong|tru|nhan)\s*(\d+)',
      );
      final match = mathRegex.firstMatch(lowerRaw);
      if (match != null) {
        final n1 = int.tryParse(match.group(1) ?? '0') ?? 0;
        final rawOp = match.group(2)!.toLowerCase();
        final n2 = int.tryParse(match.group(3) ?? '0') ?? 0;
        int res = 0;
        String opSymbol = '+';

        if (rawOp == '+' || rawOp == 'cộng' || rawOp == 'cong') {
          res = n1 + n2;
          opSymbol = '+';
        } else if (rawOp == '-' || rawOp == 'trừ' || rawOp == 'tru') {
          res = n1 - n2;
          opSymbol = '-';
        } else {
          res = n1 * n2;
          opSymbol = '×';
        }

        final example = switch (opSymbol) {
          '+' =>
            'Bạn có **$n1 ngôi sao**, nhận thêm **$n2 ngôi sao**. Gộp lại, bạn có **$res ngôi sao**.',
          '-' =>
            n1 >= n2
                ? 'Bạn có **$n1 ngôi sao**, bớt đi **$n2 ngôi sao**. Bạn còn lại **$res ngôi sao**.'
                : 'Không thể bớt **$n2 ngôi sao** từ **$n1 ngôi sao** trong phạm vi số tự nhiên. Hãy kiểm tra lại đề bài nhé.',
          _ =>
            'Có **$n2 nhóm**, mỗi nhóm có **$n1 ngôi sao**. Cộng **$n1** lặp lại **$n2 lần**, ta được **$res ngôi sao**.',
        };

        return ChatReplyResult(
          text:
              'Kết quả của phép tính: **$n1 $opSymbol $n2 = $res** bạn nhé! 🧮✨\n\n'
              '🌟 **Ví dụ minh họa:**\n'
              '• $example\n\n'
              'Bạn tính toán rất cừ khôi, cùng HocDi tiếp tục làm bài tập nhé! 🎉',
        );
      }
    }
    if (subject == _StudySubject.math) return _studyFallback(subject, history);

    // 3. BÓC TÁCH YÊU CẦU DỊCH THUẬT / TRA TỪ VỰNG SANG TIẾNG ANH
    final rawTarget =
        _extractTranslationTarget(restoredMessage) ??
        _extractTranslationTarget(rawMessage);
    if (rawTarget != null) {
      final explicitTranslateTarget = restoreVietnameseAccents(rawTarget);
      final lowTarget = explicitTranslateTarget.toLowerCase();
      final unaccTarget = removeDiacritics(lowTarget);

      // 3.1 Kiểm tra Từ điển mở rộng trước
      final extReply = _lookupExtendedDict(
        lowTarget,
        unaccTarget,
        allowWordBoundary: false,
      );
      if (extReply != null) return extReply;

      // 3.2 Kiểm tra kho 120+ từ vựng đồng bộ từ VocabSyncService
      final vocabReply = _lookupSyncedVocab(
        lowTarget,
        unaccTarget,
        allowWordBoundary: false,
      );
      if (vocabReply != null) return vocabReply;

      // 3.3 Dịch câu trực tuyến với Google Translate Engine (đã khôi phục dấu)
      final toLang =
          RegExp(
            r'(?:sang|qua|ra|bang|to|into)\s+(?:tieng viet|vietnamese)',
          ).hasMatch(unaccented)
          ? 'vi'
          : 'en';
      final translation = await _translateOnline(
        explicitTranslateTarget,
        toLang: toLang,
      );
      if (translation != null && translation.isNotEmpty) {
        final enPhrase =
            translation.substring(0, 1).toUpperCase() +
            translation.substring(1);
        final viPhrase =
            explicitTranslateTarget.substring(0, 1).toUpperCase() +
            explicitTranslateTarget.substring(1);
        final languageName = toLang == 'vi' ? 'tiếng Việt' : 'tiếng Anh';

        return ChatReplyResult(
          text:
              'Bản dịch $languageName là:\n\n'
              '🔤 **"$enPhrase"**\n'
              '📖 Nội dung gốc: **"$viPhrase"**\n\n'
              '💡 **Mẹo học tập:** Bạn hãy luyện đọc to câu **"$enPhrase"** vài lần để luyện ngữ điệu tự nhiên nhé! 🌈🤖',
        );
      }
      return _studyFallback(_StudySubject.english, history);
    }

    // 4. BÓC TÁCH TỪ KHÓA TRA CỨU TỪ VỰNG / DỊCH CÂU
    final extractedTarget = _extractPatternTarget(lowerRestored);
    final String queryTarget = extractedTarget ?? lowerRestored;
    final String queryTargetUnaccented = removeDiacritics(queryTarget);
    final isShortTarget = queryTarget.trim().split(RegExp(r'\s+')).length <= 3;

    // 4.1 Tra cứu trong Từ điển mở rộng (match chính xác hoặc word boundary)
    final extMatch = _lookupExtendedDict(
      queryTarget,
      queryTargetUnaccented,
      allowWordBoundary: extractedTarget != null || isShortTarget,
    );
    if (extMatch != null) return extMatch;

    // 4.2 Tra cứu trong kho dữ liệu đồng bộ từ VocabSyncService (kèm ảnh & phiên âm)
    final vocabMatch = _lookupSyncedVocab(
      queryTarget,
      queryTargetUnaccented,
      allowWordBoundary: extractedTarget != null || isShortTarget,
    );
    if (vocabMatch != null) return vocabMatch;

    // 4.3 Tra cứu Dịch câu trực tuyến (Live Smart Translation)
    final isAskingEnglish =
        unaccented.contains('tieng anh') ||
        unaccented.contains('dich sang') ||
        extractedTarget != null;

    final hasVietnameseIndicators =
        queryTarget != queryTargetUnaccented ||
        unaccented.contains('troi') ||
        unaccented.contains('mua') ||
        unaccented.contains('ngay mai') ||
        unaccented.contains('hom nay') ||
        unaccented.contains('toi') ||
        unaccented.contains('ban') ||
        unaccented.contains('hoc');

    if (subject == _StudySubject.english &&
        (isAskingEnglish || hasVietnameseIndicators)) {
      final translation = await _translateOnline(queryTarget, toLang: 'en');
      if (translation != null && translation.isNotEmpty) {
        final enPhrase =
            translation.substring(0, 1).toUpperCase() +
            translation.substring(1);
        final viPhrase =
            queryTarget.substring(0, 1).toUpperCase() +
            queryTarget.substring(1);

        return ChatReplyResult(
          text:
              'Câu bạn cần diễn đạt trong tiếng Anh là:\n\n'
              '🔤 **"$enPhrase"**\n'
              '📖 Ý nghĩa tiếng Việt: **"$viPhrase"**\n\n'
              '🌟 **Ví dụ minh họa trong giao tiếp:**\n'
              '• *Ví dụ 1:* "$enPhrase, so remember to prepare ahead!"\n'
              '  *(Dịch: $viPhrase, nên bạn nhớ chuẩn bị trước nhé!)*\n'
              '• *Ví dụ 2:* "Everyone is talking about how $translation."\n'
              '  *(Dịch: Mọi người đều đang nói về việc $queryTarget.)*\n\n'
              '💡 **Mẹo học tập:** Bạn hãy luyện đọc to câu **"$enPhrase"** vài lần để luyện ngữ điệu tự nhiên nhé! 🌈🤖',
        );
      }
    }

    // 5. HƯỚNG DẪN CHUNG KHI HỎI VỀ CÁC TRÒ CHƠI HỌC TẬP Ở MÀN HÌNH NGOÀI
    if (unaccented.contains('sudoku')) {
      return const ChatReplyResult(
        text:
            'Trong Sudoku, mỗi hàng ngang, hàng dọc và khối 3×3 đều phải chứa đủ các số từ 1 đến 9 không trùng lặp. Bạn hãy ưu tiên điền những hàng hoặc ô có sẵn nhiều số nhất trước nhé! 🔢✨',
      );
    }

    if (unaccented.contains('word scramble')) {
      return const ChatReplyResult(
        text:
            'Mẹo chơi Word Scramble: Bạn hãy đọc kỹ câu gợi ý và nghe phát âm để đoán nghĩa từ, tìm chữ cái đầu tiên rồi sắp xếp các chữ còn lại theo đúng chính tả nhé! 🧩🌟',
      );
    }

    // 6. LỜI ĐỘNG VIÊN VÀ CHĂM SÓC TINH THẦN
    if (unaccented.contains('dong vien') ||
        unaccented.contains('buon') ||
        unaccented.contains('kho') ||
        unaccented.contains('met') ||
        unaccented.contains('co gang')) {
      return const ChatReplyResult(
        text:
            'Bạn đang làm rất tốt rồi đó! Học tập là một hành trình kỳ diệu, mỗi ngày tiến bộ một chút là bạn đã trở nên thông minh và giỏi giang hơn rồi. HocDi luôn đồng hành cùng bạn, cố lên nhé! 💪💖🌟',
      );
    }

    // 7. CHÀO HỎI & CẢM ƠN
    if (unaccented.contains('chao') ||
        unaccented.contains('hello') ||
        unaccented.contains('hi hocdi') ||
        unaccented.contains('xin chao')) {
      if (subject != _StudySubject.none || history.isNotEmpty) {
        return _studyFallback(subject, history);
      }
      return const ChatReplyResult(
        text:
            'Chào bạn! HocDi hỗ trợ Toán cấp 1 và Tiếng Anh cơ bản. Bạn muốn hỏi bài toán lớp 1–5 hay từ/câu tiếng Anh nào?',
      );
    }

    if (unaccented.contains('cam on') || unaccented.contains('thank')) {
      return const ChatReplyResult(
        text:
            'Không có chi nè! HocDi luôn sẵn lòng giúp bạn. Chúc bạn có một buổi học tập thật nhiều niềm vui và đạt nhiều điểm 10 nhé! 🎉🌟',
      );
    }

    // 8. THỬ DỊCH TỔNG QUÁT NẾU CHƯA KHỚP
    final generalTranslation = subject == _StudySubject.english
        ? await _translateOnline(restoredMessage, toLang: 'en')
        : null;
    if (generalTranslation != null &&
        generalTranslation.isNotEmpty &&
        generalTranslation.toLowerCase() != restoredMessage.toLowerCase()) {
      final enPhrase =
          generalTranslation.substring(0, 1).toUpperCase() +
          generalTranslation.substring(1);
      final viPhrase =
          restoredMessage.substring(0, 1).toUpperCase() +
          restoredMessage.substring(1);

      return ChatReplyResult(
        text:
            'Trong tiếng Anh, **"$viPhrase"** có thể diễn đạt là:\n\n'
            '🔤 **"$enPhrase"**\n\n'
            '🌟 **Ví dụ minh họa:**\n'
            '• Câu ví dụ: *"$enPhrase, as we always practice every day."*\n'
            '• Dịch nghĩa: *"$viPhrase, như chúng mình luôn luyện tập mỗi ngày."*\n\n'
            '💡 **Mẹo học tập:** Bạn hãy đọc to câu tiếng Anh trên để luyện phát âm chuẩn nhé! HocDi luôn ở đây sẵn sàng cùng bạn học tập! 🌟',
      );
    }

    // 9. PHẢN HỒI MẪU HƯỚNG DẪN CÓ VÍ DỤ MINH HỌA
    return _studyFallback(subject, history);
  }
}

class _StudyDiscipline {
  _StudySubject subject = _StudySubject.none;
  _StudySubject pending = _StudySubject.none;
  _StudySubject lastProbe = _StudySubject.none;
  int spamCount = 0;
  int cooldownUntil = 0;

  _StudyDiscipline();
  _StudyDiscipline.fromJson(Map<String, dynamic> json) {
    _StudySubject readSubject(String key) =>
        _StudySubject.values
            .where((value) => value.name == json[key])
            .firstOrNull ??
        _StudySubject.none;
    subject = readSubject('subject');
    pending = readSubject('pending');
    lastProbe = readSubject('lastProbe');
    spamCount = (int.tryParse('${json['spamCount']}') ?? 0).clamp(0, 6);
    cooldownUntil = int.tryParse('${json['cooldownUntil']}') ?? 0;
  }
  void reset() {
    spamCount = 0;
    cooldownUntil = 0;
    pending = lastProbe = _StudySubject.none;
  }

  Map<String, dynamic> toJson() => {
    'subject': subject.name,
    'pending': pending.name,
    'lastProbe': lastProbe.name,
    'spamCount': spamCount,
    'cooldownUntil': cooldownUntil,
  };
}

class _TopicSpec {
  final String categoryId;
  final String defaultTitleVi;
  final String titleEn;
  final String defaultEmoji;
  final List<String> keywords;
  final List<String> listOnlyKeywords;
  final bool requireListIntent;
  final String tip;

  const _TopicSpec({
    required this.categoryId,
    required this.defaultTitleVi,
    required this.titleEn,
    required this.defaultEmoji,
    required this.keywords,
    required this.tip,
    this.listOnlyKeywords = const [],
    this.requireListIntent = false,
  });
}
