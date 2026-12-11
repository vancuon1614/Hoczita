import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/services/xp_service.dart';
import '../services/learning_progress_service.dart';

class MathOpQuestion {
  final int num1;
  final int num2;
  final String operator;
  final int correctResult;
  final List<int> choices;
  final String ttsPrompt;

  MathOpQuestion({
    required this.num1,
    required this.num2,
    required this.operator,
    required this.correctResult,
    required this.choices,
    required this.ttsPrompt,
  });
}

class MathOpsLessonScreen extends StatefulWidget {
  const MathOpsLessonScreen({super.key});

  @override
  State<MathOpsLessonScreen> createState() => _MathOpsLessonScreenState();
}

class _MathOpsLessonScreenState extends State<MathOpsLessonScreen>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();

  static const int _totalQuestions = 30;
  late MathOpQuestion _currentQuestionData;
  int _currentQuestion = 1;
  int _correctAnswers = 0;

  int? _pendingChoiceIndex;
  bool _showHint = false;
  bool _roundAudioEnabled = true;
  bool _isAnswering = false;
  bool _canAnswer = false; // Khóa chặn spam đáp án
  bool _isGameOver = false;

  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _generateNewQuestion();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakCurrentQuestion();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    TtsService.instance.stopAll();
    super.dispose();
  }

  void _generateNewQuestion() {
    final bool isAddition = _random.nextBool();
    int num1, num2, correctResult;
    String op;

    if (isAddition) {
      op = '+';
      num1 = _random.nextInt(71) + 10; // 10 to 80
      num2 = _random.nextInt(100 - num1) + 1; // 1 to 100-num1
      correctResult = num1 + num2;
    } else {
      op = '-';
      num1 = _random.nextInt(81) + 20; // 20 to 100
      num2 = _random.nextInt(num1 - 1) + 1; // 1 to num1-1
      correctResult = num1 - num2;
    }

    final Set<int> uniqueChoices = {correctResult};
    while (uniqueChoices.length < 4) {
      int wrong = correctResult + _random.nextInt(9) - 4; // -4 to +4
      if (wrong >= 1 && wrong <= 100 && wrong != correctResult) {
        uniqueChoices.add(wrong);
      } else {
        uniqueChoices.add(_random.nextInt(100) + 1);
      }
    }

    final choices = uniqueChoices.toList()..shuffle();
    final prompt = isAddition
        ? '$num1 cộng $num2 bằng bao nhiêu?'
        : '$num1 trừ $num2 bằng bao nhiêu?';

    setState(() {
      _currentQuestionData = MathOpQuestion(
        num1: num1,
        num2: num2,
        operator: op,
        correctResult: correctResult,
        choices: choices,
        ttsPrompt: prompt,
      );
      _pendingChoiceIndex = null;
      _showHint = false;
      _isAnswering = false;
      _canAnswer = false; // Tạm khóa để tránh spam tap từ câu trước
    });

    // Buffer 300ms chống spam tap
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && !_isAnswering && !_isGameOver) {
        setState(() {
          _canAnswer = true;
        });
      }
    });
  }

  void _speakCurrentQuestion({bool forced = false}) {
    if (!_roundAudioEnabled && !forced) return;
    TtsService.instance.stopAll(); // Dọn dẹp hàng đợi trước khi đọc câu mới
    TtsService.instance.speakVietnamese(_currentQuestionData.ttsPrompt, forced: forced);
  }

  void _handleChoiceTap(int index) {
    // Chặn triệt để spam tap, multi-touch khi đang chuyển câu hoặc chưa mở khóa
    if (!_canAnswer || _isAnswering || _isGameOver) return;

    final chosenValue = _currentQuestionData.choices[index];
    final isCorrect = (chosenValue == _currentQuestionData.correctResult);

    setState(() {
      _canAnswer = false;
      _isAnswering = true;
    });

    _animController.forward(from: 0.0);

    if (isCorrect) {
      _correctAnswers++;
      LearningProgressService.instance.recordMathCorrect(subject: 'math_ops');
    }

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      _animController.reset();
      if (_currentQuestion < _totalQuestions) {
        setState(() {
          _currentQuestion++;
          _pendingChoiceIndex = null;
      _showHint = false;
          _isAnswering = false;
          _generateNewQuestion();
        });
        _speakCurrentQuestion();
      } else {
        XpService.instance.addXp(10, reason: 'lesson_math_ops');
        setState(() {
          _isGameOver = true;
        });
      }
    });
  }

  void _restartRound() {
    setState(() {
      _currentQuestion = 1;
      _correctAnswers = 0;
      _pendingChoiceIndex = null;
      _showHint = false;
      _isAnswering = false;
      _canAnswer = false;
      _isGameOver = false;
      _generateNewQuestion();
    });
    _speakCurrentQuestion();
  }

  void _showQuitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Kết thúc luyện tập?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
        ),
        content: Text(
          _currentQuestion > 1
              ? 'Bạn đã trả lời đúng $_correctAnswers trên ${_currentQuestion - 1} câu hỏi. Bạn có muốn kết thúc bài học không?'
              : 'Bạn có chắc muốn thoát bài học này không?',
          style: GoogleFonts.baloo2(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Luyện tiếp', style: GoogleFonts.baloo2(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(context); // exit screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00629D),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Thoát ra', style: GoogleFonts.baloo2(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isGameOver) {
      return _buildSummaryScreen();
    }

    final q = _currentQuestionData;
    const optionLetters = ['A', 'B', 'C', 'D'];
    final canSubmit = _canAnswer && !_isAnswering && _pendingChoiceIndex != null;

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
            // 1. Unified Cobalt Header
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
                        tooltip: 'Quay lại',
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
                                'Thêm Bớt Vui Nhộn',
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
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildHeaderMetric('Câu', '$_currentQuestion / $_totalQuestions'),
                      const SizedBox(width: 8),
                      _buildHeaderMetric('Đúng', '$_correctAnswers'),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: isCompactHeight ? 8 : 12),

            // 2. Main White Question Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                _showHint ? 'GỢI Ý: Tính hàng đơn vị trước, hàng chục sau' : 'THÊM BỚT',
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
                          tooltip: _roundAudioEnabled ? 'Tắt giọng đọc' : 'Bật giọng đọc',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: _roundAudioEnabled
                                ? AppColors.primaryLight
                                : const Color(0xFFFEE2E2),
                            foregroundColor: _roundAudioEnabled
                                ? AppColors.primary
                                : const Color(0xFFDC2626),
                          ),
                          onPressed: () {
                            setState(() => _roundAudioEnabled = !_roundAudioEnabled);
                            if (_roundAudioEnabled) {
                              _speakCurrentQuestion(forced: true);
                            } else {
                              TtsService.instance.stopAll();
                            }
                          },
                          icon: Icon(
                            _roundAudioEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 10, 10, 10),
                      child: Text(
                        'Hãy tính nhanh kết quả của phép tính:',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Container(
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
                            child: Text(
                              '${q.num1} ${q.operator} ${q.num2} = ?',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.baloo2(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                letterSpacing: 1.2,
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
            SizedBox(height: isCompactHeight ? 8 : 12),

            // 3. Soft Blue 2x2 Answer Grid
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'CHỌN ĐÁP ÁN ĐÚNG',
                    textAlign: TextAlign.center,
                    style: TextStyle(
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
                                if (idx >= q.choices.length) return const SizedBox.shrink();
                                final label = '${q.choices[idx]}';
                                final isSelected = _pendingChoiceIndex == idx;
                                return InkWell(
                                  onTap: (!_canAnswer || _isAnswering)
                                      ? null
                                      : () => setState(() => _pendingChoiceIndex = idx),
                                  borderRadius: BorderRadius.circular(16),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isSelected ? AppColors.background : AppColors.surface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isSelected ? AppColors.primary : AppColors.border,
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
                                            color: isSelected ? AppColors.primary : AppColors.primaryLight,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            optionLetters[idx % optionLetters.length],
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: isSelected ? Colors.white : AppColors.primary,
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
                                              fontSize: 16,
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

            // 4. Bottom Dock: Gợi ý + Trả lời
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _showHint = !_showHint),
                    icon: const Icon(Icons.lightbulb_rounded, size: 18),
                    label: const Text('Gợi ý', style: TextStyle(fontWeight: FontWeight.w800)),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _showHint ? AppColors.primaryLight : AppColors.surface,
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: canSubmit ? () => _handleChoiceTap(_pendingChoiceIndex!) : null,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Trả lời', style: TextStyle(fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.textSecondary.withValues(alpha: 0.45),
                      disabledForegroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
                final isCompactHeight = constraints.maxHeight < 600;
                if (isCompactHeight) {
                  return SingleChildScrollView(
                    child: SizedBox(height: 600, child: buildContent(true)),
                  );
                }
                return SizedBox(height: constraints.maxHeight, child: buildContent(false));
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderMetric(String label, String value) {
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

  Widget _buildSummaryScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Kết Quả Luyện Tập',
          style: GoogleFonts.baloo2(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: const Color(0xFF00375A),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 54)),
                    const SizedBox(height: 12),
                    Text(
                      'Hoàn Thành Bài Học!',
                      style: GoogleFonts.baloo2(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00375A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bạn đã hoàn thành xuất sắc vòng luyện thêm bớt vui nhộn.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.baloo2(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatBox(
                          title: 'Đúng',
                          value: '$_correctAnswers/$_totalQuestions',
                          color: const Color(0xFF16A34A),
                          icon: Icons.check_circle_rounded,
                        ),
                        _buildStatBox(
                          title: 'Tỉ lệ đúng',
                          value: '${((_correctAnswers / _totalQuestions) * 100).round()}%',
                          color: AppColors.primary,
                          icon: Icons.percent_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _restartRound,
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  'Luyện tập lại vòng này',
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.grid_view_rounded),
                label: Text(
                  'Quay về danh sách học',
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 120,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            title,
            style: GoogleFonts.baloo2(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.baloo2(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
