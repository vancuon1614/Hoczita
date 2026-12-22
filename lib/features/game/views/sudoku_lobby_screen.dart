import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../utils/sudoku_generator.dart';
import '../services/sudoku_multiplayer_service.dart';
import 'sudoku_game_screen.dart';

class SudokuLobbyScreen extends StatefulWidget {
  const SudokuLobbyScreen({super.key});

  @override
  State<SudokuLobbyScreen> createState() => _SudokuLobbyScreenState();
}

class _SudokuLobbyScreenState extends State<SudokuLobbyScreen> {
  final SudokuMultiplayerService _multiplayerService =
      SudokuMultiplayerService();
  final TextEditingController _roomCodeController = TextEditingController();
  SudokuDifficulty _selectedDifficulty = SudokuDifficulty.medium;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _multiplayerService.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }

  Future<void> _showMatchSheet() async {
    var closing = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetContext) => PopScope(
        canPop: false,
        child: ListenableBuilder(
          listenable: _multiplayerService,
          builder: (context, _) {
            final service = _multiplayerService;
            if (service.state == MatchState.playing && !closing) {
              closing = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              });
            }
            final counting = service.state == MatchState.countdown;
            final searching = service.state == MatchState.searching;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    service.errorMessage != null
                        ? 'Chưa thể kết nối'
                        : counting
                        ? (service.opponent?.isBot == true
                              ? 'Đấu với máy'
                              : 'Đã kết nối người chơi')
                        : searching
                        ? 'Đang tìm đối thủ'
                        : 'Phòng bạn bè',
                    style: GoogleFonts.baloo2(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (searching || counting)
                    Text(
                      counting
                          ? '${service.countdownSeconds}'
                          : '${service.searchSecondsRemaining}',
                      key: const Key('sudoku-match-countdown'),
                      style: GoogleFonts.baloo2(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  if (service.errorMessage != null)
                    Text(service.errorMessage!, textAlign: TextAlign.center)
                  else if (counting)
                    Text('Đối thủ: ${service.opponent?.name ?? "Người chơi"}')
                  else if (searching)
                    const Text(
                      'Tìm người chơi trong 15 giây. Nếu chưa có ai, bạn sẽ đấu với máy.',
                      textAlign: TextAlign.center,
                    )
                  else ...[
                    if (service.isHost)
                      SelectableText(
                        service.roomCode ?? '',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    Text(
                      service.isHost
                          ? 'Chia sẻ mã và chờ bạn vào phòng.'
                          : 'Đang kết nối với chủ phòng…',
                    ),
                  ],
                  const SizedBox(height: 20),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    onPressed: () {
                      service.cancelMatch();
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Trở về'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    if (!mounted) return;
    if (_multiplayerService.state == MatchState.playing) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SudokuGameScreen(
            initialDifficulty: _multiplayerService.selectedDifficulty,
            multiplayerService: _multiplayerService,
          ),
        ),
      );
      if (mounted) _multiplayerService.cancelMatch();
    } else if (_multiplayerService.state != MatchState.idle) {
      _multiplayerService.cancelMatch();
    }
  }

  void _startSoloGame(SudokuDifficulty diff) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SudokuGameScreen(initialDifficulty: diff),
      ),
    );
  }

  void _startQuickMatch() {
    _multiplayerService.startQuickMatch(_selectedDifficulty);
    _showMatchSheet();
  }

  void _showCreateRoomSheet() {
    _multiplayerService.createPrivateRoom(_selectedDifficulty);
    _showMatchSheet();
  }

  void _showJoinRoomDialog() {
    _roomCodeController.clear();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          scrollable: true,
          title: Text(
            'Nhập mã phòng',
            style: GoogleFonts.baloo2(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Nhập mã 6 ký tự do bạn bè chia sẻ:',
                style: GoogleFonts.baloo2(
                  fontSize: 14,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _roomCodeController,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                style: GoogleFonts.baloo2(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
                decoration: InputDecoration(
                  labelText: 'Mã phòng',
                  hintText: 'Ví dụ: SK8921',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    letterSpacing: 2,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Hủy',
                style: GoogleFonts.baloo2(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                final code = _roomCodeController.text.trim();
                if (code.isNotEmpty) {
                  Navigator.pop(ctx);
                  _multiplayerService.joinPrivateRoom(code);
                  _showMatchSheet();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Vào trận',
                style: GoogleFonts.baloo2(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BANNER CHÍNH
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Quay lại',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white24,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Đấu trường Sudoku',
                            style: GoogleFonts.baloo2(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Thách đấu người chơi trực tiếp, ghép nhanh ngẫu nhiên hoặc tạo phòng so tài cùng bạn bè!',
                            style: GoogleFonts.baloo2(
                              fontSize: 13.5,
                              color: Colors.white.withValues(alpha: 0.94),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'ImageFolder/game_icon_sudoku.webp',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 2. CHẾ ĐỘ ĐỐI KHÁNG ONLINE
              Text(
                'Chế độ đấu trường',
                style: GoogleFonts.baloo2(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 12),

              // Chọn độ khó cho thi đấu
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Độ khó thi đấu:',
                        style: GoogleFonts.baloo2(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF475569),
                        ),
                      ),
                    ),
                    Flexible(
                      child: DropdownButton<SudokuDifficulty>(
                        isExpanded: true,
                        hint: const Text('Chọn độ khó'),
                        value: _selectedDifficulty,
                        underline: const SizedBox.shrink(),
                        items: SudokuDifficulty.values.map((d) {
                          return DropdownMenuItem(
                            value: d,
                            child: Text(
                              d.label,
                              style: GoogleFonts.baloo2(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1D4ED8),
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedDifficulty = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildLobbyActionCard(
                      title: 'Ghép tự động',
                      subtitle: 'Ghép trận trong 15 giây',
                      icon: Icons.bolt_rounded,
                      color: const Color(0xFF0369A1),
                      badge: 'Tốc độ',
                      onTap: _startQuickMatch,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLobbyActionCard(
                      title: 'Tạo phòng',
                      subtitle: 'Lấy mã mời bạn bè',
                      icon: Icons.group_add_rounded,
                      color: const Color(0xFF7C3AED),
                      badge: 'Mã mời',
                      onTap: _showCreateRoomSheet,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _showJoinRoomDialog,
                  icon: const Icon(Icons.login_rounded, size: 20),
                  label: Text(
                    'Nhập mã phòng',
                    style: GoogleFonts.baloo2(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // 3. CHẾ ĐỘ CHƠI ĐƠN (LUYỆN TẬP TỰ DO 6 CẤP ĐỘ)
              Text(
                'Luyện tập tự do (chơi đơn)',
                style: GoogleFonts.baloo2(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 12),

              ...SudokuDifficulty.values.map((diff) {
                return _buildDifficultyRow(diff);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLobbyActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required String badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge,
                      style: GoogleFonts.baloo2(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.baloo2(
                fontSize: 12,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyRow(SudokuDifficulty diff) {
    final color = switch (diff) {
      SudokuDifficulty.easy => const Color(0xFF047857),
      SudokuDifficulty.medium => AppColors.secondary,
      SudokuDifficulty.hard => const Color(0xFFBE123C),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: () => _startSoloGame(diff),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(
              '${diff.targetClues}',
              style: GoogleFonts.baloo2(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          title: Text(
            diff.label,
            style: GoogleFonts.baloo2(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          subtitle: Text(
            '~${diff.targetClues} ô gợi ý sẵn',
            style: GoogleFonts.baloo2(
              fontSize: 12.5,
              color: const Color(0xFF64748B),
            ),
          ),
          trailing: Icon(
            Icons.play_circle_fill_rounded,
            color: color,
            size: 32,
          ),
        ),
      ),
    );
  }
}
