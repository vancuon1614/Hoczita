import '../../../core/widgets/hocdi_avatar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/providers/chat_context_provider.dart';
import '../../../core/services/tts_service.dart';
import '../../game/constants/game_content.dart';
import '../services/chat_service.dart';

/// Parse Markdown đơn giản (**in đậm**, *in nghiêng*) thành danh sách TextSpan,
/// an toàn với ký tự '*' đơn lẻ (như phép tính '5 * 3') hoặc dấu chưa đóng.
List<InlineSpan> parseChatMarkdown(String text, TextStyle baseStyle) {
  if (text.isEmpty) return [TextSpan(text: '', style: baseStyle)];

  final pattern = RegExp(
    r'(\*\*(?!\s)[^*\n]+?(?<!\s)\*\*|\*(?!\s)[^*\n]+?(?<!\s)\*)',
  );
  final spans = <InlineSpan>[];
  var currentIndex = 0;

  for (final match in pattern.allMatches(text)) {
    if (match.start > currentIndex) {
      spans.add(
        TextSpan(
          text: text.substring(currentIndex, match.start),
          style: baseStyle,
        ),
      );
    }

    final token = match.group(0)!;
    if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
      spans.add(
        TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
    } else if (token.startsWith('*') &&
        token.endsWith('*') &&
        token.length > 2) {
      spans.add(
        TextSpan(
          text: token.substring(1, token.length - 1),
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    } else {
      spans.add(TextSpan(text: token, style: baseStyle));
    }
    currentIndex = match.end;
  }

  if (currentIndex < text.length) {
    spans.add(TextSpan(text: text.substring(currentIndex), style: baseStyle));
  }

  return spans;
}

class ChatPanel extends ConsumerStatefulWidget {
  final String? initialPrompt;

  const ChatPanel({super.key, this.initialPrompt});

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    String? initialPrompt,
  }) async {
    ref.read(isChatPanelOpenProvider.notifier).state = true;
    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ChatPanel(initialPrompt: initialPrompt),
      );
    } finally {
      ref.read(isChatPanelOpenProvider.notifier).state = false;
    }
  }

  @override
  ConsumerState<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends ConsumerState<ChatPanel> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;
  bool _showSuggestions = false;
  String? _speakingMessageId;

  @override
  void initState() {
    super.initState();
    TtsService.instance.isSpeakingNotifier.addListener(_onTtsSpeakingChanged);
    _loadDailySuggestions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
      final prompt = widget.initialPrompt?.trim();
      if (prompt != null && prompt.isNotEmpty) {
        _handleSendMessage(predefinedText: prompt);
      }
    });
  }

  void _onTtsSpeakingChanged() {
    if (!TtsService.instance.isSpeakingNotifier.value &&
        mounted &&
        _speakingMessageId != null) {
      setState(() {
        _speakingMessageId = null;
      });
    }
  }

  Future<void> _loadDailySuggestions() async {
    try {
      final show = await ChatService.instance.claimDailySuggestions();
      if (mounted) setState(() => _showSuggestions = show);
    } catch (error) {
      debugPrint('Unable to load daily chat suggestions: $error');
    }
  }

  @override
  void dispose() {
    TtsService.instance.isSpeakingNotifier.removeListener(
      _onTtsSpeakingChanged,
    );
    TtsService.instance.stopAll();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage({
    String? predefinedText,
    bool isQuickSuggestion = false,
  }) async {
    final text = (predefinedText ?? _textController.text).trim();
    if (text.isEmpty || _isLoading) return;

    if (predefinedText == null) {
      _textController.clear();
    }

    // Lấy lịch sử hội thoại trước khi thêm câu hỏi hiện tại
    final priorHistory = ref.read(chatHistoryProvider);

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    ref.read(chatHistoryProvider.notifier).addMessage(userMsg);
    setState(() {
      _isLoading = true;
    });
    _scrollToBottom();

    final currentContext = ref.read(chatContextProvider);

    try {
      final replyResult = await ChatService.instance.sendMessage(
        message: text,
        context: currentContext,
        history: priorHistory,
        isQuickSuggestion: isQuickSuggestion,
      );

      if (mounted) {
        ref
            .read(chatHistoryProvider.notifier)
            .addMessage(
              ChatMessage(
                id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
                text: replyResult.text,
                isUser: false,
                timestamp: DateTime.now(),
                attachedVocab: replyResult.attachedVocab,
              ),
            );
        setState(() {
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        ref
            .read(chatHistoryProvider.notifier)
            .addMessage(
              ChatMessage(
                id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
                text:
                    'Xin lỗi bạn, mạng đang hơi chập chờn. Bạn thử hỏi lại lần nữa nhé.',
                isUser: false,
                timestamp: DateTime.now(),
              ),
            );
        setState(() {
          _isLoading = false;
        });
        _scrollToBottom();
      }
    }
  }

  String _getContextDisplayName(ChatContext? context) {
    if (context?.screenName == 'flashcard_study') {
      return 'Trợ giúp: Thẻ Từ Vựng';
    }
    return 'Gia sư Tiếng Anh & Toán Học';
  }

  List<String> _getQuickSuggestions(ChatContext? context) {
    return ChatService.quickSuggestions;
  }

  @override
  Widget build(BuildContext context) {
    final currentContext = ref.watch(chatContextProvider);
    final messages = ref.watch(chatHistoryProvider);
    final suggestions = _getQuickSuggestions(currentContext);

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // 1. THANH HEADER
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const HocdiAvatar(size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HocDi - Trợ Lý Học Tập',
                        style: GoogleFonts.baloo2(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1E293B),
                        ),
                      ),
                      Text(
                        _getContextDisplayName(currentContext),
                        style: GoogleFonts.baloo2(
                          fontSize: 13,
                          color: const Color(0xFF2563EB),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFF64748B),
                  ),
                  tooltip: 'Xóa lịch sử chat',
                  onPressed: () {
                    TtsService.instance.stopAll();
                    setState(() => _speakingMessageId = null);
                    ref.read(chatHistoryProvider.notifier).clearHistory();
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF64748B),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // 2. DANH SÁCH TIN NHẮN
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                return _buildMessageBubble(msg);
              },
            ),
          ),

          // Loading indicator khi AI đang soạn câu trả lời
          if (_isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'HocDi đang suy nghĩ...',
                    style: GoogleFonts.baloo2(
                      fontSize: 13.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),

          // 3. GỢI Ý CÂU HỎI NHANH (QUICK SUGGESTIONS)
          if (_showSuggestions && suggestions.isNotEmpty && !_isLoading)
            SizedBox(
              key: const ValueKey('chat-quick-suggestions'),
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: suggestions.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      key: ValueKey('chat-quick-suggestion-$index'),
                      label: Text(
                        suggestions[index],
                        style: GoogleFonts.baloo2(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1D4ED8),
                        ),
                      ),
                      backgroundColor: const Color(0xFFEFF6FF),
                      side: BorderSide(color: Colors.blue.shade200),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onPressed: () => _handleSendMessage(
                        predefinedText: suggestions[index],
                        isQuickSuggestion: true,
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 8),

          // 4. THANH NHẬP LIỆU
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _textController,
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        color: const Color(0xFF1E293B),
                      ),
                      decoration: InputDecoration(
                        hintText: 'Hỏi HocDi về bài học...',
                        hintStyle: GoogleFonts.baloo2(
                          fontSize: 15,
                          color: const Color(0xFF94A3B8),
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _handleSendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _handleSendMessage,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _prepareTextForSpeech(String text) {
    return text
        .replaceAll(RegExp(r'/[^/\n]+/'), ' ')
        .replaceAll(RegExp(r'[\*•]'), ' ')
        .replaceAll(
          RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  void _showTtsDisabledNotice() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Giọng đọc đang tắt. Bạn hãy bật công tắc Loa ở góc màn hình để nghe nhé!',
          style: GoogleFonts.baloo2(fontSize: 13.5),
        ),
      ),
    );
  }

  Future<void> _toggleSpeakMessage(ChatMessage msg) async {
    if (_speakingMessageId == msg.id) {
      await TtsService.instance.stopAll();
      if (mounted) setState(() => _speakingMessageId = null);
      return;
    }

    if (!TtsService.instance.isEnabled) {
      _showTtsDisabledNotice();
      return;
    }

    setState(() => _speakingMessageId = msg.id);
    final cleaned = _prepareTextForSpeech(msg.text);
    if (cleaned.isEmpty) {
      setState(() => _speakingMessageId = null);
      return;
    }

    final hasVietnameseChars = RegExp(
      r'[áàảãạăắằẳẵặâấầẩẫậéèẻẽẹêếềểễệíìỉĩịóòỏõọôốồổỗộơớờởỡợúùủũụưứừửữựýỳỷỹỵđ]',
      caseSensitive: false,
    ).hasMatch(cleaned);

    if (hasVietnameseChars) {
      await TtsService.instance.speakVietnamese(cleaned, forced: true);
    } else {
      await TtsService.instance.speakEnglish(cleaned, forced: true);
    }
  }

  Future<void> _speakVocabWord(VocabItem vocab) async {
    if (!TtsService.instance.isEnabled) {
      _showTtsDisabledNotice();
      return;
    }
    await TtsService.instance.stopAll();
    if (mounted && _speakingMessageId != null) {
      setState(() => _speakingMessageId = null);
    }
    await TtsService.instance.speakEnglish(vocab.en, forced: true);
  }

  Widget _buildAttachedVocabCard(VocabItem vocab) {
    final imageUrl = GameContent.getSupabaseImageUrl(vocab);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                width: 56,
                height: 56,
                color: const Color(0xFFEFF6FF),
                child: const Icon(
                  Icons.image_outlined,
                  color: Color(0xFF93C5FD),
                  size: 22,
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: 56,
                height: 56,
                color: const Color(0xFFEFF6FF),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: Color(0xFF60A5FA),
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vocab.en,
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E3A8A),
                    height: 1.2,
                  ),
                ),
                if (vocab.transcription != null &&
                    vocab.transcription!.isNotEmpty)
                  Text(
                    vocab.transcription!,
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                Text(
                  vocab.vi,
                  style: GoogleFonts.baloo2(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: 'Nghe phát âm tiếng Anh',
            child: InkWell(
              onTap: () => _speakVocabWord(vocab),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    final isSpeaking = _speakingMessageId == msg.id;
    final baseStyle = GoogleFonts.baloo2(
      fontSize: 15,
      color: isUser ? Colors.white : const Color(0xFF1E293B),
      height: 1.4,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            const HocdiAvatar(size: 32),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser ? const Color(0xFF2563EB) : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: isUser
                          ? [TextSpan(text: msg.text, style: baseStyle)]
                          : parseChatMarkdown(msg.text, baseStyle),
                    ),
                  ),
                  if (!isUser && msg.attachedVocab != null)
                    _buildAttachedVocabCard(msg.attachedVocab!),
                  if (!isUser) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: InkWell(
                        onTap: () => _toggleSpeakMessage(msg),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSpeaking
                                ? const Color(0xFFDBEAFE)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSpeaking
                                    ? Icons.stop_rounded
                                    : Icons.volume_up_rounded,
                                size: 15,
                                color: isSpeaking
                                    ? const Color(0xFF1D4ED8)
                                    : const Color(0xFF475569),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isSpeaking ? 'Dừng đọc' : 'Nghe đọc',
                                style: GoogleFonts.baloo2(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isSpeaking
                                      ? const Color(0xFF1D4ED8)
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
