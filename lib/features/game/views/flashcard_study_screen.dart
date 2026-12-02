import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flip_card/flip_card.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/game_interaction_provider.dart';
import '../models/game_question.dart';
import 'multiple_choice_game_screen.dart';

class FlashcardStudyScreen extends ConsumerStatefulWidget {
  final String gameName;
  final String gameTitle;
  final List<GameQuestion> questions;

  const FlashcardStudyScreen({
    super.key,
    required this.gameName,
    required this.gameTitle,
    required this.questions,
  });

  @override
  ConsumerState<FlashcardStudyScreen> createState() => _FlashcardStudyScreenState();
}

class _FlashcardStudyScreenState extends ConsumerState<FlashcardStudyScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(isGameActiveProvider.notifier).state = true;
        _speakCurrentCard();
      }
    });
    _pageController = PageController(viewportFraction: 0.85);
  }

  void _speakCurrentCard() {
    if (!TtsService.instance.isEnabled) return;
    if (_currentIndex < 0 || _currentIndex >= widget.questions.length) return;
    final word = _extractEnglishWord(widget.questions[_currentIndex].prompt);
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
    ref.read(isGameActiveProvider.notifier).state = false;
    _pageController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  void _nextCard() {
    if (_currentIndex < widget.questions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _startChallenge() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MultipleChoiceGameScreen(
          gameName: widget.gameName,
          gameTitle: widget.gameTitle,
          questions: widget.questions,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Vocabulary Study',
          style: GoogleFonts.baloo2(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(
              padding: EdgeInsets.zero,
              onToggled: (enabled) {
                if (enabled) {
                  _speakCurrentCard();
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
            const SizedBox(height: 16),
            // Progress indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Card ${_currentIndex + 1}/${widget.questions.length}',
                    style: GoogleFonts.baloo2(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.lightbulb_outline, color: Colors.amber, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        'Tap to flip',
                        style: GoogleFonts.baloo2(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Linear Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (_currentIndex + 1) / widget.questions.length,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Flashcard Carousel
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                  _speakCurrentCard();
                },
                itemCount: widget.questions.length,
                itemBuilder: (context, index) {
                  final word = widget.questions[index];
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
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16.0),
                      child: FlipCard(
                        direction: FlipDirection.HORIZONTAL,
                        front: _buildCardFront(_extractEnglishWord(word.prompt)),
                        back: _buildCardBack(_extractEnglishWord(word.prompt), word.correctAnswer),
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
                    iconSize: 48,
                    color: _currentIndex > 0 ? AppColors.primary : Colors.grey.withValues(alpha: 0.3),
                  ),
                  
                  if (_currentIndex == widget.questions.length - 1)
                    ElevatedButton.icon(
                      onPressed: _startChallenge,
                      icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                      label: Text(
                        'Start Challenge',
                        style: GoogleFonts.baloo2(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 4,
                      ),
                    )
                  else
                    const SizedBox(width: 150), // placeholder to keep alignment
                    
                  IconButton(
                    onPressed: _currentIndex < widget.questions.length - 1 ? _nextCard : null,
                    icon: const Icon(Icons.arrow_circle_right_rounded),
                    iconSize: 48,
                    color: _currentIndex < widget.questions.length - 1 ? AppColors.primary : Colors.grey.withValues(alpha: 0.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardFront(String word) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFCFE5FF),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00375A).withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFBAE6FD),
          width: 2,
        ),
      ),
      child: Stack(
        children: [
          // Glossy pill reflection
          Positioned(
            top: 14,
            left: 18,
            child: Transform.rotate(
              angle: -0.26,
              child: Container(
                width: 32,
                height: 9,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ENGLISH VOCABULARY 🇬🇧',
                      style: GoogleFonts.baloo2(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00375A),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    word,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.baloo2(
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF00375A),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Tap card to flip',
                    style: GoogleFonts.baloo2(
                      fontSize: 13,
                      color: const Color(0xFF00375A).withValues(alpha: 0.6),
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

  String _extractEnglishWord(String prompt) {
    final match = RegExp(r'Từ "(.*?)"').firstMatch(prompt);
    if (match != null && match.groupCount >= 1) {
      return match.group(1)!;
    }
    return prompt;
  }

  Widget _buildCardBack(String word, String meaning) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF00629D),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00629D).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Glossy pill reflection
          Positioned(
            top: 14,
            left: 18,
            child: Transform.rotate(
              angle: -0.26,
              child: Container(
                width: 32,
                height: 9,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          word,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.baloo2(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Audio Button (Clean Circular style)
                      GestureDetector(
                        onTap: () => _speak(word),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(
                            Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Container(
                    height: 2,
                    width: 80,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    meaning,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.baloo2(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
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
}
