import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/xp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import '../../learn/models/custom_flashcard.dart';
import '../../learn/services/custom_flashcard_service.dart';

Widget _ocrResultDialog(BuildContext context, String description) {
  return AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    backgroundColor: AppColors.background,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircleAvatar(
          radius: 48,
          backgroundColor: Color(0xFFFFE9AD),
          child: Icon(
            Icons.emoji_events_rounded,
            size: 48,
            color: Color(0xFFB77900),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Tuyệt vời!',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFB7EBDD),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            children: [
              Text(
                'XP nhận được',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF065F46),
                ),
              ),
              Text(
                '+20 XP',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF065F46),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: const Text(
            'Quay lại menu',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

class CustomOcrGameHubScreen extends StatefulWidget {
  final String documentTitle;
  final List<CustomFlashcard> cards;
  final String subject;

  const CustomOcrGameHubScreen({
    super.key,
    required this.documentTitle,
    required this.cards,
    this.subject = 'Tiếng Anh',
    this.dueOnly = false,
  });
  final bool dueOnly;

  @override
  State<CustomOcrGameHubScreen> createState() => _CustomOcrGameHubScreenState();
}

class _CustomOcrGameHubScreenState extends State<CustomOcrGameHubScreen> {
  late List<CustomFlashcard> _cards = widget.cards;
  late bool _dueOnly = widget.dueOnly;
  String get subject => widget.subject;
  String get documentTitle => widget.documentTitle;
  List<CustomFlashcard> get cards => _dueOnly
      ? _cards.where((card) => card.needsReview(DateTime.now())).toList()
      : _cards;

  @override
  void initState() {
    super.initState();
    CustomFlashcardService.instance.reviewVersion.addListener(_refreshReviews);
    _refreshReviews();
  }

  Future<void> _refreshReviews() async {
    final latest = await CustomFlashcardService.instance.getAllFlashcards();
    if (!mounted) return;
    final byId = {for (final card in latest) card.id: card};
    setState(
      () => _cards = _cards.map((card) => byId[card.id] ?? card).toList(),
    );
  }

  @override
  void dispose() {
    CustomFlashcardService.instance.reviewVersion.removeListener(
      _refreshReviews,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = subject == 'Tiếng Anh';
    final scrambleCards = cards
        .where((card) => RegExp(r'^[a-zA-Z]{2,10}$').hasMatch(card.word))
        .toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Ôn tập: $documentTitle',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(padding: EdgeInsets.zero),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilterChip(
            label: const Text('Cần ôn hôm nay'),
            selected: _dueOnly,
            onSelected: (value) => setState(() => _dueOnly = value),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bộ thẻ gồm ${cards.length} nội dung từ tài liệu "$documentTitle". Chọn 1 trò chơi để ôn luyện và nhận +20 XP!',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (subject == 'Toán học') ...[
            _mathReviewOption(
              context,
              'Tính nhanh',
              Icons.calculate_outlined,
              cards
                  .where(
                    (card) => RegExp(
                      r'[+−–\-×÷*/]|\d\s*[xX:]\s*\d',
                    ).hasMatch(card.word),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            _mathReviewOption(
              context,
              'Bảng cửu chương',
              Icons.grid_on_rounded,
              cards
                  .where(
                    (card) =>
                        RegExp(r'[×*]|\d\s*[xX]\s*\d').hasMatch(card.word),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            _mathReviewOption(
              context,
              'So sánh',
              Icons.compare_arrows_rounded,
              cards
                  .where(
                    (card) => RegExp(r'[<>≤≥]|[.]{2,}|…').hasMatch(card.word),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            _mathReviewOption(
              context,
              'Ôn toàn bộ bài toán',
              Icons.menu_book_rounded,
              cards,
            ),
          ] else ...[
            _GameOptionCard(
              icon: Icons.flash_on_rounded,
              color: AppColors.primary,
              title: '1. Ôn thẻ nhanh (Flashcard)',
              subtitle: 'Lật thẻ nhanh, nghe phát âm và ghi nhớ nghĩa',
              onTap: cards.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _OcrFlashcardSpeedRunScreen(
                          cards: cards,
                          isEnglish: isEnglish,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            _GameOptionCard(
              icon: Icons.grid_view_rounded,
              color: AppColors.secondary,
              title: '2. Ghép cặp từ vựng',
              subtitle: isEnglish
                  ? 'Ghép cặp từ tiếng Anh với nghĩa tiếng Việt tương ứng'
                  : 'Ghép nội dung với lời giải hoặc giải thích tương ứng',
              onTap: cards.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _OcrMemoryMatchScreen(cards: cards),
                      ),
                    ),
            ),
            if (isEnglish && scrambleCards.isNotEmpty) ...[
              const SizedBox(height: 12),
              _GameOptionCard(
                icon: Icons.abc_rounded,
                color: AppColors.info,
                title: '3. Sắp xếp chữ cái',
                subtitle: 'Sắp xếp các chữ cái bị xáo trộn thành từ đúng',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        _OcrWordScrambleScreen(cards: scrambleCards),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _mathReviewOption(
    BuildContext context,
    String title,
    IconData icon,
    List<CustomFlashcard> candidates,
  ) {
    final exercises = candidates
        .where((card) => card.meaning.trim().isNotEmpty)
        .toList();
    return _GameOptionCard(
      title: title,
      icon: icon,
      color: AppColors.primary,
      subtitle: exercises.isEmpty
          ? 'Chưa có bài phù hợp kèm lời giải trong bộ thẻ tài liệu này.'
          : '${exercises.length} bài từ tài liệu. Tự giải rồi lật thẻ đối chiếu lời giải.',
      onTap: exercises.isEmpty
          ? null
          : () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _OcrFlashcardSpeedRunScreen(
                  cards: exercises,
                  isEnglish: false,
                ),
              ),
            ),
    );
  }
}

class _GameOptionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _GameOptionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 26,
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle),
        ),
        trailing: const Icon(Icons.play_arrow_rounded, size: 28),
        onTap: onTap,
      ),
    );
  }
}

class _OcrFlashcardSpeedRunScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  final bool isEnglish;
  const _OcrFlashcardSpeedRunScreen({
    required this.cards,
    required this.isEnglish,
  });

  @override
  State<_OcrFlashcardSpeedRunScreen> createState() =>
      _OcrFlashcardSpeedRunScreenState();
}

class _OcrFlashcardSpeedRunScreenState
    extends State<_OcrFlashcardSpeedRunScreen> {
  int _index = 0;
  bool _showMeaning = false;
  bool _isCompleting = false;
  bool _isReviewing = false;
  final Map<String, CustomFlashcard> _reviewed = {};

  Future<void> _review(CustomFlashcard card, bool remembered) async {
    if (_isReviewing) return;
    setState(() => _isReviewing = true);
    try {
      final updated = await CustomFlashcardService.instance.recordReviewResult(
        card.id,
        remembered: remembered,
      );
      if (mounted) {
        setState(() {
          _reviewed[card.id] = updated;
          _showMeaning = false;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa thể lưu kết quả ôn. Hãy thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isReviewing = false);
    }
  }

  Future<void> _next() async {
    if (_isCompleting) return;
    if (_index + 1 < widget.cards.length) {
      setState(() {
        _index++;
        _showMeaning = false;
      });
    } else {
      setState(() => _isCompleting = true);
      await XpService.instance.addXp(20, reason: 'ocr_flashcard_speed_run');
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) =>
            _ocrResultDialog(ctx, 'Bạn đã ôn xong toàn bộ thẻ Flashcard.'),
      );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.cards[_index];
    final card = _reviewed[original.id] ?? original;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Ôn thẻ (${_index + 1}/${widget.cards.length})',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(padding: EdgeInsets.zero),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () => setState(() => _showMeaning = !_showMeaning),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 260),
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _showMeaning ? card.meaning : card.word,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: _showMeaning
                              ? AppColors.primary
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (_showMeaning && card.note.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Ghi chú: ${card.note}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                      if (_showMeaning && card.example.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Ví dụ: ${card.example}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        card.masteryLabel,
                        style: const TextStyle(color: AppColors.primary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.isEnglish
                            ? (_showMeaning
                                  ? 'Nhấn để xem từ'
                                  : 'Nhấn để xem nghĩa')
                            : (_showMeaning
                                  ? 'Nhấn để xem đề bài'
                                  : 'Nhấn để xem lời giải'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_showMeaning)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _isReviewing ? null : () => _review(card, false),
                    child: const Text('Cần ôn lại'),
                  ),
                  FilledButton(
                    onPressed: _isReviewing ? null : () => _review(card, true),
                    child: const Text('Đã thuộc'),
                  ),
                ],
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => widget.isEnglish
                      ? TtsService.instance.speakEnglish(card.word)
                      : TtsService.instance.speakVietnamese(card.word),
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Nghe'),
                ),
                ElevatedButton.icon(
                  onPressed: _isCompleting ? null : _next,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _index + 1 < widget.cards.length
                        ? 'Thẻ tiếp'
                        : 'Hoàn thành',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OcrMemoryMatchScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  const _OcrMemoryMatchScreen({required this.cards});

  @override
  State<_OcrMemoryMatchScreen> createState() => _OcrMemoryMatchScreenState();
}

class _OcrMemoryMatchScreenState extends State<_OcrMemoryMatchScreen> {
  late List<CustomFlashcard> _roundCards;
  late final List<CustomFlashcard> _shuffledMeanings;
  String? _selectedWord;
  final Set<String> _matchedWords = {};
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _roundCards = widget.cards.take(6).toList();
    _shuffledMeanings = List<CustomFlashcard>.from(_roundCards)
      ..shuffle(Random());
  }

  Future<void> _onSelectMeaning(CustomFlashcard card) async {
    if (_isCompleting || _selectedWord == null) return;
    if (_selectedWord == card.word) {
      setState(() {
        _matchedWords.add(card.word);
        _selectedWord = null;
      });
      if (_matchedWords.length == _roundCards.length) {
        setState(() => _isCompleting = true);
        await XpService.instance.addXp(20, reason: 'ocr_memory_match');
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (ctx) => _ocrResultDialog(
            ctx,
            'Bạn đã ghép đúng tất cả các cặp từ và nghĩa.',
          ),
        );
        if (mounted) Navigator.pop(context);
      }
    } else {
      setState(() => _selectedWord = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa khớp, thử lại nhé!'),
          duration: Duration(milliseconds: 800),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Ghép cặp (${_matchedWords.length}/${_roundCards.length})',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(padding: EdgeInsets.zero),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: ListView(
                children: _roundCards.map((c) {
                  final matched = _matchedWords.contains(c.word);
                  final selected = _selectedWord == c.word;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ElevatedButton(
                      onPressed: (matched || _isCompleting)
                          ? null
                          : () => setState(() => _selectedWord = c.word),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selected
                            ? AppColors.primary
                            : Colors.white,
                        foregroundColor: selected
                            ? Colors.white
                            : AppColors.textPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        c.word,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ListView(
                children: _shuffledMeanings.map((c) {
                  final matched = _matchedWords.contains(c.word);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: OutlinedButton(
                      onPressed: (matched || _isCompleting)
                          ? null
                          : () => _onSelectMeaning(c),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(c.meaning, textAlign: TextAlign.center),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OcrWordScrambleScreen extends StatefulWidget {
  final List<CustomFlashcard> cards;
  const _OcrWordScrambleScreen({required this.cards});

  @override
  State<_OcrWordScrambleScreen> createState() => _OcrWordScrambleScreenState();
}

class _OcrWordScrambleScreenState extends State<_OcrWordScrambleScreen> {
  int _index = 0;
  final TextEditingController _answerCtrl = TextEditingController();
  late String _scrambled;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _prepareWord();
  }

  @override
  void dispose() {
    _answerCtrl.dispose();
    super.dispose();
  }

  void _prepareWord() {
    final chars = widget.cards[_index].word.split('')..shuffle();
    _scrambled = chars.join(' ');
    _answerCtrl.clear();
  }

  Future<void> _check() async {
    if (_isCompleting) return;
    final target = widget.cards[_index].word.toLowerCase();
    final ans = _answerCtrl.text.trim().toLowerCase();
    if (ans == target) {
      if (_index + 1 < widget.cards.length) {
        setState(() {
          _index++;
          _prepareWord();
        });
      } else {
        setState(() => _isCompleting = true);
        await XpService.instance.addXp(20, reason: 'ocr_word_scramble');
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (ctx) =>
              _ocrResultDialog(ctx, 'Bạn đã sắp xếp đúng toàn bộ từ vựng.'),
        );
        if (mounted) Navigator.pop(context);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa đúng rồi, thử lại nhé!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.cards[_index];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Sắp xếp chữ (${_index + 1}/${widget.cards.length})',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(padding: EdgeInsets.zero),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Gợi ý nghĩa: ${card.meaning}',
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _scrambled.toUpperCase(),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 4,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _answerCtrl,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                hintText: 'Nhập từ đúng...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isCompleting ? null : _check,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Kiểm tra'),
            ),
          ],
        ),
      ),
    );
  }
}
