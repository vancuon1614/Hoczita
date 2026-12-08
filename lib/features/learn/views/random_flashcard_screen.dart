import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flip_card/flip_card.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import 'package:cached_network_image/cached_network_image.dart';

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
          .where((item) =>
              item.category.toLowerCase() ==
              widget.selectedCategory!.toLowerCase())
          .toList();
      if (_filteredPool.isEmpty) {
        _filteredPool = List.from(GameContent.allVocab);
      }
    } else {
      _filteredPool = List.from(GameContent.allVocab);
    }

    _generateMoreCards(10, precache: false);
    _recordCurrentWord();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _precacheCardImages();
    });
  }

  void _precacheCardImages() {
    if (!mounted) return;
    for (final item in _cards) {
      final url = GameContent.getSupabaseImageUrl(item);
      precacheImage(CachedNetworkImageProvider(url), context);
    }
  }

  void _generateMoreCards(int count, {bool precache = true}) {
    final startIdx = _cards.length;
    RandomFlashcardScreen.drawNextCards(
      pool: _filteredPool,
      deckQueue: _deckQueue,
      destination: _cards,
      count: count,
      random: _random,
    );
    if (precache && mounted && startIdx < _cards.length) {
      for (int i = startIdx; i < _cards.length; i++) {
        final url = GameContent.getSupabaseImageUrl(_cards[i]);
        precacheImage(CachedNetworkImageProvider(url), context);
      }
    }
  }

  void _recordCurrentWord() {
    if (_cards.isNotEmpty && _currentIndex < _cards.length) {
      final current = _cards[_currentIndex];
      LearningProgressService.instance.recordBasicVocabLearned(
        current.en,
        category: current.category,
      );
    }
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
    _pageController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  void _nextCard() {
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
    final title = widget.topicTitle ?? 'Từ Vựng Không Giới Hạn';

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
                fontWeight: FontWeight.bold,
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
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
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
          IconButton(
            tooltip: 'Đổi chủ đề',
            icon: const Icon(Icons.category_rounded, color: AppColors.primary),
            onPressed: () => TopicSelectionSheet.show(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Status row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Đã lật: ${_currentIndex + 1} thẻ',
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.amber, size: 20),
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
                    // Sinh thêm thẻ liên tục khi gần tới cuối
                    if (_currentIndex >= _cards.length - 3) {
                      _generateMoreCards(10, precache: false);
                    }
                  });
                  _recordCurrentWord();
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
                        child: Transform.scale(
                          scale: value,
                          child: child,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8.0, vertical: 16.0),
                      child: FlipCard(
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
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => TopicSelectionSheet.show(context),
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                          const Icon(Icons.swap_horiz_rounded,
                              size: 18, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            'Đổi chủ đề',
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _nextCard,
                    icon: const Icon(Icons.arrow_circle_right_rounded),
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
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 150),
                        fadeOutDuration: const Duration(milliseconds: 150),
                        memCacheWidth: 600,
                        memCacheHeight: 600,
                        imageBuilder: (context, imageProvider) => Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            image: DecorationImage(
                              image: imageProvider,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        placeholder: (context, url) => Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.broken_image_rounded,
                              color: AppColors.error,
                              size: 64,
                            ),
                          ),
                        ),
                      ),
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
                      icon: const Icon(Icons.volume_up_rounded, color: Colors.white),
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
