import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/widgets/game_sound_toggle_button.dart';
import '../../../core/widgets/mini_game_timer.dart';
import '../../../core/providers/game_interaction_provider.dart';
import '../../../core/constants/game_code_registry.dart';
import '../../../core/services/game_score_sync_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/game_question.dart';
import '../constants/game_content.dart';
import '../utils/game_rating_logic.dart';
import 'package:google_fonts/google_fonts.dart';
import 'common/mini_game_rank_banner.dart';

class MultipleChoiceGameScreen extends ConsumerStatefulWidget {
  final String gameName;
  final String gameTitle;
  final List<GameQuestion> questions;
  final int timeLimitInSeconds;
  final String level;

  const MultipleChoiceGameScreen({
    super.key,
    required this.gameName,
    required this.gameTitle,
    required this.questions,
    this.timeLimitInSeconds = 6,
    this.level = '1',
  });

  @override
  ConsumerState<MultipleChoiceGameScreen> createState() => _MultipleChoiceGameScreenState();
}

class _MultipleChoiceGameScreenState extends ConsumerState<MultipleChoiceGameScreen>
    with WidgetsBindingObserver {
  final Stopwatch _gameStopwatch = Stopwatch();
  Timer? _elapsedTicker;
  int _elapsedSeconds = 0;
  DateTime _lastInteractionAt = DateTime.now();
  String _elapsedTimeString = '00:00';
  
  int _currentQuestionIndex = 0;
  int _correctAnswersCount = 0;
  int _score = 0;
  int _stars = 0;
  
  int? _selectedChoiceIndex;
  bool _hasAnswered = false;
  bool _canAnswer = false; // Khóa chặn spam đáp án
  bool _isTransitioning = false; // Đang trong quá trình chuyển câu hỏi
  bool _isGameOver = false;
  bool _isSavingScore = false;
  bool _autoEndedByIdle = false;
  bool _isQuitDialogOpen = false;
  bool _showPictureGuessHint = false;
  bool _roundAudioEnabled = true; // Mặc định ON mỗi lượt chơi Picture Guess
  late List<String?> _userAnswers;
  late List<bool?> _questionResults;
  dynamic _gameActiveNotifier;

  bool get _isPictureGuess => widget.gameName == 'picture_guess';
  bool get _isFlashcardSpeed => widget.gameName == 'flashcard_speed';
  bool get _isMathTemplateGame =>
      widget.gameName == 'counting' || widget.gameName == 'math_ops';
  bool get _usesUnifiedTemplate =>
      _isPictureGuess || _isFlashcardSpeed || _isMathTemplateGame;

  QuestionGameScoringConfig get _scoringConfig =>
      QuestionGameScoringConfig.forGame(widget.gameName, level: widget.level);

  bool get _isEnglishGame {
    final cleanCode = GameCodeRegistry.getCodeFromInternalName(widget.gameName);
    return GameCodeRegistry.isEnglishGame(cleanCode) ||
        GameCodeRegistry.isEnglishGame(widget.gameName) ||
        cleanCode.startsWith('E');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Initialize user answers and question results lists
    _userAnswers = List.filled(widget.questions.length, null);
    _questionResults = List.filled(widget.questions.length, null);
    _lastInteractionAt = DateTime.now();

    _gameStopwatch.start();
    _startElapsedTicker();
    _startQuestion();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _gameActiveNotifier = ref.read(isGameActiveProvider.notifier);
      _gameActiveNotifier?.state = true;
      _precacheImages();
    });
  }

  void _startElapsedTicker() {
    _elapsedTicker?.cancel();
    _elapsedTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isGameOver || _isQuitDialogOpen) return;
      final idleSeconds = DateTime.now().difference(_lastInteractionAt).inSeconds;
      if (idleSeconds >= kMiniGameIdleTimeoutSeconds) {
        _endGameAndSaveScore(autoEndedByIdle: true);
        return;
      }
      final nextElapsed = _gameStopwatch.elapsed.inSeconds;
      if (nextElapsed != _elapsedSeconds) {
        setState(() => _elapsedSeconds = nextElapsed);
      }
    });
  }

  void _recordInteraction() {
    _lastInteractionAt = DateTime.now();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isGameOver || _isQuitDialogOpen) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _gameStopwatch.stop();
    } else if (state == AppLifecycleState.resumed) {
      final idleSeconds = DateTime.now().difference(_lastInteractionAt).inSeconds;
      if (idleSeconds >= kMiniGameIdleTimeoutSeconds) {
        _endGameAndSaveScore(autoEndedByIdle: true);
      } else {
        _gameStopwatch.start();
      }
    }
  }

  void _precacheImages() {
    for (final q in widget.questions) {
      final asset = q.visualAsset;
      if (asset != null && mounted) {
        if (asset.startsWith('http://') || asset.startsWith('https://')) {
          precacheImage(CachedNetworkImageProvider(asset), context, onError: (_, _) {});
        } else if (asset.startsWith('assets/') || asset.startsWith('ImageFolder/')) {
          precacheImage(AssetImage(asset), context, onError: (_, _) {});
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final notifier = _gameActiveNotifier;
    Future.microtask(() {
      try {
        notifier?.state = false;
      } catch (_) {}
    });
    _elapsedTicker?.cancel();
    _gameStopwatch.stop();
    TtsService.instance.stopAll();
    super.dispose();
  }

  void _startQuestion() {
    setState(() {
      _selectedChoiceIndex = null;
      _hasAnswered = false;
      _canAnswer = false; // Tạm thời khóa để triệt tiêu các cú spam tap từ câu trước
      _isTransitioning = false;
      _showPictureGuessHint = false;
    });

    _speakCurrentQuestion();

    // Buffer 300ms chống spam: loại bỏ triệt để các cú chạm liên tục sót lại
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && !_hasAnswered && !_isTransitioning && !_isGameOver) {
        setState(() {
          _canAnswer = true;
        });
      }
    });
  }

  void _speakCurrentQuestion() {
    if ((_usesUnifiedTemplate || widget.gameName == 'comparison') && !_roundAudioEnabled) return;
    if (!TtsService.instance.isEnabled) return;
    if (_currentQuestionIndex < 0 || _currentQuestionIndex >= widget.questions.length) return;
    final currentQuestion = widget.questions[_currentQuestionIndex];
    TtsService.instance.stopAll();
    if (_isEnglishGame) {
      TtsService.instance.speakEnglish(currentQuestion.prompt);
    } else {
      TtsService.instance.speakVietnamese(currentQuestion.prompt);
    }
  }

  void _togglePictureGuessAudio() {
    _recordInteraction();
    setState(() {
      _roundAudioEnabled = !_roundAudioEnabled;
    });
    if (_roundAudioEnabled) {
      _speakCurrentQuestion();
    } else {
      TtsService.instance.stopAll();
    }
  }

  void _selectPictureGuessChoice(int choiceIndex) {
    if (!_canAnswer || _hasAnswered || _isTransitioning || _isGameOver) return;
    _recordInteraction();
    setState(() {
      _selectedChoiceIndex = choiceIndex;
    });
  }

  void _togglePictureGuessHint() {
    if (_isGameOver || _isTransitioning) return;
    _recordInteraction();
    setState(() {
      _showPictureGuessHint = !_showPictureGuessHint;
    });
  }

  void _submitPictureGuessAnswer() {
    if (_selectedChoiceIndex == null) return;
    final currentQuestion = widget.questions[_currentQuestionIndex];
    if (_selectedChoiceIndex! < 0 || _selectedChoiceIndex! >= currentQuestion.choices.length) {
      return;
    }
    _handleAnswer(_selectedChoiceIndex!, currentQuestion.choices[_selectedChoiceIndex!]);
  }

  String _resolvePictureGuessTopic(String answer) {
    final target = answer.trim().toLowerCase();
    for (final item in GameContent.allVocab) {
      if (item.en.trim().toLowerCase() == target) {
        final raw = item.category.trim().toLowerCase();
        if (raw == 'vegatable') return 'VEGETABLES';
        if (raw == 'animal') return 'ANIMALS';
        return item.category.trim().toUpperCase();
      }
    }
    return 'VOCABULARY';
  }

  void _handleAnswer(int choiceIndex, String answerValue) {
    // Chặn triệt để spam tap, multi-touch hoặc tap khi chưa mở khóa / đang chuyển câu
    if (!_canAnswer || _hasAnswered || _isTransitioning || _isGameOver) return;
    _recordInteraction();

    setState(() {
      _canAnswer = false;
      _hasAnswered = true;
      _isTransitioning = true;
      _selectedChoiceIndex = choiceIndex;
      _userAnswers[_currentQuestionIndex] = answerValue;
      
      final currentQuestion = widget.questions[_currentQuestionIndex];
      final isCorrect = answerValue == currentQuestion.correctAnswer;
      
      _questionResults[_currentQuestionIndex] = isCorrect;

      if (isCorrect) {
        _correctAnswersCount++;
      }
    });

    // Thời gian chờ chuyển câu: 850ms cho comparison để bé quan sát cân thăng bằng nghiêng cơ học, 380ms cho các game khác
    final delayMs = widget.gameName == 'comparison' ? 850 : 380;
    Future.delayed(Duration(milliseconds: delayMs), () {
      if (!mounted || _isGameOver) return;
      if (_currentQuestionIndex < widget.questions.length - 1) {
        setState(() {
          _currentQuestionIndex++;
        });
        _startQuestion();
      } else {
        _endGameAndSaveScore();
      }
    });
  }

  void _endGameAndSaveScore({bool autoEndedByIdle = false}) async {
    if (_isGameOver) return;
    _elapsedTicker?.cancel();
    _gameStopwatch.stop();
    final rawElapsedSeconds = _gameStopwatch.elapsed.inSeconds;

    if (autoEndedByIdle) {
      for (int i = 0; i < _questionResults.length; i++) {
        _questionResults[i] ??= false;
      }
    }

    final result = calculateQuestionGameResult(
      config: _scoringConfig,
      correctCount: _correctAnswersCount,
      elapsedSeconds: rawElapsedSeconds,
      autoEndedByIdle: autoEndedByIdle,
    );

    setState(() {
      _autoEndedByIdle = autoEndedByIdle;
      _score = result.totalScore;
      _stars = result.stars;
      _elapsedTimeString = GameCountUpTimer.formatSeconds(result.clampedDurationSeconds);
      _isGameOver = true;
      _isSavingScore = true;
    });

    final cleanGameCode = GameCodeRegistry.getCodeFromInternalName(widget.gameName);
    final cleanLevel = GameCodeRegistry.resolveLevel(widget.level);

    try {
      final authState = ref.read(authProvider);
      final memberName = authState.username ?? 'Học sinh';
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: cleanGameCode,
        level: cleanLevel,
        score: _score,
        stars: _stars,
        durationSeconds: result.clampedDurationSeconds,
        memberName: memberName,
      );
    } catch (e) {
      debugPrint('Error saving score in MultipleChoiceGameScreen: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSavingScore = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isGameOver) {
      return _buildSummaryView();
    }

    final currentQuestion = widget.questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / widget.questions.length;
    final remaining = widget.questions.length - _currentQuestionIndex;
    final isNearEnd = remaining <= 3;

    const timerColor = Color(0xFF0284C7);
    const timerBg = Colors.white;
    const timerBorder = Color(0xFFBAE6FD);

    // Cách 1: Chạm trực tiếp vào hộp cho game So Sánh Trái Phải
    if (widget.gameName == 'comparison') {
      return _buildComparisonGameLayout(
        currentQuestion,
        progress,
        timerColor,
        isNearEnd: isNearEnd,
        remaining: remaining,
        remainingSeconds: _elapsedSeconds,
        timerBg: timerBg,
        timerBorder: timerBorder,
      );
    }

    // Template thống nhất cho Picture Guess, Đếm Số Nhanh (counting) và Tính Nhanh (math_ops)
    if (_usesUnifiedTemplate) {
      return _buildPictureGuessLayout(currentQuestion);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.gameTitle,
          style: GoogleFonts.baloo2(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF00375A),
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => _showQuitConfirmation(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GameSoundToggleButton(
              padding: EdgeInsets.zero,
              onToggled: (enabled) {
                if (enabled) {
                  _speakCurrentQuestion();
                } else {
                  TtsService.instance.stopAll();
                }
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header Progress & Timer Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isNearEnd ? const Color(0xFFFFFBEB) : const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isNearEnd ? const Color(0xFFFDE68A) : const Color(0xFFBAE6FD),
                      ),
                    ),
                    child: isNearEnd
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 15),
                              const SizedBox(width: 5),
                              Text(
                                _isEnglishGame
                                    ? 'Question ${_currentQuestionIndex + 1}/${widget.questions.length} • Final Sprint'
                                    : 'Câu ${_currentQuestionIndex + 1}/${widget.questions.length} • Về đích',
                                style: GoogleFonts.baloo2(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _isEnglishGame
                                ? 'Question ${_currentQuestionIndex + 1}/${widget.questions.length}'
                                : 'Câu ${_currentQuestionIndex + 1}/${widget.questions.length}',
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0284C7),
                            ),
                          ),
                  ),

                  // Count-up Timer Pill (ADR-08, Format MM:SS)
                  GameCountUpTimer(
                    elapsedSeconds: _elapsedSeconds,
                    margin: EdgeInsets.zero,
                    bgColor: timerBg,
                    borderColor: timerBorder,
                    textColor: timerColor,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 2. Thẻ Bé Ong Hội Thoại & Thanh Tiến Trình (LUÔN HIỆN XUYÊN SUỐT GAME)
              _buildMascotCard(remaining),
              const SizedBox(height: 10),

              // 3. Question/Prompt Arena (Card-in-Card Style as in screentinhnhanh)
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFCCE3F5), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00629D).withValues(alpha: 0.05),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Tag Thử thách về đích (kèm icon 📢 duy nhất ở 3 câu cuối)
                      if (isNearEnd) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('📢', style: TextStyle(fontSize: 12)),
                              const SizedBox(width: 6),
                              Text(
                                _isEnglishGame
                                    ? 'Final Sprint Challenge with Bee'
                                    : 'Thử thách về đích cùng Bé Ong',
                                style: GoogleFonts.baloo2(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      // Khung câu hỏi phụ bên trong (Card-in-Card nền xanh nhạt Color(0xFFF0F5FA))
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0F5FA),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.center,
                          child: Center(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    currentQuestion.prompt,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.baloo2(
                                      fontSize: currentQuestion.prompt.length > 60
                                          ? 17.5
                                          : (currentQuestion.prompt.length > 30 ? 20.5 : 24.0),
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF00588A),
                                      height: 1.35,
                                    ),
                                  ),
                                  if (currentQuestion.comparisonLeft != null ||
                                      (currentQuestion.visualAsset != null &&
                                          currentQuestion.visualAsset!.isNotEmpty)) ...[
                                    const SizedBox(height: 10),
                                    _buildQuestionPrompt(currentQuestion),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 4. Answer options Grid (Pastel Toy Card Style)
              Expanded(
                flex: 3,
                child: _buildChoicesGrid(currentQuestion),
              ),

              // Lược bỏ hoàn toàn thanh tiến trình đáy cũ
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPictureGuessLayout(GameQuestion currentQuestion) {
    final asset = currentQuestion.visualAsset ?? '';
    final isMath = _isMathTemplateGame;
    final quotedWord = _isFlashcardSpeed
        ? RegExp(r'"([^"]+)"').firstMatch(currentQuestion.prompt)?.group(1)
        : null;
    final vocabKey = quotedWord ?? currentQuestion.correctAnswer;
    final topicLabel = isMath
        ? (widget.gameName == 'counting'
            ? 'Đếm từng hình từ trái sang phải'
            : 'Tính hàng đơn vị trước, hàng chục sau')
        : _resolvePictureGuessTopic(vocabKey);
    final defaultTag = isMath
        ? (widget.gameName == 'counting' ? 'ĐẾM SỐ' : 'TÍNH NHANH')
        : (_isFlashcardSpeed ? 'FLASHCARD' : 'VOCABULARY');
    final liveScore = _correctAnswersCount * _scoringConfig.pointsPerCorrect;
    const optionLetters = ['A', 'B', 'C', 'D'];
    final canSubmit = _canAnswer && !_hasAnswered && !_isTransitioning && _selectedChoiceIndex != null;

    Widget buildContent(bool isCompactHeight) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          isCompactHeight ? 8 : 10,
          16,
          isCompactHeight ? 8 : 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Unified Cobalt Header (template.html — KHÔNG đặt nút loa trên header)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Back',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white24,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _showQuitConfirmation,
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                widget.gameTitle,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.baloo2(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isMath ? 'TOÁN' : 'EN',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF002D77),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildPictureGuessMetric(
                        isMath ? 'Câu' : 'Question',
                        '${_currentQuestionIndex + 1} / ${widget.questions.length}',
                      ),
                      const SizedBox(width: 6),
                      _buildPictureGuessMetric(
                        isMath ? 'Thời gian' : 'Time',
                        GameCountUpTimer.formatSeconds(_elapsedSeconds),
                      ),
                      const SizedBox(width: 6),
                      _buildPictureGuessMetric(
                        isMath ? 'Điểm' : 'Score',
                        '$liveScore',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: isCompactHeight ? 8 : 12),

            // 2. Main Picture Question Card (Word Scramble Expanded+LayoutBuilder+BoxFit.contain)
            Expanded(
              child: Container(
                key: const Key('picture-guess-clue-card'),
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hàng Tag (trái) + Nút loa sát góc phải
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              key: const Key('picture-guess-clue-tag'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _showPictureGuessHint
                                    ? (isMath
                                        ? 'GỢI Ý: $topicLabel'
                                        : 'TOPIC: $topicLabel')
                                    : defaultTag,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          key: const Key('picture-guess-speaker-button'),
                          tooltip: _roundAudioEnabled
                              ? 'Mute audio for this round'
                              : 'Audio muted (tap to unmute)',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 36,
                          ),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: _roundAudioEnabled
                                ? AppColors.primaryLight
                                : const Color(0xFFFEE2E2),
                            foregroundColor: _roundAudioEnabled
                                ? AppColors.primary
                                : const Color(0xFFDC2626),
                            side: _roundAudioEnabled
                                ? BorderSide.none
                                : const BorderSide(
                                    color: Color(0xFFFCA5A5),
                                    width: 1.2,
                                  ),
                          ),
                          onPressed: _togglePictureGuessAudio,
                          icon: Icon(
                            _roundAudioEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    // Text câu hỏi căn giữa cân đối dọc giữa hàng Tag và khung ảnh
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 10, 10, 10),
                      child: Text(
                        currentQuestion.prompt,
                        key: const Key('picture-guess-prompt-text'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    // Khung trung tâm: Picture Guess & Flashcard Speed dùng ảnh chủ đề, game Toán dùng visual Toán thuần
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: isMath
                            ? _buildMathTemplateVisual(asset)
                            : _buildPictureGuessImage(asset, vocabKey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: isCompactHeight ? 8 : 12),

            // 3. Soft Cobalt-Light 2x2 Answer Grid (template.html, ADR-07: không lộ đúng/sai)
            Container(
              key: const Key('picture-guess-options-grid'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isMath
                        ? 'CHỌN ĐÁP ÁN ĐÚNG'
                        : (_isFlashcardSpeed
                            ? 'CHOOSE THE CORRECT MEANING'
                            : 'CHOOSE THE CORRECT WORD'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (int row = 0; row < 2; row++) ...[
                    if (row > 0) const SizedBox(height: 10),
                    Row(
                      children: [
                        for (int col = 0; col < 2; col++) ...[
                          if (col > 0) const SizedBox(width: 10),
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final idx = row * 2 + col;
                                if (idx >= currentQuestion.choices.length) {
                                  return const SizedBox.shrink();
                                }
                                final label = currentQuestion.choices[idx];
                                final isSelected = _selectedChoiceIndex == idx;
                                return InkWell(
                                  key: Key('picture-guess-option-$idx'),
                                  onTap: () => _selectPictureGuessChoice(idx),
                                  borderRadius: BorderRadius.circular(16),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.background
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.border,
                                        width: isSelected ? 2.0 : 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primary
                                                : AppColors.primaryLight,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            optionLetters[idx % optionLetters.length],
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: isSelected
                                                  ? Colors.white
                                                  : AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            label,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 34),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: isCompactHeight ? 8 : 12),

            // 4. Bottom 2-Action Dock: Hint + Submit (template.html)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('picture-guess-hint-button'),
                    onPressed: _togglePictureGuessHint,
                    icon: const Icon(Icons.lightbulb_rounded, size: 18),
                    label: Text(
                      isMath ? 'Gợi ý' : 'Hint',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _showPictureGuessHint
                          ? AppColors.primaryLight
                          : AppColors.surface,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    key: const Key('picture-guess-submit-button'),
                    onPressed: canSubmit ? _submitPictureGuessAnswer : null,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      isMath ? 'Trả lời' : 'Submit',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF94A3B8),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompactHeight = constraints.maxHeight < 580;
                if (isCompactHeight) {
                  return SingleChildScrollView(
                    child: SizedBox(
                      height: 580,
                      child: buildContent(true),
                    ),
                  );
                }
                return SizedBox(
                  height: constraints.maxHeight,
                  child: buildContent(false),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMathTemplateVisual(String asset) {
    final isCounting = widget.gameName == 'counting';
    final items = asset.characters.where((c) => c.trim().isNotEmpty).toList();
    return Container(
      key: const Key('math-template-visual'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: isCounting
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  runAlignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: items
                      .map((e) => Text(e, style: const TextStyle(fontSize: 44)))
                      .toList(),
                ),
              )
            : Text(
                asset,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: 1.2,
                ),
              ),
      ),
    );
  }

  Widget _buildPictureGuessImage(String asset, String correctAnswer) {
    if (asset.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, imgConstraints) {
        final maxH = imgConstraints.maxHeight.isFinite
            ? imgConstraints.maxHeight
            : 180.0;
        final maxW = imgConstraints.maxWidth.isFinite
            ? imgConstraints.maxWidth
            : 280.0;
        final emojiFallback = GameContent.getVocabEmoji(correctAnswer);
        final fallback = Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.center,
          child: Text(
            emojiFallback,
            style: TextStyle(fontSize: (min(maxW, maxH) * 0.48).clamp(36.0, 76.0)),
          ),
        );

        Widget content;
        if (asset.startsWith('http://') || asset.startsWith('https://')) {
          content = CachedNetworkImage(
            imageUrl: asset,
            fit: BoxFit.contain,
            fadeInDuration: const Duration(milliseconds: 150),
            fadeOutDuration: const Duration(milliseconds: 150),
            placeholder: (_, _) => fallback,
            errorWidget: (_, _, _) => fallback,
          );
        } else if (asset.startsWith('assets/') || asset.startsWith('ImageFolder/')) {
          content = Image.asset(
            asset,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => fallback,
          );
        } else {
          content = Center(
            child: Text(
              asset,
              style: TextStyle(fontSize: (min(maxW, maxH) * 0.52).clamp(40.0, 84.0)),
            ),
          );
        }

        return SizedBox(
          key: const Key('picture-guess-image'),
          width: maxW,
          height: maxH,
          child: Semantics(
            label: 'Picture clue',
            image: true,
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPictureGuessMetric(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisualAsset(
    String asset, {
    double? size,
    double? height,
    double? width,
    double fontSize = 54.0,
    double borderRadius = 20.0,
    String? fallbackEmoji,
  }) {
    final double targetWidth = size ?? width ?? height ?? 136.0;
    final double targetHeight = size ?? height ?? width ?? 136.0;

    if (asset.startsWith('http://') || asset.startsWith('https://')) {
      return Container(
        width: targetWidth,
        height: targetHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: CachedNetworkImage(
          imageUrl: asset,
          width: targetWidth,
          height: targetHeight,
          fit: BoxFit.cover,
          fadeInDuration: const Duration(milliseconds: 150),
          fadeOutDuration: const Duration(milliseconds: 150),
          memCacheWidth: 400,
          memCacheHeight: 400,
          imageBuilder: (context, imageProvider) => Container(
            width: targetWidth,
            height: targetHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              image: DecorationImage(
                image: imageProvider,
                fit: BoxFit.cover,
              ),
            ),
          ),
          placeholder: (context, url) => Container(
            width: targetWidth,
            height: targetHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            width: targetWidth,
            height: targetHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Center(
              child: fallbackEmoji != null
                  ? Text(fallbackEmoji, style: TextStyle(fontSize: fontSize))
                  : const Icon(
                Icons.broken_image_rounded,
                color: AppColors.error,
                size: 40,
              ),
            ),
          ),
        ),
      );
    } else if (asset.startsWith('assets/') || asset.startsWith('ImageFolder/')) {
      return Container(
        width: targetWidth,
        height: targetHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          asset,
          width: targetWidth,
          height: targetHeight,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            width: targetWidth,
            height: targetHeight,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: const Center(
              child: Icon(
                Icons.broken_image_rounded,
                color: AppColors.error,
                size: 40,
              ),
            ),
          ),
        ),
      );
    } else {
      // It's likely an emoji or a short text count (e.g. '🍎🍎🍎')
      double adjustedFontSize = fontSize;
      if (asset.length > 5) {
        adjustedFontSize = fontSize * 0.7;
      }
      if (asset.length > 10) {
        adjustedFontSize = fontSize * 0.5;
      }
      return Text(
        asset,
        textAlign: TextAlign.center,
        style: GoogleFonts.baloo2(fontSize: adjustedFontSize),
      );
    }
  }

  Widget _buildQuestionPrompt(GameQuestion question) {
    // If it's a Left-Right Comparison question
    if (question.comparisonLeft != null && question.comparisonRight != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Left panel
              Expanded(
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: _buildVisualAsset(question.comparisonLeft!, size: 100.0, fontSize: 46),
                ),
              ),
              const SizedBox(width: 16),
              // Right panel
              Expanded(
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: _buildVisualAsset(question.comparisonRight!, size: 100.0, fontSize: 46),
                ),
              ),
            ],
          ),
        ],
      );
    }

    // Default question type (image/emoji/math formula)
    if (question.visualAsset == null) return const SizedBox.shrink();

    final asset = question.visualAsset!;
    final bool isImage = asset.startsWith('http://') ||
        asset.startsWith('https://') ||
        asset.startsWith('assets/') ||
        asset.startsWith('ImageFolder/');

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isImage)
          // Thống nhất hình vuông góc bo tròn (140x140, borderRadius 20), không dùng khung
          _buildVisualAsset(
            asset,
            size: 140.0,
            borderRadius: 20.0,
            fallbackEmoji: widget.gameName == 'picture_guess'
                ? GameContent.getVocabEmoji(question.correctAnswer)
                : null,
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: _buildVisualAsset(asset, size: 120.0, fontSize: 50),
          ),
      ],
    );
  }

  double _calculateUniformChoiceFontSize(List<String> choices) {
    if (choices.isEmpty) return 22.0;
    final maxLen = choices.fold<int>(0, (max, c) => c.length > max ? c.length : max);
    if (maxLen > 18) {
      return 16.5;
    } else if (maxLen > 14) {
      return 18.0;
    } else if (maxLen > 10) {
      return 19.5;
    } else if (maxLen > 5) {
      return 22.0;
    } else if (maxLen > 2) {
      return 24.0;
    } else {
      return 28.0;
    }
  }

  Widget _buildChoicesGrid(GameQuestion question) {
    final List<String> allChoices;
    if (widget.gameName == 'comparison') {
      allChoices = const ['Bên trái', 'Bên phải', 'Bằng nhau'];
    } else {
      allChoices = question.choices;
    }
    final uniformFontSize = _calculateUniformChoiceFontSize(allChoices);

    if (widget.gameName == 'comparison') {
      final choices = allChoices;
      return Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildChoiceButton(0, question, customValue: choices[0], fontSize: uniformFontSize)),
                const SizedBox(width: 14),
                Expanded(child: _buildChoiceButton(1, question, customValue: choices[1], fontSize: uniformFontSize)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Expanded(flex: 4, child: _buildChoiceButton(2, question, customValue: choices[2], fontSize: uniformFontSize)),
                      const Spacer(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final choicesCount = question.choices.length;
    if (choicesCount == 4) {
      return Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildChoiceButton(0, question, fontSize: uniformFontSize)),
                const SizedBox(width: 14),
                Expanded(child: _buildChoiceButton(1, question, fontSize: uniformFontSize)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildChoiceButton(2, question, fontSize: uniformFontSize)),
                const SizedBox(width: 14),
                Expanded(child: _buildChoiceButton(3, question, fontSize: uniformFontSize)),
              ],
            ),
          ),
        ],
      );
    } else if (choicesCount == 3) {
      return Column(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildChoiceButton(0, question, fontSize: uniformFontSize)),
                const SizedBox(width: 14),
                Expanded(child: _buildChoiceButton(1, question, fontSize: uniformFontSize)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Spacer(),
                      Expanded(flex: 4, child: _buildChoiceButton(2, question, fontSize: uniformFontSize)),
                      const Spacer(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (choicesCount == 2) {
      return Center(
        child: SizedBox(
          height: 76,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildChoiceButton(0, question, fontSize: uniformFontSize)),
              const SizedBox(width: 14),
              Expanded(child: _buildChoiceButton(1, question, fontSize: uniformFontSize)),
            ],
          ),
        ),
      );
    } else {
      return Column(
        children: List.generate(
          choicesCount,
          (index) => Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildChoiceButton(index, question, fontSize: uniformFontSize)),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  Widget _buildChoiceButton(
    int index,
    GameQuestion question, {
    String? customValue,
    double? fontSize,
  }) {
    final choiceValue = customValue ?? question.choices[index];
    final isSelected = (_selectedChoiceIndex == index);
    final labels = ['A', 'B', 'C', 'D'];
    final label = labels[index % 4];

    return GestureDetector(
      onTap: (!_canAnswer || _hasAnswered || _isTransitioning) ? null : () => _handleAnswer(index, choiceValue),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: double.infinity,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            // Ký hiệu (A, B, C, D) ở góc trên bên trái khung, cách mép vừa vặn
            Positioned(
              top: 10,
              left: 12,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: GoogleFonts.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            // Nội dung đáp án nằm ở chính giữa trung tâm ô
            Positioned.fill(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text(
                    choiceValue,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.baloo2(
                      fontSize: fontSize ?? 20,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                      height: 1.25,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMascotDialogue(int remaining) {
    if (_isEnglishGame) {
      if (remaining == 1) {
        return 'Keep going! Only 1 question left! 🐝';
      } else if (remaining == 2) {
        return 'Keep going! Only 2 questions left! 🐝';
      } else if (remaining == 3) {
        return 'Keep going! Only 3 questions left! 🐝';
      }
      return 'Let\'s solve fast with Bee and bring sweet honey home!';
    }

    if (remaining == 1) {
      return 'Cố lên! Chỉ còn 1 câu nữa thôi bé ơi! 🐝';
    } else if (remaining == 2) {
      return 'Cố lên! Còn 2 câu nữa thôi bé ơi! 🐝';
    } else if (remaining == 3) {
      return 'Cố lên! Còn 3 câu nữa thôi bé ơi! 🐝';
    }
    return 'Cùng Bé Ong tính thật nhanh để mang mật ngọt về tổ nào!';
  }

  Widget _buildMascotCard(int remaining) {
    final total = widget.questions.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar Bé Ong (huy hiệu ngôi sao xanh chỉ xuất hiện khi còn 3 câu cuối)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text('🐝', style: TextStyle(fontSize: 22)),
                  ),
                  if (remaining <= 3)
                    Positioned(
                      top: -1,
                      right: -1,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.star_rounded, size: 9, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),

              // Tên Mascot + Số câu + Câu thoại
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isEnglishGame ? 'Smart Bee' : 'Bé Ong Học Đi',
                          style: GoogleFonts.baloo2(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1E40AF),
                          ),
                        ),
                        Text(
                          _isEnglishGame
                              ? 'Question ${_currentQuestionIndex + 1} / $total'
                              : 'Câu ${_currentQuestionIndex + 1} / $total',
                          style: GoogleFonts.baloo2(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _getMascotDialogue(remaining),
                      style: GoogleFonts.baloo2(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF334155),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),

          // Thanh tiến trình phân đoạn
          Row(
            children: List.generate(total, (i) {
              final isDone = i < _currentQuestionIndex;
              final isCurrent = i == _currentQuestionIndex;
              Color segColor = const Color(0xFFDBEAFE);
              if (isDone) {
                segColor = const Color(0xFF2563EB); // xanh chủ đạo dịu
              } else if (isCurrent) {
                segColor = const Color(0xFF60A5FA); // xanh sáng nổi bật câu hiện tại
              }
              return Expanded(
                child: Container(
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: segColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showQuitConfirmation() async {
    _isQuitDialogOpen = true;
    _gameStopwatch.stop();
    final isEng = _isEnglishGame;
    final shouldQuit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEng ? 'Quit Game?' : 'Thoát Trò Chơi?'),
        content: Text(isEng
            ? 'Your current game progress and score will not be saved.'
            : 'Tiến trình chơi và điểm số của lượt này sẽ không được lưu lại.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(isEng ? 'Keep Playing' : 'Chơi tiếp'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(isEng ? 'Quit' : 'Thoát'),
          ),
        ],
      ),
    );
    _isQuitDialogOpen = false;
    if (!mounted) return;
    if (shouldQuit == true) {
      Navigator.pop(context);
    } else if (!_isGameOver) {
      _recordInteraction();
      _gameStopwatch.start();
    }
  }

  Widget _buildSummaryView() {
    final stars = _stars;
    final isEng = _isEnglishGame;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
              // Trophy Icon
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: stars > 0 ? const Color(0xFFFFF9E6) : AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    stars > 0 ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded,
                    color: stars > 0 ? Colors.amber : AppColors.primary,
                    size: 56,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              Text(
                stars > 0
                    ? (isEng ? 'Awesome! 🎉' : 'Tuyệt Vời! 🎉')
                    : (isEng ? 'Keep Trying! 💪' : 'Lần Sau Cố Gắng Hơn Nhé!'),
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color.lerp(AppColors.textPrimary, Colors.black, 0.3)!,
                ),
              ),
              const SizedBox(height: 4),
              
              Text(
                isEng
                    ? 'You answered $_correctAnswersCount/${widget.questions.length} questions correctly in $_elapsedTimeString.'
                    : 'Bạn đã trả lời đúng $_correctAnswersCount/${widget.questions.length} câu đố trong $_elapsedTimeString.',
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 14,
                  color: Color.lerp(AppColors.textSecondary, Colors.black, 0.3)!,
                ),
              ),
              if (_autoEndedByIdle) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text(
                    isEng
                        ? 'Round ended automatically after 10 minutes of inactivity.'
                        : 'Lượt chơi tự động kết thúc sau 10 phút không thao tác.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Animated Star Rating
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final active = index < stars;
                  return AnimatedScale(
                    scale: active ? 1.2 : 1.0,
                    duration: Duration(milliseconds: 300 + (index * 150)),
                    curve: Curves.elasticOut,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.star_rounded,
                        size: 36,
                        color: active ? Colors.amber : AppColors.border,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),

              // Time & Score Cards
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: Color.lerp(AppColors.primaryLight, AppColors.primary, 0.3)!,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            isEng ? 'Time' : 'Thời gian',
                            style: GoogleFonts.baloo2(fontSize: 12, color: AppColors.primary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _elapsedTimeString,
                            style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: Color.lerp(const Color(0xFFE8F8F5), AppColors.success, 0.3)!,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            isEng ? 'Score Earned' : 'Điểm cộng',
                            style: GoogleFonts.baloo2(fontSize: 12, color: AppColors.success),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '+$_score',
                            style: GoogleFonts.baloo2(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.success),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              MiniGameRankBanner(
                emphasized: true,
                gameName: widget.gameName,
                gameTitle: isEng ? GameCodeRegistry.getEnglishDisplayName(widget.gameName) : widget.gameTitle,
                currentScore: _score,
                isEnglish: isEng,
              ),

              // Detailed results table
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              Text(
                isEng ? 'Result Details 📊' : 'Chi Tiết Kết Quả 📊',
                style: GoogleFonts.baloo2(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color.lerp(AppColors.textPrimary, Colors.black, 0.3)!,
                ),
              ),
              const SizedBox(height: 12),
              _buildResultsTable(),
                  ],
                ),
              ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: ElevatedButton(
                    onPressed: _isSavingScore
                        ? null
                        : () {
                            Navigator.pop(context); // Quay về GameTab
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: _isSavingScore
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            isEng ? 'Back to Menu' : 'Quay lại danh mục',
                            style: GoogleFonts.baloo2(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              height: 1.2,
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

  Widget _buildResultsTable() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.0,
          ),
          itemCount: widget.questions.length,
          itemBuilder: (context, index) {
            final question = widget.questions[index];
            final userAnswer = _userAnswers[index];
            final isCorrect = userAnswer == question.correctAnswer;

            final Color color = isCorrect ? AppColors.success : AppColors.error;

            return InkWell(
              onTap: () => _showQuestionDetailDialog(index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: GoogleFonts.baloo2(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _showQuestionDetailDialog(int index) {
    final question = widget.questions[index];
    final userAnswer = _userAnswers[index];
    final List<String> choices = widget.gameName == 'comparison'
        ? ['Bên trái', 'Bên phải', 'Bằng nhau']
        : question.choices;

    final isEng = _isEnglishGame;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEng ? 'Question ${index + 1}' : 'Câu hỏi ${index + 1}',
                      style: GoogleFonts.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        question.prompt,
                        key: const Key('report-detail-prompt'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (question.visualAsset != null && question.visualAsset!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        if (_isPictureGuess)
                          SizedBox(
                            height: 110,
                            width: double.infinity,
                            child: _buildPictureGuessImage(
                              question.visualAsset!,
                              question.correctAnswer,
                            ),
                          )
                        else
                          _buildVisualAsset(
                            question.visualAsset!,
                            height: 80.0,
                            fontSize: 34,
                            fallbackEmoji: GameContent.getVocabEmoji(question.correctAnswer),
                          ),
                      ],
                      if (question.comparisonLeft != null && question.comparisonRight != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                alignment: Alignment.center,
                                child: _buildVisualAsset(question.comparisonLeft!, height: 60.0, fontSize: 30),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Container(
                                height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                alignment: Alignment.center,
                                child: _buildVisualAsset(question.comparisonRight!, height: 60.0, fontSize: 30),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isEng ? 'Options:' : 'Các đáp án:',
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Column(
                  children: choices.map((choice) {
                    final isCorrectAnswer = choice == question.correctAnswer;
                    final isUserSelection = choice == userAnswer;
                    
                    Color itemBgColor = AppColors.background;
                    Color itemBorderColor = AppColors.border.withValues(alpha: 0.5);
                    Color itemTextColor = AppColors.textPrimary;
                    Widget? suffixIcon;

                    if (isCorrectAnswer) {
                      itemBgColor = AppColors.success.withValues(alpha: 0.12);
                      itemBorderColor = AppColors.success;
                      itemTextColor = AppColors.success;
                      suffixIcon = const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20);
                    } else if (isUserSelection) {
                      itemBgColor = AppColors.error.withValues(alpha: 0.12);
                      itemBorderColor = AppColors.error;
                      itemTextColor = AppColors.error;
                      suffixIcon = const Icon(Icons.cancel_rounded, color: AppColors.error, size: 20);
                    }

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: itemBgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: itemBorderColor, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              choice,
                              style: GoogleFonts.baloo2(
                                fontSize: 12,
                                fontWeight: (isCorrectAnswer || isUserSelection)
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: itemTextColor,
                              ),
                            ),
                          ),
                          suffixIcon ?? const SizedBox.shrink(),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                if (userAnswer == null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.timer_outlined, color: Colors.orange, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          isEng ? 'Time ran out! ⏳' : 'Đã hết thời gian chọn đáp án! ⏳',
                          style: GoogleFonts.baloo2(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // CHIẾC CÂN TOÁN HỌC (CÁN CÂN THĂNG BẰNG CƠ HỌC)
  // ==========================================

  Widget _buildComparisonGameLayout(
    GameQuestion question,
    double progress,
    Color timerColor, {
    required bool isNearEnd,
    required int remaining,
    required int remainingSeconds,
    required Color timerBg,
    required Color timerBorder,
  }) {

    final leftItems = question.leftValues.map((v) => '${question.visualAsset} $v').toList();
    final rightItems = question.rightValues.map((v) => '${question.visualAsset} $v').toList();
    final leftCount = question.leftValues.fold(0, (a, b) => a + b);
    final rightCount = question.rightValues.fold(0, (a, b) => a + b);

    final isSelectedLeft = _selectedChoiceIndex == 0;
    final isSelectedRight = _selectedChoiceIndex == 1;
    final isSelectedEqual = _selectedChoiceIndex == 2;

    final isCorrectLeft = question.correctAnswer == 'Bên trái';
    final isCorrectRight = question.correctAnswer == 'Bên phải';
    final isCorrectEqual = question.correctAnswer == 'Bằng nhau';

    // Tính toán góc nghiêng cán cân và độ trĩu/bay của đĩa cân cơ học
    double beamTurns = 0.0;
    double needleTurns = 0.0;
    double leftOffsetY = 0.0;
    double rightOffsetY = 0.0;

    // Chỉ làm nghiêng cán cân khi người dùng ĐÃ CHỌN đáp án. Nếu hết giờ mà không chọn thì giữ cân bằng tuyệt đối
    if (_hasAnswered && _selectedChoiceIndex != null) {
      if (leftCount > rightCount) {
        // Bên trái nặng hơn -> rơi xuống, bên phải nhẹ hơn -> bay lên
        beamTurns = -0.021; // ~ -7.5 độ
        needleTurns = -0.028; // ~ -10 độ
        leftOffsetY = 24.0;
        rightOffsetY = -24.0;
      } else if (rightCount > leftCount) {
        // Bên phải nặng hơn -> rơi xuống, bên trái nhẹ hơn -> bay lên
        beamTurns = 0.021; // ~ +7.5 độ
        needleTurns = 0.028; // ~ +10 độ
        leftOffsetY = -24.0;
        rightOffsetY = 24.0;
      }
    }

    // Màu sắc phản hồi khi chọn đĩa cân (chỉ đổi màu khi người dùng đã chọn đáp án)
    Color getPanBgColor(bool isSelected, bool isCorrectChoice, Color defaultColor) {
      if (!_hasAnswered || !isSelected || _selectedChoiceIndex == null) return defaultColor;
      return isCorrectChoice ? const Color(0xFFECFDF5) : const Color(0xFFFFF1F2);
    }

    Color getPanBorderColor(bool isSelected, bool isCorrectChoice, Color defaultColor) {
      if (!_hasAnswered || !isSelected || _selectedChoiceIndex == null) return defaultColor;
      return isCorrectChoice ? const Color(0xFF10B981) : const Color(0xFFF43F5E);
    }

    // Thông điệp footer
    String footerText = 'Chạm vào đĩa cân bạn chọn';
    Color footerBg = Colors.white;
    Color footerBorder = const Color(0xFFBAE6FD);
    Color footerTextColor = const Color(0xFF0369A1);

    if (_hasAnswered && _selectedChoiceIndex != null) {
      final userWon = _questionResults[_currentQuestionIndex] == true;
      final bool isAskingSmaller = question.prompt.contains('bé') || question.prompt.contains('ít') || question.prompt.contains('nhỏ');

      String reasoning;
      if (leftCount == rightCount) {
        reasoning = 'bên trái có $leftCount, bên phải có $rightCount nên hai bên bằng nhau nhé';
      } else if (isAskingSmaller) {
        final smallerSide = leftCount < rightCount ? 'bên trái' : 'bên phải';
        reasoning = 'bên trái có $leftCount, bên phải có $rightCount nên $smallerSide bé hơn nhé';
      } else {
        final greaterSide = leftCount > rightCount ? 'bên trái' : 'bên phải';
        reasoning = 'bên trái có $leftCount, bên phải có $rightCount nên $greaterSide lớn hơn nhé';
      }

      final formattedReasoning = '${reasoning[0].toUpperCase()}${reasoning.substring(1)}';

      if (userWon) {
        footerText = 'Chính xác! $formattedReasoning 🎉';
        footerBg = const Color(0xFFECFDF5);
        footerBorder = const Color(0xFF6EE7B7);
        footerTextColor = const Color(0xFF065F46);
      } else {
        footerText = formattedReasoning;
        footerBg = const Color(0xFFFFF1F2);
        footerBorder = const Color(0xFFFECDD3);
        footerTextColor = const Color(0xFF9F1239);
      }
    }


    Widget metric(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFFE8F0FE), borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF002D77))),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF002D77))),
        ]),
      ),
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF0047AB), Color(0xFF1E60D0)]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(children: [
                Row(children: [
                  IconButton(
                    onPressed: _showQuitConfirmation,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.15)),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            widget.gameTitle,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.baloo2(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'TOÁN',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF002D77),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  metric('Câu', '${_currentQuestionIndex + 1} / ${widget.questions.length}'),
                  const SizedBox(width: 4),
                  metric('Thời gian', GameCountUpTimer.formatSeconds(_elapsedSeconds)),
                  const SizedBox(width: 4),
                  metric('Điểm', '${_correctAnswersCount * _scoringConfig.pointsPerCorrect}'),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Flexible(
              fit: FlexFit.loose,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: (MediaQuery.sizeOf(context).width * 1.43).clamp(500.0, 680.0),
                ),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFDDE2EB)),
                ),
                child: Column(children: [
                  SizedBox(
                    height: 80,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Transform.translate(
                            offset: const Offset(0, 14),
                            child: Center(child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 28),
                              child: Text(question.prompt, textAlign: TextAlign.center,
                                style: GoogleFonts.baloo2(fontSize: 20, fontWeight: FontWeight.w800, color: const Color(0xFF002D77))),
                            )),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: IconButton.filledTonal(
                            key: const Key('comparison-speaker-button'),
                            tooltip: _roundAudioEnabled
                                ? 'Tắt giọng đọc lượt này'
                                : 'Đang tắt giọng đọc (chạm để bật lại)',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 36,
                              height: 36,
                            ),
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              backgroundColor: _roundAudioEnabled
                                  ? AppColors.primaryLight
                                  : const Color(0xFFFEE2E2),
                              foregroundColor: _roundAudioEnabled
                                  ? AppColors.primary
                                  : const Color(0xFFDC2626),
                              side: _roundAudioEnabled
                                  ? BorderSide.none
                                  : const BorderSide(
                                      color: Color(0xFFFCA5A5),
                                      width: 1.2,
                                    ),
                            ),
                            onPressed: _togglePictureGuessAudio,
                            icon: Icon(
                              _roundAudioEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              // 4. KHU VỰC CÁN CÂN THĂNG BẰNG CƠ HỌC (Comparison Playground)
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: double.infinity,
                      height: 420,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // --- TRỤ ĐỠ TRUNG TÂM CỐ ĐỊNH & CHÂN ĐẾ KIM LOẠI ĐỒNG ---
                          Positioned.fill(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Spacer(flex: 3),
                                // Điểm khớp xoay kim loại
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [Color(0xFFFDE68A), Color(0xFFF59E0B), Color(0xFFB45309)],
                                    ),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF78350F),
                                    ),
                                  ),
                                ),
                                // Thân trụ đứng màu đồng
                                Container(
                                  width: 12,
                                  height: 220,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFB45309), Color(0xFFFBBF24), Color(0xFF92400E)],
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black12, blurRadius: 3),
                                    ],
                                  ),
                                ),
                                // Chóp vòm chân đế
                                Container(
                                  width: 88,
                                  height: 16,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [Color(0xFFF59E0B), Color(0xFFB45309), Color(0xFF78350F)],
                                    ),
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                                    ],
                                  ),
                                ),
                                // Đáy chân đế kim loại
                                Container(
                                  width: 116,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF92400E), Color(0xFF78350F)],
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                                    ],
                                  ),
                                ),
                                const Spacer(flex: 1),
                              ],
                            ),
                          ),

                          // --- CÁN CÂN NGANG KIM LOẠI XOAY THEO TRỌNG LƯỢNG ---
                          Positioned(
                            top: 48,
                            left: 12,
                            right: 12,
                            child: AnimatedRotation(
                              turns: beamTurns,
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutBack,
                              child: Container(
                                height: 12,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFB45309),
                                      Color(0xFFFDE68A),
                                      Color(0xFFF59E0B),
                                      Color(0xFF92400E),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black26,
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      margin: const EdgeInsets.only(left: 6),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [Color(0xFFFDE68A), Color(0xFFB45309)],
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 10,
                                      height: 10,
                                      margin: const EdgeInsets.only(right: 6),
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [Color(0xFFFDE68A), Color(0xFFB45309)],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // --- 2 ĐĨA CÂN VÀ NÚT BẰNG NHAU ---
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // --- ĐĨA CÂN BÊN TRÁI ---
                                  Expanded(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 650),
                                      curve: Curves.easeOutBack,
                                      transform: Matrix4.translationValues(0, leftOffsetY, 0),
                                      child: _buildScaleSideCard(
                                        index: 0,
                                        label: 'Bên trái',
                                        items: leftItems,
                                        isSelected: isSelectedLeft,
                                        isCorrectChoice: isCorrectLeft,
                                        chainColors: const [Color(0xFF38BDF8), Color(0xFF0284C7)],
                                        bgColor: getPanBgColor(isSelectedLeft, isCorrectLeft, const Color(0xFFF0F9FF)),
                                        borderColor: getPanBorderColor(isSelectedLeft, isCorrectLeft, const Color(0xFF38BDF8)),
                                        accentColor: const Color(0xFF0284C7),
                                        onTap: () => _handleAnswer(0, 'Bên trái'),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 6),

                                  // --- NÚT BẰNG NHAU Ở TRUNG TÂM ---
                                  _buildScaleEqualButton(
                                    isSelected: isSelectedEqual,
                                    isCorrectChoice: isCorrectEqual,
                                    bgColor: getPanBgColor(isSelectedEqual, isCorrectEqual, Colors.white),
                                    borderColor: getPanBorderColor(isSelectedEqual, isCorrectEqual, const Color(0xFFCBD5E1)),
                                    onTap: () => _handleAnswer(2, 'Bằng nhau'),
                                  ),

                                  const SizedBox(width: 6),

                                  // --- ĐĨA CÂN BÊN PHẢI ---
                                  Expanded(
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 650),
                                      curve: Curves.easeOutBack,
                                      transform: Matrix4.translationValues(0, rightOffsetY, 0),
                                      child: _buildScaleSideCard(
                                        index: 1,
                                        label: 'Bên phải',
                                        items: rightItems,
                                        isSelected: isSelectedRight,
                                        isCorrectChoice: isCorrectRight,
                                        chainColors: const [Color(0xFFFBBF24), Color(0xFFD97706)],
                                        bgColor: getPanBgColor(isSelectedRight, isCorrectRight, const Color(0xFFFFFBEB)),
                                        borderColor: getPanBorderColor(isSelectedRight, isCorrectRight, const Color(0xFFFBBF24)),
                                        accentColor: const Color(0xFFD97706),
                                        onTap: () => _handleAnswer(1, 'Bên phải'),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // --- KIM CHỈ BÁO TRUNG TÂM (Pointer Needle) ---
                          Positioned(
                            top: 48,
                            child: AnimatedRotation(
                              turns: needleTurns,
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutBack,
                              alignment: Alignment.topCenter,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Đầu kim đỏ nhọn
                                  Container(
                                    width: 4,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                                      ),
                                      borderRadius: BorderRadius.circular(2),
                                      boxShadow: const [
                                        BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(0, 1)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: footerBg,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: footerBorder),
                ),
                child: Text(
                  footerText,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: footerTextColor),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Đĩa cân cơ học treo trên cán cân kèm lưới ô item gọn gàng
  Widget _buildScaleSideCard({
    required int index,
    required String label,
    required List<String> items,
    required bool isSelected,
    required bool isCorrectChoice,
    required List<Color> chainColors,
    required Color bgColor,
    required Color borderColor,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Hai dây xích treo đĩa cân
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: chainColors,
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 2),
                  ],
                ),
              ),
              Container(
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: chainColors,
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 2),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Thân đĩa cân chính
        GestureDetector(
          onTap: (!_canAnswer || _hasAnswered || _isTransitioning) ? null : onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: borderColor,
                width: isSelected && _hasAnswered ? 3.0 : 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected && _hasAnswered
                      ? (isCorrectChoice
                          ? const Color(0xFF10B981).withValues(alpha: 0.35)
                          : const Color(0xFFF43F5E).withValues(alpha: 0.35))
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: isSelected && _hasAnswered ? 12 : 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Nhãn 'Bên trái' hoặc 'Bên phải'
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),


                SizedBox(
                  height: 220,
                  child: LayoutBuilder(builder: (context, constraints) {
                    const cardHeight = 34.0;
                    const step = cardHeight * 0.75;
                    final groupHeight = cardHeight + (items.length - 1) * step;
                    return Stack(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Positioned(
                            top: (220 - groupHeight) / 2 + i * step,
                            left: constraints.maxWidth * (items.length == 1 ? 0.09 : 0.03 + i * 0.04),
                            width: constraints.maxWidth * 0.82,
                            height: cardHeight,
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F0FE),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFF93B5E6), width: 2),
                              ),
                              child: Text(items[i], style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold,
                                color: Color(0xFF002D77),
                              )),
                            ),
                          ),
                      ],
                    );
                  }),
                ),

                const SizedBox(height: 8),

                // Đáy đĩa cân viền tròn & Pill số lượng khi đã trả lời
                if (_hasAnswered)
                  AnimatedOpacity(
                    opacity: 1.0,
                    duration: const Duration(milliseconds: 250),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        '${items.fold(0, (total, item) => total + int.parse(item.split(' ').last))}',
                        style: GoogleFonts.baloo2(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 5,
                    width: 48,
                    decoration: BoxDecoration(
                      color: borderColor.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Nút chọn 'Bằng nhau' ở trung tâm cân
  Widget _buildScaleEqualButton({
    required bool isSelected,
    required bool isCorrectChoice,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    Color textColor = const Color(0xFF475569);
    if (_hasAnswered && isSelected) {
      textColor = isCorrectChoice ? const Color(0xFF047857) : const Color(0xFFBE123C);
    }

    return GestureDetector(
      onTap: (!_canAnswer || _hasAnswered || _isTransitioning) ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isSelected && _hasAnswered ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected && _hasAnswered
                  ? (isCorrectChoice
                      ? const Color(0xFF10B981).withValues(alpha: 0.3)
                      : const Color(0xFFF43F5E).withValues(alpha: 0.3))
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '=',
              style: GoogleFonts.baloo2(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: textColor,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Bằng\nnhau',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: textColor,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget hộp tương tác có hiệu ứng viền sáng chạy quanh khung (Glow Sweep Border)
class _GlowingTouchBox extends StatefulWidget {
  final Widget child;
  final bool isSelected;
  final bool isCorrectChoice;
  final bool hasAnswered;
  final Color defaultBgColor;
  final Color defaultBorderColor;
  final Color themeColor;
  final BorderRadius borderRadius;

  const _GlowingTouchBox({
    required this.child,
    required this.isSelected,
    required this.isCorrectChoice,
    required this.hasAnswered,
    required this.defaultBgColor,
    required this.defaultBorderColor,
    required this.themeColor,
    required this.borderRadius,
  });

  @override
  State<_GlowingTouchBox> createState() => _GlowingTouchBoxState();
}

class _GlowingTouchBoxState extends State<_GlowingTouchBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (widget.isSelected) {
      _glowController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _GlowingTouchBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnimate = widget.isSelected || _isHovered;
    if (shouldAnimate && !_glowController.isAnimating) {
      _glowController.repeat();
    } else if (!shouldAnimate && _glowController.isAnimating) {
      _glowController.stop();
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color bgColor = widget.defaultBgColor;
    Color activeGlowColor = widget.themeColor;
    Color staticBorderColor = widget.defaultBorderColor;

    if (widget.hasAnswered && widget.isSelected) {
      activeGlowColor = widget.themeColor;
      staticBorderColor = widget.themeColor;
    }

    final isGlowActive = _isHovered || widget.isSelected;

    return MouseRegion(
      onEnter: (_) {
        setState(() => _isHovered = true);
        if (!_glowController.isAnimating) _glowController.repeat();
      },
      onExit: (_) {
        setState(() => _isHovered = false);
        if (!widget.isSelected && _glowController.isAnimating) {
          _glowController.stop();
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _glowController,
          builder: (context, _) {
            return CustomPaint(
              painter: isGlowActive
                  ? _GlowSweepBorderPainter(
                      progress: _glowController.value,
                      glowColor: activeGlowColor,
                      borderRadius: widget.borderRadius,
                      borderWidth: 3.5,
                    )
                  : null,
              child: Container(
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: widget.borderRadius,
                  border: isGlowActive
                      ? null // Vẽ bằng CustomPaint viền sáng chạy
                      : Border.all(
                          color: staticBorderColor,
                          width: widget.hasAnswered && widget.isSelected ? 2.5 : 2.0,
                        ),
                  boxShadow: [
                    BoxShadow(
                      color: isGlowActive
                          ? activeGlowColor.withValues(alpha: 0.25)
                          : Colors.black.withValues(alpha: 0.03),
                      blurRadius: isGlowActive ? 12 : 6,
                      spreadRadius: isGlowActive ? 2 : 0,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// CustomPainter vẽ viền ánh sáng quét xoay quanh khung chữ nhật
class _GlowSweepBorderPainter extends CustomPainter {
  final double progress;
  final Color glowColor;
  final BorderRadius borderRadius;
  final double borderWidth;

  _GlowSweepBorderPainter({
    required this.progress,
    required this.glowColor,
    required this.borderRadius,
    required this.borderWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    // 1. Viền mờ nền (Base border)
    final basePaint = Paint()
      ..color = glowColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;
    canvas.drawRRect(rrect, basePaint);

    // 2. Viền ánh sáng quét xoay quanh khung (Rotating Sweep Gradient)
    final sweepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth + 1.0
      ..shader = SweepGradient(
        center: Alignment.center,
        startAngle: 0.0,
        endAngle: 2 * pi,
        transform: GradientRotation(progress * 2 * pi),
        colors: [
          Colors.transparent,
          glowColor.withValues(alpha: 0.2),
          glowColor,
          Colors.white,
          glowColor,
          glowColor.withValues(alpha: 0.2),
          Colors.transparent,
        ],
        stops: const [0.0, 0.2, 0.45, 0.5, 0.55, 0.8, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _GlowSweepBorderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowColor != glowColor ||
        oldDelegate.borderRadius != borderRadius;
  }
}
