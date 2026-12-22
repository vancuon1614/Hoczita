import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:math';

import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/widgets/mini_game_timer.dart';
import '../../../core/providers/game_interaction_provider.dart';
import '../../learn/providers/checkin_provider.dart';
import '../../learn/views/widgets/checkin_logic.dart';
import '../models/queens_puzzle.dart';
import '../utils/queens_generator.dart';
import 'daily_checkin_report_dialog.dart';

class _QueensMove {
  final int row;
  final int col;
  final QueensCellMark previousMark;
  final QueensCellMark newMark;

  _QueensMove({
    required this.row,
    required this.col,
    required this.previousMark,
    required this.newMark,
  });
}

class DailyCheckinGameScreen extends ConsumerStatefulWidget {
  const DailyCheckinGameScreen({super.key});

  @override
  ConsumerState<DailyCheckinGameScreen> createState() =>
      _DailyCheckinGameScreenState();
}

class _DailyCheckinGameScreenState
    extends ConsumerState<DailyCheckinGameScreen> {
  late DateTime _today;
  late int _gridSize;
  late QueensPuzzle _puzzle;
  late List<List<QueensCell>> _board;

  final List<_QueensMove> _history = [];
  Timer? _timer;
  int _secondsElapsed = 0;
  bool _isGameOver = false;
  bool _isRulesExpanded = true;
  late final VoidCallback _clearGameActive;

  @override
  void initState() {
    super.initState();
    final gameActive = ref.read(isGameActiveProvider.notifier);
    _clearGameActive = () => scheduleMicrotask(() {
      if (gameActive.mounted) gameActive.state = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(isGameActiveProvider.notifier).state = true;
      }
    });
    _today = DateTime.now();
    final isWeekend =
        _today.weekday == DateTime.saturday ||
        _today.weekday == DateTime.sunday;
    // Thứ 2 -> Thứ 6: 7x7; Thứ 7 & CN: 9x9 (chuẩn mobile)
    _gridSize = isWeekend ? 9 : 7;
    _initPuzzle();
    _startTimer();
  }

  @override
  void dispose() {
    _clearGameActive();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isGameOver) return;
      setState(() => _secondsElapsed++);
    });
  }

  void _initPuzzle({int? customSize}) {
    if (customSize != null) {
      _gridSize = customSize;
    }
    _puzzle = QueensGenerator.generateDailyPuzzle(
      _today,
      customSize: _gridSize,
    );

    _board = List.generate(_gridSize, (r) {
      return List.generate(_gridSize, (c) {
        return QueensCell(
          row: r,
          col: c,
          region: _puzzle.regionMap[r][c],
          mark: QueensCellMark.empty,
        );
      });
    });

    _history.clear();
    _isGameOver = false;
    _validateBoard();
  }

  void _onCellTap(int r, int c) {
    if (_isGameOver) return;

    final cell = _board[r][c];
    final oldMark = cell.mark;
    QueensCellMark nextMark;

    // Cycle: Trống -> X -> Queen -> Trống
    switch (oldMark) {
      case QueensCellMark.empty:
        nextMark = QueensCellMark.cross;
        break;
      case QueensCellMark.cross:
        nextMark = QueensCellMark.queen;
        break;
      case QueensCellMark.queen:
        nextMark = QueensCellMark.empty;
        break;
    }

    _applyMove(r, c, nextMark);
  }

  void _onCellDoubleTap(int r, int c) {
    if (_isGameOver) return;

    final cell = _board[r][c];
    // Chạm hai lần: Trực tiếp đặt Queen (hoặc xoá nếu đã là Queen)
    final nextMark = cell.isQueen ? QueensCellMark.empty : QueensCellMark.queen;
    _applyMove(r, c, nextMark);
  }

  void _applyMove(int r, int c, QueensCellMark nextMark) {
    final cell = _board[r][c];
    if (cell.mark == nextMark) return;

    setState(() {
      _history.add(
        _QueensMove(row: r, col: c, previousMark: cell.mark, newMark: nextMark),
      );
      cell.mark = nextMark;
      _validateBoard();
    });

    _checkWinCondition();
  }

  void _undo() {
    if (_history.isEmpty || _isGameOver) return;

    final lastMove = _history.removeLast();
    setState(() {
      _board[lastMove.row][lastMove.col].mark = lastMove.previousMark;
      _validateBoard();
    });
  }

  void _validateBoard() {
    // Reset toàn bộ cờ conflict
    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        _board[r][c].isConflict = false;
      }
    }

    final queenCells = <QueensCell>[];
    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        if (_board[r][c].isQueen) {
          queenCells.add(_board[r][c]);
        }
      }
    }

    // 1. Kiểm tra trùng hàng, cột, vùng màu và vị trí kề nhau
    for (int i = 0; i < queenCells.length; i++) {
      final q1 = queenCells[i];
      for (int j = i + 1; j < queenCells.length; j++) {
        final q2 = queenCells[j];

        bool hasConflict = false;

        // Cùng hàng
        if (q1.row == q2.row) hasConflict = true;

        // Cùng cột
        if (q1.col == q2.col) hasConflict = true;

        // Cùng vùng màu
        if (q1.region == q2.region) hasConflict = true;

        // Chạm nhau (kể cả đường chéo: Chebyshev distance <= 1)
        if ((q1.row - q2.row).abs() <= 1 && (q1.col - q2.col).abs() <= 1) {
          hasConflict = true;
        }

        if (hasConflict) {
          q1.isConflict = true;
          q2.isConflict = true;
        }
      }
    }
  }

  void _checkWinCondition() async {
    int queenCount = 0;
    bool hasAnyConflict = false;

    final rowCounts = List<int>.filled(_gridSize, 0);
    final colCounts = List<int>.filled(_gridSize, 0);
    final regionCounts = List<int>.filled(_gridSize, 0);

    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        final cell = _board[r][c];
        if (cell.isConflict) hasAnyConflict = true;
        if (cell.isQueen) {
          queenCount++;
          rowCounts[r]++;
          colCounts[c]++;
          regionCounts[cell.region]++;
        }
      }
    }

    if (queenCount == _gridSize && !hasAnyConflict) {
      final allRowsValid = rowCounts.every((cnt) => cnt == 1);
      final allColsValid = colCounts.every((cnt) => cnt == 1);
      final allRegionsValid = regionCounts.every((cnt) => cnt == 1);

      if (allRowsValid && allColsValid && allRegionsValid) {
        _isGameOver = true;
        _timer?.cancel();
        _onVictory();
      }
    }
  }

  void _onVictory() async {
    // 1. Cập nhật local provider ngay lập tức để chuyển màu xanh thành công
    if (mounted) {
      ref.read(checkinProvider.notifier).markTodayAsCompletedLocal();
    }

    // 2. Tính điểm dựa theo thời gian
    final baseScore = 100;
    final timePenalty = (_secondsElapsed ~/ 15).clamp(0, 50);
    final finalScore = max(50, baseScore - timePenalty);

    int? userRank;
    try {
      final rankData = await SupabaseService.instance.saveAndGetTodayRank(
        finalScore,
      );
      userRank = rankData['rank'] as int?;
      if (mounted) {
        ref
            .read(checkinProvider.notifier)
            .markTodayAsCompletedLocal(
              rank: userRank,
              totalPlayers: rankData['totalPlayersToday'] as int?,
            );
        ref.read(checkinProvider.notifier).refreshStatus();
      }
    } catch (e) {
      debugPrint('Lỗi lưu điểm danh Supabase: $e');
    }

    if (!mounted) return;

    final streak = CheckinLogic.calculateStreak(
      ref.read(checkinProvider).checkedDates,
      _today,
    );

    final result = await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => DailyCheckinReportDialog(
        foundPaths: finalScore,
        pointsEarned: 20,
        currentStreak: streak > 0 ? streak : 1,
        initialRank: userRank,
        onPlayAgain: () {
          Navigator.pop(context, 'play_again');
          setState(() {
            _initPuzzle();
            _secondsElapsed = 0;
          });
          _startTimer();
        },
        onGoHome: () {
          Navigator.pop(context, 'go_home');
        },
      ),
    );

    // Khi hoàn thành điểm danh và đóng popup (hết 5s, bấm X, hoặc bấm Về trang chủ):
    // Tự động out khỏi màn hình điểm danh quay về màn hình trước đó
    if (result != 'play_again' && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showQuitConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Tạm dừng điểm danh?',
          style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Tiến trình giải câu đố hôm nay sẽ chưa được ghi nhận hoàn thành.',
          style: GoogleFonts.baloo2(),
        ),
        actions: [
          TextButton(
            style: AppTheme.dialogCancelStyle,
            onPressed: () => Navigator.pop(context),
            child: const Text('Giải tiếp'),
          ),
          ElevatedButton(
            style: AppTheme.dialogConfirmStyle,
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
  }

  void _resetBoard() {
    if (_isGameOver || _history.isEmpty) return;
    setState(() {
      for (final row in _board) {
        for (final cell in row) {
          cell.mark = QueensCellMark.empty;
        }
      }
      _history.clear();
      _validateBoard();
    });
  }

  // Presentation palette only; region identities and daily puzzles are unchanged.
  static const _regionPalette = [
    Color(0xFFE7D1FA),
    Color(0xFFAFE1F8),
    Color(0xFF9CEECF),
    Color(0xFFF9D3A2),
    Color(0xFFFAE681),
    Color(0xFFDDE5F0),
    Color(0xFFF8C9D0),
    Color(0xFFD7D1F8),
    Color(0xFFBDEDEB),
  ];
  static const _streakRed = Color(0xFFB91C1C);
  static const _lineColor = Color(0xFFD7E2F2);

  @override
  Widget build(BuildContext context) {
    final checkin = ref.watch(checkinProvider);
    final streak = CheckinLogic.calculateStreak(checkin.checkedDates, _today);
    final queenCount = _board
        .expand((row) => row)
        .where((cell) => cell.isQueen)
        .length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showQuitConfirmation();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F9FC),
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    children: [
                      LayoutBuilder(
                        builder: (_, constraints) => Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statusChip(
                              label: 'Vương miện: $queenCount/$_gridSize',
                              textKey: 'daily-queen-count',
                              icon: Icons.workspace_premium_outlined,
                              color: const Color(0xFF9A4D00),
                              background: const Color(0xFFFFF7DF),
                              border: const Color(0xFFF4D487),
                              maxWidth: constraints.maxWidth,
                            ),
                            Semantics(
                              label: 'Chuỗi điểm danh hiện tại: $streak ngày',
                              child: _statusChip(
                                label: 'Điểm danh: $streak',
                                textKey: 'daily-current-streak',
                                icon: Icons.local_fire_department_rounded,
                                iconKey: 'daily-streak-flame',
                                color: _streakRed,
                                background: const Color(0xFFFFF1F2),
                                border: const Color(0xFFFECACA),
                                maxWidth: constraints.maxWidth,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('daily-board-card'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: _lineColor),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x080047AB),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _buildQueensBoard(),
                            const SizedBox(height: 12),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _action(
                                      label: 'Hoàn tác',
                                      icon: Icons.undo_rounded,
                                      keyName: 'daily-undo',
                                      onPressed:
                                          _history.isNotEmpty && !_isGameOver
                                          ? _undo
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _action(
                                      label: 'Làm lại',
                                      icon: Icons.refresh_rounded,
                                      keyName: 'daily-reset',
                                      onPressed:
                                          _history.isNotEmpty && !_isGameOver
                                          ? _resetBoard
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildRulesCard(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip({
    required String label,
    required String textKey,
    required IconData icon,
    String? iconKey,
    required Color color,
    required Color background,
    required Color border,
    required double maxWidth,
  }) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            key: iconKey == null ? null : Key(iconKey),
            color: color,
            size: 16,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              key: Key(textKey),
              style: GoogleFonts.baloo2(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildTopBar() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: _lineColor)),
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Quay lại',
          onPressed: _showQuitConfirmation,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xFFF4F9FC),
            side: const BorderSide(color: _lineColor),
          ),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        Expanded(
          child: Text(
            'Daily Checkin',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.baloo2(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF002D77),
            ),
          ),
        ),
        GameCountUpTimer(elapsedSeconds: _secondsElapsed),
      ],
    ),
  );

  Widget _action({
    required String label,
    required IconData icon,
    required String keyName,
    required VoidCallback? onPressed,
  }) => OutlinedButton(
    key: Key(keyName),
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      foregroundColor: AppColors.primary,
      backgroundColor: const Color(0xFFF4F9FC),
      side: const BorderSide(color: _lineColor),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.baloo2(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildQueensBoard() => LayoutBuilder(
    builder: (_, constraints) {
      final width = min(constraints.maxWidth, 480.0);
      return Center(
        child: Container(
          key: const Key('daily-queens-board'),
          width: width,
          height: width,
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.all(1.2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary, width: 1.2),
          ),
          child: Column(
            children: List.generate(
              _gridSize,
              (r) => Expanded(
                child: Row(
                  children: List.generate(
                    _gridSize,
                    (c) => Expanded(child: _buildCellWidget(r, c)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _buildCellWidget(int r, int c) {
    final cell = _board[r][c];
    final color = _regionPalette[cell.region % _regionPalette.length];
    const thick = BorderSide(color: AppColors.primary, width: 1.4);
    const thin = BorderSide(color: Color(0xFFADC3E0), width: 0.65);
    final value = cell.isQueen
        ? 'Vương miện'
        : cell.isCross
        ? 'Đánh dấu X'
        : 'Trống';
    return Semantics(
      key: Key('daily-cell-$r-$c'),
      label: 'Hàng ${r + 1}, cột ${c + 1}, vùng ${cell.region + 1}',
      value: cell.isConflict ? '$value, có xung đột' : value,
      button: true,
      onTap: _isGameOver ? null : () => _onCellTap(r, c),
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'Đặt hoặc bỏ vương miện'): () =>
            _onCellDoubleTap(r, c),
      },
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: () => _onCellTap(r, c),
        onDoubleTap: () => _onCellDoubleTap(r, c),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: cell.isConflict
                ? Color.alphaBlend(Colors.red.withValues(alpha: 0.45), color)
                : color,
            border: Border(
              right: c == _gridSize - 1
                  ? BorderSide.none
                  : cell.region == _board[r][c + 1].region
                  ? thin
                  : thick,
              bottom: r == _gridSize - 1
                  ? BorderSide.none
                  : cell.region == _board[r + 1][c].region
                  ? thin
                  : thick,
            ),
          ),
          alignment: Alignment.center,
          child: _buildCellContent(cell),
        ),
      ),
    );
  }

  Widget _buildCellContent(QueensCell cell) {
    if (cell.isQueen) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text('👑', style: TextStyle(fontSize: _gridSize > 9 ? 20 : 26)),
              if (cell.isConflict)
                const Icon(Icons.close_rounded, color: Colors.red, size: 28),
            ],
          ),
        ),
      );
    }
    if (cell.isCross) {
      return Text(
        '×',
        style: GoogleFonts.baloo2(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF262626),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildRulesCard() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _lineColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: const Color(0xFFE8F0FE),
          child: InkWell(
            key: const Key('daily-rules-toggle'),
            onTap: () => setState(() => _isRulesExpanded = !_isRulesExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cách chơi',
                      style: GoogleFonts.baloo2(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Icon(
                    _isRulesExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_isRulesExpanded)
          Padding(
            key: const Key('daily-rules-content'),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _rule('1', const [
                  TextSpan(text: 'Mục tiêu là đặt chính xác một 👑 trong mỗi '),
                  TextSpan(
                    text: 'hàng, cột và vùng màu.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ]),
                const SizedBox(height: 8),
                _rule('2', const [
                  TextSpan(
                    text: 'Chạm một lần để đặt × và chạm hai lần để đặt 👑. ',
                  ),
                  TextSpan(text: 'Dùng × để đánh dấu ô không thể đặt 👑.'),
                ]),
                const SizedBox(height: 8),
                _rule('3', const [
                  TextSpan(text: 'Hai 👑 '),
                  TextSpan(
                    text: 'không chạm nhau',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ', kể cả theo đường chéo.'),
                ]),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _rule(String number, List<InlineSpan> spans) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFFE8F0FE),
          shape: BoxShape.circle,
        ),
        child: Text(
          number,
          style: GoogleFonts.baloo2(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text.rich(
          TextSpan(children: spans),
          style: GoogleFonts.baloo2(
            fontSize: 13,
            height: 1.4,
            color: const Color(0xFF334155),
          ),
        ),
      ),
    ],
  );
}
