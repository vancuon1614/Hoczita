import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/xp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import '../../learn/models/custom_flashcard.dart';
import '../../learn/services/custom_flashcard_service.dart';
import '../../learn/views/widgets/custom_flashcard_image.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _ocrResultDialog(
  BuildContext context,
  String description, {
  int xpEarned = 20,
  String buttonLabel = 'Quay lại menu',
}) {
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
        if (xpEarned > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFB7EBDD),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text(
                  'XP nhận được',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF065F46),
                  ),
                ),
                Text(
                  '+$xpEarned XP',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF065F46),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Không cộng XP (cần đúng ít nhất 50%)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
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
          child: Text(
            buttonLabel,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
  bool? _lastRemembered;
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
          _lastRemembered = remembered;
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
    if (_isCompleting || _isReviewing) return;
    if (_index + 1 < widget.cards.length) {
      setState(() {
        _index++;
        _lastRemembered = null;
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
    final busy = _isCompleting || _isReviewing;
    final hasImage =
        (card.localImagePath?.trim().isNotEmpty ?? false) ||
        (card.imagePath?.trim().isNotEmpty ?? false);
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: GoogleFonts.baloo2TextTheme(theme.textTheme),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F9FC),
        body: Column(
          children: [
            // Header xanh Cobalt đồng bộ với Sắp xếp chữ / Ghép cặp
            Container(
              color: const Color(0xFF0047AB),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Quay lại',
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const Expanded(
                            child: Text(
                              'Ôn thẻ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const GameSoundToggleButton(padding: EdgeInsets.zero),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                key: const Key('ocr-flashcard-progress'),
                                label: 'Tiến độ ôn thẻ',
                                value:
                                    '${((_index + 1) * 100 / widget.cards.length).round()}%',
                                child: Row(
                                  children: List.generate(widget.cards.length, (
                                    i,
                                  ) {
                                    final active = i <= _index;
                                    return Expanded(
                                      child: Container(
                                        height: 5,
                                        margin: EdgeInsets.only(
                                          right: i == widget.cards.length - 1
                                              ? 0
                                              : 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? const Color(0xFFF59E0B)
                                              : Colors.white24,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${_index + 1}/${widget.cards.length}',
                              key: const Key('ocr-flashcard-progress-label'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 650;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.white,
                              elevation: 2,
                              shadowColor: const Color(0x14002D77),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22),
                                side: const BorderSide(
                                  color: Color(0xFFC3C6D5),
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Semantics(
                                label: widget.isEnglish
                                    ? 'Lật thẻ từ vựng'
                                    : 'Lật thẻ bài tập',
                                child: InkWell(
                                  key: const Key('ocr-flashcard-flip'),
                                  onTap: busy
                                      ? null
                                      : () => setState(
                                          () => _showMeaning = !_showMeaning,
                                        ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 5,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primaryLight,
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  card.masteryLabel,
                                                  key: const Key(
                                                    'ocr-flashcard-status',
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const Spacer(),
                                            TextButton.icon(
                                              onPressed: () => widget.isEnglish
                                                  ? TtsService.instance
                                                        .speakEnglish(card.word)
                                                  : TtsService.instance
                                                        .speakVietnamese(
                                                          card.word,
                                                        ),
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.primary,
                                                minimumSize: const Size(48, 48),
                                              ),
                                              icon: const Icon(
                                                Icons.volume_up_rounded,
                                                size: 20,
                                              ),
                                              label: const Text('Nghe'),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Expanded(
                                          child: Center(
                                            child: SingleChildScrollView(
                                              key: const Key(
                                                'ocr-flashcard-content',
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (hasImage) ...[
                                                    CustomFlashcardImage(
                                                      key: ValueKey(
                                                        'review-image-${card.id}',
                                                      ),
                                                      card: card,
                                                      maxHeight: compact
                                                          ? 120
                                                          : 200,
                                                    ),
                                                    const SizedBox(height: 12),
                                                  ],
                                                  Text(
                                                    _showMeaning
                                                        ? card.meaning
                                                        : card.word,
                                                    key: const Key(
                                                      'ocr-flashcard-main-text',
                                                    ),
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 28,
                                                      height: 1.2,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                                  if (_showMeaning &&
                                                      card.note.isNotEmpty) ...[
                                                    const SizedBox(height: 12),
                                                    Text(
                                                      'Ghi chú: ${card.note}',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        color: Color(
                                                          0xFF434653,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  if (_showMeaning &&
                                                      card
                                                          .example
                                                          .isNotEmpty) ...[
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      'Ví dụ: ${card.example}',
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontStyle:
                                                            FontStyle.italic,
                                                        color: Color(
                                                          0xFF434653,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ),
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
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF434653),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    key: const Key(
                                      'ocr-flashcard-review-again',
                                    ),
                                    onPressed: busy
                                        ? null
                                        : () => _review(card, false),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 12,
                                      ),
                                      foregroundColor: AppColors.textPrimary,
                                      backgroundColor: _lastRemembered == false
                                          ? const Color(0xFFFCE7F3)
                                          : Colors.white,
                                      side: const BorderSide(
                                        color: Color(0xFF737784),
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: const Text(
                                      'Cần ôn lại',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    key: const Key('ocr-flashcard-remembered'),
                                    onPressed: (busy || card.isUnmastered)
                                        ? null
                                        : () => _review(card, true),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 12,
                                      ),
                                      backgroundColor: _lastRemembered == true
                                          ? AppColors.primary
                                          : AppColors.primaryLight,
                                      foregroundColor: _lastRemembered == true
                                          ? Colors.white
                                          : AppColors.primary,
                                      disabledBackgroundColor: const Color(
                                        0xFFE2E8F0,
                                      ),
                                      disabledForegroundColor: const Color(
                                        0xFF94A3B8,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(
                                      card.isUnmastered
                                          ? 'Chưa thuộc (${card.unmasteredStreak}/3)'
                                          : 'Đã thuộc',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            key: const Key('ocr-flashcard-next'),
                            onPressed: busy ? null : _next,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 48),
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              _isCompleting
                                  ? 'Đang hoàn thành…'
                                  : _index + 1 < widget.cards.length
                                  ? 'Thẻ tiếp'
                                  : 'Hoàn thành',
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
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
  static const _pairColors = <Color>[
    Color(0xFF0047AB), // A - Cobalt
    Color(0xFF1E60D0), // B - Blue
    Color(0xFF78350F), // C - Brown
    Color(0xFF0F766E), // D - Teal
    Color(0xFF6D28D9), // E - Purple
    Color(0xFFBE123C), // F - Rose
  ];

  late List<CustomFlashcard> _roundCards;
  late List<CustomFlashcard> _shuffledMeanings;
  String? _selectedWordId;
  // wordCardId -> meaningCardId (ghép tạm trước khi bấm Kiểm tra)
  final Map<String, String> _pairs = {};
  // wordCardId -> pairIndex (0 -> A, 1 -> B, ...)
  final Map<String, int> _pairOrder = {};
  final Set<String> _wrongWordIds = {};
  bool _hasChecked = false;
  bool _isChecking = false;
  bool _showAnswersView = false;

  @override
  void initState() {
    super.initState();
    _initRound();
  }

  void _initRound() {
    _roundCards = widget.cards.take(6).toList();
    _shuffledMeanings = List<CustomFlashcard>.from(_roundCards)
      ..shuffle(Random());
    _selectedWordId = null;
    _pairs.clear();
    _pairOrder.clear();
    _wrongWordIds.clear();
    _hasChecked = false;
    _isChecking = false;
    _showAnswersView = false;
  }

  int _nextPairIndex() {
    final used = _pairOrder.values.toSet();
    for (int i = 0; i < _roundCards.length; i++) {
      if (!used.contains(i)) return i;
    }
    return _pairOrder.length;
  }

  String _pairLetter(int index) =>
      String.fromCharCode(65 + (index % 26)); // A, B, C...

  String? _wordIdForMeaning(String meaningCardId) {
    for (final entry in _pairs.entries) {
      if (entry.value == meaningCardId) return entry.key;
    }
    return null;
  }

  void _onTapWord(CustomFlashcard card) {
    if (_hasChecked || _isChecking) return;
    TtsService.instance.speakEnglish(card.word);
    setState(() {
      if (_pairs.containsKey(card.id)) {
        _pairs.remove(card.id);
        _pairOrder.remove(card.id);
        _selectedWordId = null;
      } else if (_selectedWordId == card.id) {
        _selectedWordId = null;
      } else {
        _selectedWordId = card.id;
      }
    });
  }

  void _onTapMeaning(CustomFlashcard meaningCard) {
    if (_hasChecked || _isChecking) return;
    final linkedWordId = _wordIdForMeaning(meaningCard.id);
    if (linkedWordId != null) {
      setState(() {
        _pairs.remove(linkedWordId);
        _pairOrder.remove(linkedWordId);
      });
      return;
    }
    if (_selectedWordId == null) return;
    setState(() {
      final wId = _selectedWordId!;
      _pairs[wId] = meaningCard.id;
      _pairOrder[wId] = _nextPairIndex();
      _selectedWordId = null;
    });
  }

  Future<void> _onCheckOrFinish() async {
    if (_hasChecked) {
      Navigator.pop(context);
      return;
    }
    if (_pairs.length < _roundCards.length || _isChecking) return;

    setState(() => _isChecking = true);
    final wrongIds = <String>{};
    for (final card in _roundCards) {
      final matchedId = _pairs[card.id];
      final isCorrect = matchedId == card.id;
      if (!isCorrect) wrongIds.add(card.id);
      await CustomFlashcardService.instance.recordReviewResult(
        card.id,
        remembered: isCorrect,
        forceUnmasteredOnWrong: true,
      );
    }

    final correctCount = _roundCards.length - wrongIds.length;
    final earnedXp = (correctCount * 2 >= _roundCards.length) ? 20 : 0;
    if (earnedXp > 0) {
      await XpService.instance.addXp(earnedXp, reason: 'ocr_memory_match');
    }

    if (!mounted) return;
    setState(() {
      _wrongWordIds
        ..clear()
        ..addAll(wrongIds);
      _hasChecked = true;
      _isChecking = false;
    });

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ocrResultDialog(
        ctx,
        wrongIds.isEmpty
            ? 'Tuyệt vời! Bạn ghép đúng $correctCount/${_roundCards.length} cặp.'
            : 'Bạn đúng $correctCount/${_roundCards.length} cặp. Các từ ghép sai đã được gắn nhãn "Chưa thuộc" (cần làm đúng 3 ngày liên tục để bỏ nhãn).',
        xpEarned: earnedXp,
        buttonLabel: 'Đã rõ',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _roundCards.length;
    final pairedCount = _pairs.length;
    final remaining = total - pairedCount;
    final selectedCard = _selectedWordId == null
        ? null
        : _roundCards.where((c) => c.id == _selectedWordId).firstOrNull;
    final canCheck = _hasChecked || (pairedCount == total && !_isChecking);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      body: Column(
        children: [
          // 1. Header xanh Cobalt
          Container(
            color: const Color(0xFF0047AB),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Quay lại',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _showAnswersView ? 'Xem đáp án' : 'Ghép cặp',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (_showAnswersView)
                          const SizedBox(width: 48)
                        else
                          const GameSoundToggleButton(padding: EdgeInsets.zero),
                      ],
                    ),
                    if (!_showAnswersView) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: List.generate(total, (i) {
                                  final active = i < pairedCount;
                                  return Expanded(
                                    child: Container(
                                      height: 5,
                                      margin: EdgeInsets.only(
                                        right: i == total - 1 ? 0 : 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? const Color(0xFFF59E0B)
                                            : Colors.white24,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '$pairedCount/$total',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // 3. Nội dung chính: Bảng ghép cặp HOẶC Chi tiết đáp án
          if (_showAnswersView)
            Expanded(child: _buildAnswersView(total))
          else
            Expanded(
              child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12002D77),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hàng hướng dẫn + Badge số cặp
                    Row(
                      children: [
                        if (selectedCard != null) ...[
                          const Icon(
                            Icons.touch_app_rounded,
                            size: 16,
                            color: Color(0xFF0047AB),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            _hasChecked
                                ? (_wrongWordIds.isEmpty
                                      ? 'Chính xác tất cả!'
                                      : '${_wrongWordIds.length} cặp sai đã đánh dấu "Chưa thuộc"')
                                : selectedCard != null
                                ? 'Đang chọn: ${selectedCard.word} — chọn nghĩa đúng'
                                : 'Chọn 1 từ tiếng Anh và 1 nghĩa tương ứng',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: selectedCard != null
                                  ? const Color(0xFF0047AB)
                                  : const Color(0xFF434653),
                              fontWeight: selectedCard != null
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pairedCount == 0
                                ? const Color(0xFFE8F0FE)
                                : const Color(0xFFE0F7F4),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            remaining == 0
                                ? 'Đã chọn đủ'
                                : (pairedCount == 0
                                      ? '$total cặp'
                                      : '$remaining cặp còn lại'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: pairedCount == 0
                                  ? const Color(0xFF0047AB)
                                  : const Color(0xFF0F766E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Tiêu đề 2 cột
                    const Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.translate_rounded,
                                size: 15,
                                color: Color(0xFF434653),
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Tiếng Anh',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF434653),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.menu_book_rounded,
                                size: 15,
                                color: Color(0xFF0047AB),
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Nghĩa tiếng Việt',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0047AB),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Các hàng ghép cặp: mỗi hàng bọc Expanded để tự giãn đầy khung trắng dù chỉ có 2 câu!
                    Expanded(
                      child: Column(
                        children: List.generate(total, (i) {
                          final wordCard = _roundCards[i];
                          final meaningCard = _shuffledMeanings[i];
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: i == total - 1 ? 0 : 10,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: _buildWordTile(wordCard)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildMeaningTile(meaningCard),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Thanh nút đáy
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: _showAnswersView
                  ? Center(
                      child: SizedBox(
                        width: 180,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0047AB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Trở về',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    )
                  : _hasChecked
                  ? Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Trở về',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1A1B22),
                              side: const BorderSide(color: Color(0xFFDDE2EB)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                setState(() => _showAnswersView = true),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Xem đáp án',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0047AB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isChecking
                                ? null
                                : () => setState(_initRound),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text(
                              'Làm mới',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1A1B22),
                              side: const BorderSide(color: Color(0xFFDDE2EB)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: canCheck ? _onCheckOrFinish : null,
                            icon: const Icon(
                              Icons.fact_check_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Kiểm tra',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0047AB),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFF94A3B8),
                              disabledForegroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswersView(int total) {
    final wrongCount = _wrongWordIds.length;
    final orderedCards = List<CustomFlashcard>.from(_roundCards)
      ..sort(
        (a, b) => (_pairOrder[a.id] ?? 99).compareTo(_pairOrder[b.id] ?? 99),
      );
    final byId = {for (final c in _roundCards) c.id: c};

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12002D77),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Đối chiếu đáp án',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF434653),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: wrongCount > 0
                            ? const Color(0xFFFCE7F3)
                            : const Color(0xFFE0F7F4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        wrongCount > 0
                            ? '$wrongCount câu cần xem lại'
                            : 'Đúng tất cả',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: wrongCount > 0
                              ? const Color(0xFFBE123C)
                              : const Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...List.generate(orderedCards.length, (i) {
                  final card = orderedCards[i];
                  final pairIdx = _pairOrder[card.id] ?? i;
                  final isWrong = _wrongWordIds.contains(card.id);
                  final matchedCard = byId[_pairs[card.id]] ?? card;
                  // Giữ nguyên màu nhãn gốc từ _pairColors
                  final badgeColor = _pairColors[pairIdx % _pairColors.length];

                  return Container(
                    margin: EdgeInsets.only(
                      bottom: i == orderedCards.length - 1 ? 0 : 12,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isWrong ? const Color(0xFFFFF1F2) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isWrong
                            ? const Color(0xFFFECDD3)
                            : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: isWrong ? 36 : 28,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: badgeColor,
                          child: Text(
                            _pairLetter(pairIdx),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Text(
                            card.word,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: isWrong
                                  ? const Color(0xFF9F1239)
                                  : const Color(0xFF1A1B22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!isWrong)
                          Expanded(
                            flex: 4,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    matchedCard.meaning,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: badgeColor,
                                ),
                              ],
                            ),
                          )
                        else
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Đáp án đã chọn: ${matchedCard.meaning}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF9F1239),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Đáp án đúng: ${card.meaning}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: badgeColor,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWordTile(CustomFlashcard card) {
    final isSelected = _selectedWordId == card.id;
    final isPaired = _pairs.containsKey(card.id);
    final pairIdx = _pairOrder[card.id];
    final pairColor = pairIdx != null
        ? (_hasChecked
              ? (_wrongWordIds.contains(card.id)
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF16A34A))
              : _pairColors[pairIdx % _pairColors.length])
        : const Color(0xFF0047AB);

    return Material(
      color: isSelected
          ? const Color(0xFF0047AB)
          : (isPaired ? Colors.white : const Color(0xFFF4F7FC)),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _onTapWord(card),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF0047AB)
                  : (isPaired
                        ? (_hasChecked ? pairColor : const Color(0xFFCBD5E1))
                        : const Color(0xFFE2E8F0)),
              width: _hasChecked && isPaired ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isPaired && pairIdx != null) ...[
                Container(
                  width: 3,
                  height: 24,
                  decoration: BoxDecoration(
                    color: pairColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 11,
                  backgroundColor: pairColor,
                  child: Text(
                    _pairLetter(pairIdx),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ] else if (isSelected) ...[
                const Icon(Icons.adjust_rounded, size: 18, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  card.word,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : const Color(0xFF1A1B22),
                  ),
                ),
              ),
              if (isPaired) ...[
                const SizedBox(width: 6),
                Icon(
                  _hasChecked && _wrongWordIds.contains(card.id)
                      ? Icons.close_rounded
                      : Icons.check_rounded,
                  size: 16,
                  color: pairColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeaningTile(CustomFlashcard meaningCard) {
    final linkedWordId = _wordIdForMeaning(meaningCard.id);
    final isPaired = linkedWordId != null;
    final pairIdx = isPaired ? _pairOrder[linkedWordId] : null;
    final isWrong =
        isPaired && _hasChecked && _wrongWordIds.contains(linkedWordId);
    final pairColor = pairIdx != null
        ? (_hasChecked
              ? (isWrong ? const Color(0xFFDC2626) : const Color(0xFF16A34A))
              : _pairColors[pairIdx % _pairColors.length])
        : const Color(0xFF0047AB);

    return Material(
      color: isPaired ? Colors.white : const Color(0xFFF1F6FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => _onTapMeaning(meaningCard),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPaired
                  ? (_hasChecked ? pairColor : const Color(0xFFCBD5E1))
                  : const Color(0xFFBFDBFE),
              width: _hasChecked && isPaired ? 1.8 : 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isPaired && pairIdx != null) ...[
                Container(
                  width: 3,
                  height: 24,
                  decoration: BoxDecoration(
                    color: pairColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 11,
                  backgroundColor: pairColor,
                  child: Text(
                    _pairLetter(pairIdx),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  meaningCard.meaning,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isPaired
                        ? const Color(0xFF1A1B22)
                        : const Color(0xFF0047AB),
                  ),
                ),
              ),
              if (isPaired) ...[
                const SizedBox(width: 6),
                Icon(
                  isWrong ? Icons.close_rounded : Icons.check_rounded,
                  size: 16,
                  color: pairColor,
                ),
              ],
            ],
          ),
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
  static const _pairColors = <Color>[
    Color(0xFF0047AB), // A - Cobalt
    Color(0xFF1E60D0), // B - Blue
    Color(0xFF78350F), // C - Brown
    Color(0xFF0F766E), // D - Teal
    Color(0xFF6D28D9), // E - Purple
    Color(0xFFBE123C), // F - Rose
  ];

  int _index = 0;
  final TextEditingController _answerCtrl = TextEditingController();
  late List<String> _scrambledLetters;
  final List<int> _pickedTileIndices = [];
  final Map<String, String> _userAnswers = {};
  final Set<String> _wrongWordIds = {};
  bool _hasChecked = false;
  bool _showAnswersView = false;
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
    final chars = widget.cards[_index].word.toUpperCase().split('')..shuffle();
    _scrambledLetters = chars;
    _pickedTileIndices.clear();
    _answerCtrl.clear();
  }

  String _pairLetter(int index) => String.fromCharCode(65 + (index % 26));

  void _onTapLetter(int tileIndex) {
    if (_hasChecked || _pickedTileIndices.contains(tileIndex)) return;
    setState(() {
      _pickedTileIndices.add(tileIndex);
      _answerCtrl.text = '${_answerCtrl.text}${_scrambledLetters[tileIndex]}';
      _answerCtrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _answerCtrl.text.length),
      );
    });
  }

  void _onUndo() {
    if (_hasChecked) return;
    final text = _answerCtrl.text;
    if (text.isEmpty && _pickedTileIndices.isEmpty) return;
    setState(() {
      if (_pickedTileIndices.isNotEmpty) {
        _pickedTileIndices.removeLast();
      }
      if (text.isNotEmpty) {
        _answerCtrl.text = text.substring(0, text.length - 1);
        _answerCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _answerCtrl.text.length),
        );
      }
    });
  }

  Future<void> _onNext() async {
    if (_isCompleting || _hasChecked) return;
    final currentCard = widget.cards[_index];
    final ans = _answerCtrl.text.trim();
    _userAnswers[currentCard.id] = ans;

    if (_index + 1 < widget.cards.length) {
      setState(() {
        _index++;
        _prepareWord();
      });
      return;
    }

    setState(() => _isCompleting = true);
    final wrongIds = <String>{};
    for (final card in widget.cards) {
      final userAns = (_userAnswers[card.id] ?? '').trim().toLowerCase();
      final isCorrect = userAns == card.word.trim().toLowerCase();
      if (!isCorrect) wrongIds.add(card.id);
    }

    final total = widget.cards.length;
    final correctCount = total - wrongIds.length;
    final earnedXp = (correctCount * 2 >= total) ? 20 : 0;
    if (earnedXp > 0) {
      await XpService.instance.addXp(earnedXp, reason: 'ocr_word_scramble');
    }

    if (!mounted) return;
    setState(() {
      _wrongWordIds
        ..clear()
        ..addAll(wrongIds);
      _hasChecked = true;
      _isCompleting = false;
    });

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ocrResultDialog(
        ctx,
        wrongIds.isEmpty
            ? 'Tuyệt vời! Bạn sắp xếp đúng $correctCount/$total từ.'
            : 'Bạn đúng $correctCount/$total từ. Hãy bấm "Xem đáp án" để đối chiếu nhé.',
        xpEarned: earnedXp,
        buttonLabel: 'Đã rõ',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.cards.length;
    final card = widget.cards[_index];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      body: Column(
        children: [
          // 1. Header xanh Cobalt
          Container(
            color: const Color(0xFF0047AB),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Quay lại',
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            _showAnswersView ? 'Xem đáp án' : 'Sắp xếp chữ',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (_showAnswersView)
                          const SizedBox(width: 48)
                        else
                          const GameSoundToggleButton(padding: EdgeInsets.zero),
                      ],
                    ),
                    if (!_showAnswersView) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: List.generate(total, (i) {
                                  final active = i <= _index;
                                  return Expanded(
                                    child: Container(
                                      height: 5,
                                      margin: EdgeInsets.only(
                                        right: i == total - 1 ? 0 : 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? const Color(0xFFF59E0B)
                                            : Colors.white24,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${_index + 1}/$total',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // 2. Nội dung chính
          Expanded(
            child: _showAnswersView
                ? _buildAnswersView()
                : Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Card gợi ý nghĩa
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x12002D77),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 22,
                                  backgroundColor: Color(0xFFE0F7F4),
                                  child: Icon(
                                    Icons.translate_rounded,
                                    color: Color(0xFF0047AB),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Gợi ý nghĩa',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Color(0xFF64748B),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        card.meaning,
                                        style: const TextStyle(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1A1B22),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F0FE),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${card.word.length} chữ cái',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0047AB),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Card các ô chữ cái + ô nhập
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x12002D77),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  'Chạm chữ cái hoặc nhập từ đúng bên dưới',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF434653),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: List.generate(
                                    _scrambledLetters.length,
                                    (i) {
                                      final used = _pickedTileIndices.contains(
                                        i,
                                      );
                                      return InkWell(
                                        onTap: used
                                            ? null
                                            : () => _onTapLetter(i),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          width: 60,
                                          height: 46,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: used
                                                ? const Color(0xFFF1F5F9)
                                                : const Color(0xFFF1F6FF),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: used
                                                  ? const Color(0xFFE2E8F0)
                                                  : const Color(0xFFBFDBFE),
                                              width: 1.2,
                                            ),
                                          ),
                                          child: Text(
                                            _scrambledLetters[i],
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: used
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF0047AB),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                  'Từ tiếng Anh của bạn',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF434653),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _answerCtrl,
                                  enabled: !_hasChecked,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A1B22),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Câu trả lời...',
                                    hintStyle: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF1F5F9),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: Color(0xFF0047AB),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),

          // 3. Thanh nút đáy
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: _showAnswersView
                  ? Center(
                      child: SizedBox(
                        width: 180,
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0047AB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'Trở về',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    )
                  : _hasChecked
                  ? Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Trở về',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1A1B22),
                              side: const BorderSide(color: Color(0xFFDDE2EB)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () =>
                                setState(() => _showAnswersView = true),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                            label: const Text(
                              'Xem đáp án',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0047AB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isCompleting ? null : _onUndo,
                            icon: const Icon(Icons.undo_rounded, size: 18),
                            label: const Text(
                              'Hoàn tác',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF1A1B22),
                              side: const BorderSide(color: Color(0xFFDDE2EB)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isCompleting ? null : _onNext,
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: const Text(
                              'Câu tiếp theo',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0047AB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnswersView() {
    final wrongCount = _wrongWordIds.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12002D77),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Đối chiếu đáp án',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF434653),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: wrongCount > 0
                            ? const Color(0xFFFCE7F3)
                            : const Color(0xFFE0F7F4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        wrongCount > 0
                            ? '$wrongCount câu cần xem lại'
                            : 'Đúng tất cả',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: wrongCount > 0
                              ? const Color(0xFFBE123C)
                              : const Color(0xFF0F766E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...List.generate(widget.cards.length, (i) {
                  final card = widget.cards[i];
                  final isWrong = _wrongWordIds.contains(card.id);
                  final userAns = (_userAnswers[card.id] ?? '').trim();
                  final badgeColor = _pairColors[i % _pairColors.length];

                  return Container(
                    margin: EdgeInsets.only(
                      bottom: i == widget.cards.length - 1 ? 0 : 12,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isWrong ? const Color(0xFFFFF1F2) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isWrong
                            ? const Color(0xFFFECDD3)
                            : const Color(0xFFE2E8F0),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 3,
                          height: isWrong ? 36 : 28,
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: badgeColor,
                          child: Text(
                            _pairLetter(i),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Text(
                            card.meaning,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isWrong
                                  ? const Color(0xFF9F1239)
                                  : const Color(0xFF1A1B22),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!isWrong)
                          Expanded(
                            flex: 4,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    card.word,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: badgeColor,
                                ),
                              ],
                            ),
                          )
                        else
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Nội dung bạn đã giải: ${userAns.isEmpty ? '(bỏ trống)' : userAns}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF9F1239),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Nội dung đúng: ${card.word}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: badgeColor,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
