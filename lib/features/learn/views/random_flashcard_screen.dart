import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flip_card/flip_card.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/xp_service.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import '../../game/views/common/mini_game_image.dart';

import '../../../core/theme/app_theme.dart';
import '../../game/constants/game_content.dart';
import '../services/learning_progress_service.dart';
import 'topic_selection_sheet.dart';
import 'widgets/gel_candy_icon.dart';

class RandomFlashcardScreen extends StatefulWidget {
  final String? selectedCategory;
  final String? topicTitle;

  const RandomFlashcardScreen({
    super.key,
    this.selectedCategory,
    this.topicTitle,
  });

  /// Rút `count` thẻ từ `pool` theo kiểu xáo bộ bài không lặp trong cùng 1 vòng.
  @visibleForTesting
  static void drawNextCards({
    required List<VocabItem> pool,
    required List<VocabItem> deckQueue,
    required List<VocabItem> destination,
    required int count,
    required Random random,
  }) {
    if (pool.isEmpty) return;
    for (int i = 0; i < count; i++) {
      if (deckQueue.isEmpty) {
        deckQueue
          ..addAll(pool)
          ..shuffle(random);
        if (deckQueue.length > 1 &&
            destination.isNotEmpty &&
            deckQueue.first.en == destination.last.en) {
          final swap = deckQueue.removeAt(0);
          deckQueue.add(swap);
        }
      }
      destination.add(deckQueue.removeAt(0));
    }
  }

  @override
  State<RandomFlashcardScreen> createState() => _RandomFlashcardScreenState();
}

class _RandomFlashcardScreenState extends State<RandomFlashcardScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  final Random _random = Random();

  final List<VocabItem> _cards = [];
  final List<VocabItem> _deckQueue = [];
  late List<VocabItem> _filteredPool;
  final Set<int> _viewed = {};
  Map<String, bool> _mastery = {};
  bool _quizMode = false;
  bool _showResults = false;
  bool _savingQuiz = false;
  bool _advancingQuiz = false;
  bool _imageReady = false;
  int _quizIndex = 0;
  int _quizExp = 0;
  int _lastAwardedExp = 0;
  String? _selectedAnswer;
  final List<String> _answers = [];
  List<List<String>> _quizChoices = [];
  final _quizWatch = Stopwatch();
  final _quizSeconds = ValueNotifier<int>(0);
  Timer? _quizTicker;
  Timer? _advanceTimer;

  static int _computeBasicQuizExp(int correct, int total) {
    if (correct < 4) return 0;
    final bonus = (total >= 10 && correct == total)
        ? 5
        : (total >= 10 && correct >= 8 ? 2 : 0);
    return correct + bonus;
  }

  Future<void> _loadMastery() async {
    final mastery = await LearningProgressService.instance
        .getBasicVocabQuizResults();
    if (mounted) setState(() => _mastery = mastery);
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.85);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _speakCurrentWord();
      }
    });

    // Lọc kho từ theo chủ đề đã chọn
    if (widget.selectedCategory != null) {
      _filteredPool = GameContent.allVocab
          .where(
            (item) =>
                item.category.toLowerCase() ==
                widget.selectedCategory!.toLowerCase(),
          )
          .toList();
      if (_filteredPool.isEmpty) {
        _filteredPool = List.from(GameContent.allVocab);
      }
    } else {
      _filteredPool = List.from(GameContent.allVocab);
    }

    _filteredPool = {
      for (final word in _filteredPool) word.en.trim().toLowerCase(): word,
    }.values.toList();
    _generateMoreCards(min(10, _filteredPool.length), precache: false);
    _loadMastery();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheCardImages();
    });
  }

  void _precacheCardImages() {
    if (!mounted) return;
    GameImageSource.prefetch(
      context,
      _cards.map(GameContent.getSupabaseImageUrl),
    );
  }

  void _generateMoreCards(int count, {bool precache = true}) {
    final startIdx = _cards.length;
    final seen = <String>{};
    while (_cards.length - startIdx < count) {
      final drawn = <VocabItem>[];
      RandomFlashcardScreen.drawNextCards(
        pool: _filteredPool,
        deckQueue: _deckQueue,
        destination: drawn,
        count: 1,
        random: _random,
      );
      if (seen.add(drawn.single.en.toLowerCase())) _cards.add(drawn.single);
    }
    if (precache && mounted && startIdx < _cards.length) {
      _precacheCardImages();
    }
  }

  void _startQuiz() {
    TtsService.instance.stopAll();
    _quizWatch
      ..reset()
      ..start();
    _quizSeconds.value = 0;
    _quizTicker?.cancel();
    _quizTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      _quizSeconds.value = _quizWatch.elapsed.inSeconds;
    });
    _quizChoices = _cards.map((word) {
      final alternatives = {
        for (final item in [..._filteredPool, ...GameContent.defaultVocab])
          item.en.toLowerCase(): item.en,
      }..remove(word.en.toLowerCase());
      final choices = alternatives.values.toList()..shuffle(_random);
      return [word.en, ...choices.take(3)]..shuffle(_random);
    }).toList();
    setState(() {
      _quizMode = true;
      _imageReady = false;
      _advancingQuiz = false;
      _quizExp = 0;
      _lastAwardedExp = 0;
    });
  }

  void _selectAndAdvance(String choice) {
    if (!_imageReady || _savingQuiz || _advancingQuiz) return;
    final isCorrect = choice == _cards[_quizIndex].en;
    setState(() {
      _selectedAnswer = choice;
      _advancingQuiz = true;
      if (isCorrect) _quizExp++;
    });
    _advanceTimer?.cancel();
    _advanceTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _submitAnswer();
    });
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null || _savingQuiz) return;
    if (_quizIndex < _cards.length - 1) {
      setState(() {
        _answers.add(_selectedAnswer!);
        _quizIndex++;
        _selectedAnswer = null;
        _imageReady = false;
        _advancingQuiz = false;
      });
      return;
    }
    setState(() => _savingQuiz = true);
    final answers = [..._answers, _selectedAnswer!];
    final results = {
      for (var i = 0; i < _cards.length; i++)
        _cards[i].en: answers[i] == _cards[i].en,
    };
    final correctCount = results.values.where((v) => v).length;
    final awardedExp = _computeBasicQuizExp(correctCount, _cards.length);
    try {
      await LearningProgressService.instance.recordBasicVocabQuizResults(
        results,
        category: widget.selectedCategory,
      );
      if (awardedExp > 0) {
        await XpService.instance.addXp(
          awardedExp,
          reason: 'lesson_basic_vocab',
        );
      }
      if (!mounted) return;
      setState(() {
        _mastery.addAll({
          for (final entry in results.entries)
            entry.key.toLowerCase(): entry.value,
        });
        _lastAwardedExp = awardedExp;
        _showResults = true;
      });
      _quizWatch.stop();
      _quizTicker?.cancel();
    } catch (_) {
      if (mounted) {
        setState(() => _advancingQuiz = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chưa thể lưu kết quả. Hãy thử lại.')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingQuiz = false);
    }
  }

  void _nextLesson() {
    _advanceTimer?.cancel();
    _quizTicker?.cancel();
    _quizWatch
      ..stop()
      ..reset();
    _pageController.dispose();
    _pageController = PageController(viewportFraction: 0.85);
    setState(() {
      _cards.clear();
      _generateMoreCards(min(10, _filteredPool.length), precache: false);
      _viewed.clear();
      _currentIndex = 0;
      _quizIndex = 0;
      _quizExp = 0;
      _lastAwardedExp = 0;
      _answers.clear();
      _selectedAnswer = null;
      _advancingQuiz = false;
      _quizMode = false;
      _showResults = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheCardImages();
      _speakCurrentWord();
    });
  }

  void _speakCurrentWord() {
    if (!TtsService.instance.isEnabled) return;
    if (_currentIndex < 0 || _currentIndex >= _cards.length) return;
    final word = _cards[_currentIndex].en;
    TtsService.instance.stopAll();
    TtsService.instance.speakEnglish(word);
  }

  void _speak(String text) {
    if (!TtsService.instance.isEnabled) return;
    TtsService.instance.stopAll();
    TtsService.instance.speakEnglish(text);
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _quizTicker?.cancel();
    _quizWatch.stop();
    _quizSeconds.dispose();
    _pageController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  void _nextCard() {
    if (_currentIndex == _cards.length - 1) {
      if (_viewed.length == _cards.length) _startQuiz();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_quizMode) return _buildQuiz();
    final title = widget.topicTitle ?? 'Học từ vựng';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            Text(
              title,
              style: GoogleFonts.baloo2(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
            Text(
              'Flashcard Cơ Bản 🖼️',
              style: GoogleFonts.baloo2(
                color: const Color(0xFF16A34A),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(
              padding: EdgeInsets.zero,
              onToggled: (enabled) {
                if (enabled) {
                  _speakCurrentWord();
                } else {
                  TtsService.instance.stopAll();
                }
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 8.0,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Đã xem: ${_viewed.length}/${_cards.length} thẻ',
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.lightbulb_outline,
                        color: Colors.amber,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Chạm để lật thẻ',
                        style: GoogleFonts.baloo2(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Flashcard Carousel
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  _speakCurrentWord();
                },
                itemCount: _cards.length,
                itemBuilder: (context, index) {
                  final word = _cards[index];
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      double value = 1.0;
                      if (_pageController.position.haveDimensions) {
                        value = _pageController.page! - index;
                        value = (1 - (value.abs() * 0.2)).clamp(0.8, 1.0);
                      }
                      return Center(
                        child: Transform.scale(scale: value, child: child),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 16.0,
                      ),
                      child: FlipCard(
                        key: ValueKey('basic-flashcard-$index'),
                        onFlip: () => setState(() => _viewed.add(index)),
                        direction: FlipDirection.HORIZONTAL,
                        front: _buildCardFront(word),
                        back: _buildCardBack(word),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Navigation Controls
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: _currentIndex > 0 ? _previousCard : null,
                    icon: const Icon(Icons.arrow_circle_left_rounded),
                    iconSize: 52,
                    color: _currentIndex > 0
                        ? AppColors.primary
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => TopicSelectionSheet.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.shade300),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x10000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.swap_horiz_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Đổi chủ đề',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.baloo2(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _currentIndex == _cards.length - 1
                        ? 'Bắt đầu trắc nghiệm'
                        : 'Thẻ tiếp',
                    onPressed:
                        _currentIndex == _cards.length - 1 &&
                            _viewed.length < _cards.length
                        ? null
                        : _nextCard,
                    icon: Icon(
                      _currentIndex == _cards.length - 1
                          ? Icons.quiz_outlined
                          : Icons.arrow_circle_right_rounded,
                    ),
                    iconSize: 52,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    if (!_showResults) return _buildPictureQuiz();
    final correct = _cards
        .where((card) => _mastery[card.en.toLowerCase()] == true)
        .length;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Kết quả ôn tập')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '$correct/${_cards.length} câu đúng',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text('${_cards.length - correct} từ chưa thuộc'),
            const SizedBox(height: 4),
            Text(
              '+$_lastAwardedExp EXP',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            for (final card in _cards)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(card.en),
                subtitle: Text(card.vi),
                trailing: Text(
                  _mastery[card.en.toLowerCase()] == true
                      ? 'Đã thuộc'
                      : 'Chưa thuộc',
                  style: TextStyle(
                    color: _mastery[card.en.toLowerCase()] == true
                        ? AppColors.primary
                        : AppColors.error,
                  ),
                ),
              ),
            FilledButton(
              onPressed: _nextLesson,
              child: const Text('Học 10 thẻ tiếp'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quizMetric(String label, Widget value) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          value,
        ],
      ),
    ),
  );

  Widget _buildPictureQuiz() {
    final word = _cards[_quizIndex];
    final enabled = _imageReady && !_savingQuiz && !_advancingQuiz;
    const metricStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.primary,
    );
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Quay lại',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.surface,
                          ),
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Nhìn hình đoán từ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.surface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'EN',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _quizMetric(
                          'Câu hỏi',
                          Text(
                            '${_quizIndex + 1} / ${_cards.length}',
                            style: metricStyle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _quizMetric(
                          'Thời gian',
                          ValueListenableBuilder<int>(
                            valueListenable: _quizSeconds,
                            builder: (_, seconds, _) => Text(
                              '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}',
                              style: metricStyle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _quizMetric(
                          'EXP',
                          Text(
                            '$_quizExp',
                            key: const Key('basic-quiz-exp'),
                            style: metricStyle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      for (final prev in previousChildren)
                        IgnorePointer(child: prev),
                      ?currentChild,
                    ],
                  ),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.06, 0),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      )),
                      child: child,
                    ),
                  ),
                  child: LayoutBuilder(
                    key: ValueKey('basic-quiz-page-$_quizIndex'),
                    builder: (context, constraints) {
                      final isCompact = constraints.maxHeight < 360 ||
                          MediaQuery.textScalerOf(context).scale(16) > 24;
                      final picture = MiniGameImage(
                        key: ValueKey(word.en),
                        source: GameContent.getSupabaseImageUrl(word),
                        english: false,
                        onReadyChanged: (ready) {
                          if (mounted && _cards[_quizIndex].en == word.en) {
                            setState(() => _imageReady = ready);
                          }
                        },
                      );
                      final pictureCard = Container(
                        key: const Key('basic-quiz-picture-card'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'Từ vựng',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Nghe yêu cầu',
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppColors.primaryLight,
                                    foregroundColor: AppColors.primary,
                                  ),
                                  onPressed: () => _speak(
                                    'Which English word matches this picture?',
                                  ),
                                  icon: const Icon(Icons.volume_up_rounded),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Chọn từ tiếng Anh phù hợp với hình.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: SizedBox(
                                width: double.infinity,
                                child: picture,
                              ),
                            ),
                          ],
                        ),
                      );
                      final optionsCard = Container(
                        key: const Key('basic-quiz-options'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Chọn đáp án',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            LayoutBuilder(
                              builder: (context, innerConstraints) {
                                final singleColumn =
                                    MediaQuery.textScalerOf(context).scale(16) >
                                        24 ||
                                    innerConstraints.maxWidth < 260;
                                return Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (
                                      var i = 0;
                                      i < _quizChoices[_quizIndex].length;
                                      i++
                                    )
                                      SizedBox(
                                        width: singleColumn
                                            ? innerConstraints.maxWidth
                                            : (innerConstraints.maxWidth - 8) /
                                                  2,
                                        child: Semantics(
                                          selected:
                                              _selectedAnswer ==
                                              _quizChoices[_quizIndex][i],
                                          child: OutlinedButton(
                                            key: ValueKey(
                                              'basic-quiz-option-${_quizChoices[_quizIndex][i]}',
                                            ),
                                            onPressed: enabled
                                                ? () => _selectAndAdvance(
                                                    _quizChoices[_quizIndex][i],
                                                  )
                                                : null,
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 56),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 8,
                                                  ),
                                              foregroundColor:
                                                  AppColors.textPrimary,
                                              backgroundColor:
                                                  _selectedAnswer ==
                                                      _quizChoices[_quizIndex][i]
                                                  ? AppColors.primaryLight
                                                  : AppColors.surface,
                                              side: BorderSide(
                                                color:
                                                    _selectedAnswer ==
                                                        _quizChoices[_quizIndex][i]
                                                    ? AppColors.primary
                                                    : AppColors.border,
                                                width: 2,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 14,
                                                  backgroundColor:
                                                      AppColors.primaryLight,
                                                  child: Text(
                                                    String.fromCharCode(65 + i),
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    _quizChoices[_quizIndex][i],
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      );
                      final minLayoutHeight = isCompact ? 760.0 : constraints.maxHeight;
                      return SingleChildScrollView(
                        physics: isCompact
                            ? const ClampingScrollPhysics()
                            : const NeverScrollableScrollPhysics(),
                        child: SizedBox(
                          height: constraints.maxHeight > minLayoutHeight
                              ? constraints.maxHeight
                              : minLayoutHeight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: pictureCard),
                              const SizedBox(height: 12),
                              optionsCard,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (_savingQuiz) ...[
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Đang lưu kết quả...'),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardFront(VocabItem item) {
    final imageUrl = GameContent.getSupabaseImageUrl(item);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: MiniGameImage(source: imageUrl, english: false),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardBack(VocabItem item) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      item.en,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 44,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _speak(item.en),
                    child: GelCandyBadge.blue(
                      icon: const Icon(
                        Icons.volume_up_rounded,
                        color: Colors.white,
                      ),
                      size: 44,
                    ),
                  ),
                ],
              ),
              if (item.transcription != null &&
                  item.transcription!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.transcription!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                height: 2,
                width: 72,
                color: Colors.white.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 18),
              Text(
                _mastery[item.en.toLowerCase()] == null
                    ? 'Chưa kiểm tra'
                    : _mastery[item.en.toLowerCase()]!
                    ? 'Đã thuộc'
                    : 'Chưa thuộc',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                item.vi,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (item.example != null && item.example!.isNotEmpty) ...[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '“${item.example!}”',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.baloo2(
                      fontSize: 15,
                      fontStyle: FontStyle.italic,
                      color: Colors.white.withValues(alpha: 0.92),
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
