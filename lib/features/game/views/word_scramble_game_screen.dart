import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/game_score_sync_service.dart';
import '../../../core/widgets/mini_game_timer.dart';
import '../../../core/providers/game_interaction_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../constants/game_content.dart';
import '../utils/game_rating_logic.dart';
import '../utils/word_scramble_clues.dart';
import 'common/mini_game_rank_banner.dart';
import 'common/mini_game_image.dart';

class WordScrambleGameScreen extends ConsumerStatefulWidget {
  final List<VocabItem>? customWords;

  const WordScrambleGameScreen({super.key, this.customWords});

  @override
  ConsumerState<WordScrambleGameScreen> createState() =>
      _WordScrambleGameScreenState();
}

class _WordScrambleGameScreenState extends ConsumerState<WordScrambleGameScreen>
    with WidgetsBindingObserver {
  late Stopwatch _stopwatch;
  Timer? _elapsedTicker;
  int _elapsedSeconds = 0;
  int _finalDurationSeconds = 0;
  DateTime _lastInteractionAt = DateTime.now();
  String get _elapsedTimeString => GameCountUpTimer.formatSeconds(
    _isGameOver ? _finalDurationSeconds : _elapsedSeconds,
  );

  final List<bool> _questionResults = [];
  final List<String> _userFormedAnswers = [];
  WordScrambleClues? _clues;
  late final List<VocabItem> _allWords;
  VocabItem get _wordData => _allWords[_currentQuestionIndex];

  late String _currentWord;
  late List<String> _scrambledLetters;
  final List<int> _selectedTiles = [];
  Timer? _nextQuestionTimer;
  bool _showFirstLetter = false;
  bool get _isAdvancing => _nextQuestionTimer != null;
  bool get _canEdit => !_isGameOver && !_isAdvancing;

  int _score = 0;
  int _stars = 0;
  int _currentQuestionIndex = 0;
  bool _isGameOver = false;
  bool _isSavingScore = false;
  bool _autoEndedByIdle = false;
  bool _isQuitDialogOpen = false;
  dynamic _gameActiveNotifier;

  static final QuestionGameScoringConfig _scoringConfig =
      QuestionGameScoringConfig.forGame('word_scramble');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.customWords != null) {
      _allWords = List.of(widget.customWords!);
    } else {
      _allWords = GameContent.getWordScrambleWords();
    }
    _gameActiveNotifier = ref.read(isGameActiveProvider.notifier);
    _stopwatch = Stopwatch();
    _lastInteractionAt = DateTime.now();
    unawaited(_loadClues());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _gameActiveNotifier.state = true;
    });
  }

  void _startElapsedTicker() {
    _elapsedTicker?.cancel();
    _elapsedTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isGameOver || _isQuitDialogOpen) return;
      final idleSeconds = DateTime.now()
          .difference(_lastInteractionAt)
          .inSeconds;
      if (idleSeconds >= kMiniGameIdleTimeoutSeconds) {
        unawaited(_endGame(autoEndedByIdle: true));
        return;
      }
      final nextElapsed = _stopwatch.elapsed.inSeconds;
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
      _stopwatch.stop();
    } else if (state == AppLifecycleState.resumed) {
      final idleSeconds = DateTime.now()
          .difference(_lastInteractionAt)
          .inSeconds;
      if (idleSeconds >= kMiniGameIdleTimeoutSeconds) {
        unawaited(_endGame(autoEndedByIdle: true));
      } else if (_clues != null) {
        _stopwatch.start();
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
    _nextQuestionTimer?.cancel();
    _elapsedTicker?.cancel();
    _stopwatch.stop();
    TtsService.instance.stopAll();
    super.dispose();
  }

  Future<void> _loadClues() async {
    var clues = const WordScrambleClues();
    try {
      clues = await WordScrambleClues.load(rootBundle);
    } catch (error) {
      debugPrint('Could not load Word Scramble examples: $error');
    }
    if (!mounted) return;
    _clues = clues;
    _lastInteractionAt = DateTime.now();
    _stopwatch.start();
    _startElapsedTicker();
    _setupGame();
  }

  void _setupGame() {
    _currentWord = _wordData.en.trim().toUpperCase();
    final letters = scrambleLetters(_currentWord);
    setState(() {
      _scrambledLetters = letters;
      _selectedTiles.clear();
      _showFirstLetter = false;
      _isGameOver = false;
    });
    _speakHint();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isGameOver) return;
      unawaited(
        GameImageSource.prefetch(
          context,
          _allWords
              .skip(_currentQuestionIndex + 1)
              .take(2)
              .map(GameContent.getSupabaseImageUrl),
        ),
      );
    });
  }

  void _speakHint() {
    final example = _clues!.example(_currentWord).replaceAll('_____', 'blank');
    TtsService.instance.speakEnglish('${_clues!.hint(_currentWord)} $example');
  }

  void _completeQuestion() {
    if (!_canEdit) return;
    _recordInteraction();

    final userWord = _selectedTiles
        .map((index) => _scrambledLetters[index])
        .join();
    final isCorrect = userWord == _currentWord;
    setState(() {
      _questionResults.add(isCorrect);
      _userFormedAnswers.add(userWord);
      if (isCorrect) _score += _scoringConfig.pointsPerCorrect;
      _nextQuestionTimer = Timer(const Duration(milliseconds: 250), () {
        _nextQuestionTimer = null;
        if (mounted && !_isGameOver) _nextWord();
      });
    });
  }

  void _nextWord() {
    if (_currentQuestionIndex < _allWords.length - 1) {
      _currentQuestionIndex++;
      _setupGame();
    } else {
      _endGame();
    }
  }

  Future<void> _endGame({bool autoEndedByIdle = false}) async {
    if (_isGameOver) return;
    _nextQuestionTimer?.cancel();
    _nextQuestionTimer = null;
    _elapsedTicker?.cancel();
    _stopwatch.stop();

    if (autoEndedByIdle) {
      while (_questionResults.length < _allWords.length) {
        _questionResults.add(false);
        _userFormedAnswers.add('');
      }
    }

    final correctCount = _questionResults.where((correct) => correct).length;
    final result = calculateQuestionGameResult(
      config: _scoringConfig,
      correctCount: correctCount,
      elapsedSeconds: _stopwatch.elapsed.inSeconds,
      autoEndedByIdle: autoEndedByIdle,
    );

    setState(() {
      _autoEndedByIdle = autoEndedByIdle;
      _score = result.totalScore;
      _stars = result.stars;
      _finalDurationSeconds = result.clampedDurationSeconds;
      _isGameOver = true;
      _isSavingScore = true;
    });
    final memberName = ref.read(authProvider).username ?? 'Student';
    try {
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'E05',
        level: '1',
        score: _score,
        stars: _stars,
        durationSeconds: result.clampedDurationSeconds,
        memberName: memberName,
      );
    } catch (error) {
      debugPrint('Error saving score: $error');
    } finally {
      if (mounted) setState(() => _isSavingScore = false);
    }
  }

  Future<void> _showQuitConfirmation() async {
    _isQuitDialogOpen = true;
    _stopwatch.stop();
    final shouldQuit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thoát Trò Chơi?'),
        content: const Text('Tiến trình chơi hiện tại của bạn sẽ không được lưu lại.'),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Chơi tiếp'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    _isQuitDialogOpen = false;
    if (!mounted) return;
    if (shouldQuit == true) {
      Navigator.pop(context);
    } else if (_canEdit) {
      _recordInteraction();
      _stopwatch.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isGameOver) return _buildSummaryScreen();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (_clues == null) {
                    return const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading clues',
                      ),
                    );
                  }
                  final isCompactHeight = constraints.maxHeight < 720;
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: isCompactHeight ? 2 : 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildGameHeader(compact: isCompactHeight),
                        SizedBox(height: isCompactHeight ? 6 : 10),
                        Expanded(
                          child: _buildHintCard(
                            constraints.maxWidth - 16,
                            compact: isCompactHeight,
                          ),
                        ),
                        SizedBox(height: isCompactHeight ? 6 : 10),
                        _buildLetterBoard(compact: isCompactHeight),
                        SizedBox(height: isCompactHeight ? 6 : 10),
                        _buildActionButtons(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameHeader({bool compact = false}) {
    final tts = TtsService.instance;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 4 : 12),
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
                onPressed: _canEdit ? _showQuitConfirmation : null,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Word Scramble',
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
                      child: const Text(
                        'EN',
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
              ValueListenableBuilder<bool>(
                valueListenable: tts.isEnabledNotifier,
                builder: (context, enabled, _) {
                  return IconButton.filledTonal(
                    tooltip: enabled ? 'Mute narration' : 'Enable narration',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white24,
                      foregroundColor: Colors.white,
                    ),
                    icon: Icon(
                      enabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                    ),
                    onPressed: () async {
                      await tts.toggleEnabled();
                      if (mounted && tts.isEnabled) _speakHint();
                    },
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildMetric(
                'Question',
                '${_currentQuestionIndex + 1} / ${_allWords.length}',
              ),
              const SizedBox(width: 4),
              _buildMetric(
                'Time',
                GameCountUpTimer.formatSeconds(_elapsedSeconds),
              ),
              const SizedBox(width: 4),
              _buildMetric('Score', '$_score'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value, {bool warning = false}) {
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
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: warning
                    ? Theme.of(context).colorScheme.onErrorContainer
                    : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHintCard(double imageWidth, {bool compact = false}) {
    final clues = _clues!;
    return Container(
      key: const Key('word-scramble-clue'),
      padding: EdgeInsets.symmetric(vertical: compact ? 6 : 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _buildClueLabel(
                        'CLUE / HINT',
                        AppColors.primaryLight,
                        compact: compact,
                      ),
                      _buildClueLabel(
                        '${_currentWord.length} letters',
                        AppColors.background,
                        compact: compact,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Listen to the clue',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: _speakHint,
                  icon: const Icon(Icons.volume_up_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  clues.hint(_currentWord),
                  key: const Key('word-scramble-clue-text'),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 17 : 19,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  compact && _showFirstLetter
                      ? 'Starts with ${_currentWord[0]} · ${clues.category(_wordData)}'
                      : clues.category(_wordData),
                  textAlign: TextAlign.center,
                  maxLines: compact ? 1 : null,
                  overflow: compact ? TextOverflow.ellipsis : null,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_showFirstLetter && !compact)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Starts with ${_currentWord[0]}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 8),
          Expanded(child: Center(child: _buildClueImage(imageWidth))),
          SizedBox(height: compact ? 4 : 8),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: compact ? 4 : 9,
            ),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('EXAMPLE SENTENCE', style: _sectionLabel),
                const SizedBox(height: 3),
                Text(
                  clues.example(_currentWord),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClueLabel(
    String label,
    Color background, {
    bool compact = false,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 8, vertical: 4),
        child: Text(label, style: _sectionLabel),
      ),
    );
  }

  Widget _buildClueImage(double width) {
    return LayoutBuilder(
      builder: (context, imgConstraints) {
        final maxH = imgConstraints.maxHeight.isFinite
            ? imgConstraints.maxHeight
            : width * 2 / 3;
        final boxWidth = width.clamp(120.0, 360.0);
        return SizedBox(
          key: const Key('word-scramble-image'),
          width: boxWidth,
          height: maxH,
          child: Semantics(
            label: 'Picture clue',
            image: true,
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: MiniGameImage(
                  key: ValueKey(_currentWord),
                  source: _currentWord == 'RAINBOW'
                      ? 'ImageFolder/word_scramble_rainbow.jpg'
                      : GameContent.getSupabaseImageUrl(_wordData),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static const _sectionLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  Widget _buildLetterBoard({bool compact = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: _currentWord.length >= 9 ? 10 : 16,
        vertical: compact ? 8 : 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('YOUR ANSWER', style: _sectionLabel),
          const SizedBox(height: 4),
          _buildTiles(answer: true),
          const Divider(height: 18, color: AppColors.border),
          const Text('AVAILABLE LETTERS', style: _sectionLabel),
          const SizedBox(height: 4),
          _buildTiles(answer: false),
        ],
      ),
    );
  }

  Widget _buildTiles({required bool answer}) {
    return LayoutBuilder(
      key: answer ? null : const Key('word-scramble-letters'),
      builder: (context, constraints) {
        final compact = _currentWord.length >= 9;
        final spacing = compact ? 3.0 : 4.0;
        final width =
            ((constraints.maxWidth - spacing * (_scrambledLetters.length - 1)) /
                    _scrambledLetters.length)
                .clamp(compact ? 27.5 : 32.0, 48.0);
        return SizedBox(
          width: double.infinity,
          child: Wrap(
            spacing: spacing,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            children: [
              for (var index = 0; index < _scrambledLetters.length; index++)
                SizedBox(
                  width: width,
                  child: _buildTile(index, answer: answer),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTile(int index, {required bool answer}) {
    final filled = answer && index < _selectedTiles.length;
    final taken = !answer && _selectedTiles.contains(index);
    final letter = answer
        ? (filled ? _scrambledLetters[_selectedTiles[index]] : '')
        : _scrambledLetters[index];
    final enabled = _canEdit && (answer ? filled : !taken);
    return SizedBox(
      height: _currentWord.length >= 9 ? 42 : 48,
      child: OutlinedButton(
        onPressed: enabled
            ? () {
                _recordInteraction();
                setState(() {
                  if (answer) {
                    _selectedTiles.removeAt(index);
                  } else {
                    _selectedTiles.add(index);
                  }
                });
              }
            : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          disabledForegroundColor: taken
              ? AppColors.primary.withValues(alpha: 0.32)
              : AppColors.primary,
          backgroundColor: filled ? AppColors.primaryLight : AppColors.surface,
          disabledBackgroundColor: taken
              ? AppColors.primaryLight
              : AppColors.surface,
          padding: EdgeInsets.zero,
          side: BorderSide(
            color: filled ? AppColors.primary : AppColors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: _currentWord.length >= 9 ? 15 : 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final canSubmit =
        _canEdit && _selectedTiles.length == _scrambledLetters.length;
    final actionPadding = const EdgeInsets.symmetric(
      horizontal: 6,
      vertical: 12,
    );
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: _canEdit && !_showFirstLetter
                ? () {
                    _recordInteraction();
                    setState(() => _showFirstLetter = true);
                  }
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: AppColors.primary,
              padding: actionPadding,
            ),
            icon: const Icon(Icons.lightbulb_outline_rounded, size: 16),
            label: const Text('Hint'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _canEdit && _selectedTiles.isNotEmpty
                ? () {
                    _recordInteraction();
                    setState(_selectedTiles.clear);
                  }
                : null,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              padding: actionPadding,
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Reset'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            onPressed: canSubmit ? _completeQuestion : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: actionPadding,
            ),
            icon: const Icon(Icons.check_rounded, size: 16),
            label: const Text('Submit'),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryScreen() {
    final correctCount = _questionResults.where((r) => r).length;
    final totalQuestions = _allWords.length;
    final stars = _stars;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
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
                        const SizedBox(height: 12),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: stars > 0
                                  ? const Color(0xFFFFF9E6)
                                  : AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              stars > 0
                                  ? Icons.emoji_events_rounded
                                  : Icons.sentiment_dissatisfied_rounded,
                              color: stars > 0
                                  ? Colors.amber
                                  : AppColors.primary,
                              size: 64,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          stars > 0 ? 'Awesome! 🎉' : 'Keep Trying! 💪',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.baloo2(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Color.lerp(
                              AppColors.textPrimary,
                              Colors.black,
                              0.3,
                            )!,
                          ),
                        ),
                        const SizedBox(height: 6),

                        Text(
                          'You solved $correctCount/$totalQuestions words correctly in $_elapsedTimeString!',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.baloo2(
                            fontSize: 16,
                            color: Color.lerp(
                              AppColors.textSecondary,
                              Colors.black,
                              0.3,
                            )!,
                          ),
                        ),
                        if (_autoEndedByIdle) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: const Text(
                              'Round ended automatically after 10 minutes of inactivity.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),

                        // Animated Star Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (index) {
                            final filled = index < stars;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Icon(
                                filled
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 38,
                                color: filled
                                    ? Colors.amber
                                    : Colors.grey.shade300,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 20),

                        // Time & Score Cards
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    AppColors.primaryLight,
                                    AppColors.primary,
                                    0.3,
                                  )!,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Time',
                                      style: GoogleFonts.baloo2(
                                        fontSize: 13,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _elapsedTimeString,
                                      style: GoogleFonts.baloo2(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    const Color(0xFFE8F8F5),
                                    AppColors.success,
                                    0.3,
                                  )!,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Score Earned',
                                      style: GoogleFonts.baloo2(
                                        fontSize: 13,
                                        color: AppColors.success,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '+$_score',
                                      style: GoogleFonts.baloo2(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.success,
                                      ),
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
                          gameName: 'word_scramble',
                          gameTitle: 'Word Scramble',
                          currentScore: _score,
                          isEnglish: true,
                        ),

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
                                'Result Details 📊',
                                style: GoogleFonts.baloo2(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color.lerp(
                                    AppColors.textPrimary,
                                    Colors.black,
                                    0.3,
                                  )!,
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
                      : () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: _isSavingScore
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Back to Menu',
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
          itemCount: _allWords.length,
          itemBuilder: (context, index) {
            final isAnswered = index < _questionResults.length;
            final isCorrect = isAnswered && _questionResults[index];
            final Color color = isAnswered
                ? (isCorrect ? AppColors.success : AppColors.error)
                : Colors.grey.shade400;

            return InkWell(
              onTap: () => _showQuestionDetailDialog(index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color, width: 2.0),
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
    if (index >= _allWords.length) return;
    final item = _allWords[index];
    final word = item.en.trim().toUpperCase();
    final isAnswered = index < _questionResults.length;
    final isCorrect = isAnswered && _questionResults[index];
    final userAnswer = index < _userFormedAnswers.length
        ? _userFormedAnswers[index]
        : null;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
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
                      'Word ${index + 1}',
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
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            word,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.baloo2(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              letterSpacing: 2.0,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.primary,
                              size: 22,
                            ),
                            onPressed: () =>
                                TtsService.instance.speakEnglish(word),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _clues!.hint(word),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.baloo2(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (isCorrect)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Correct! 🎉',
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                        )
                      else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            (userAnswer != null && userAnswer.isNotEmpty)
                                ? 'Your answer: $userAnswer'
                                : 'Time ran out! ⏳',
                            style: GoogleFonts.baloo2(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    width: 140,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 0,
                      ),
                      child: Center(
                        child: Text(
                          'Close',
                          style: GoogleFonts.baloo2(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
