import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../services/custom_flashcard_service.dart';
import '../services/scanned_document_service.dart';
import 'widgets/checkin_logic.dart';

class LearningDashboardScreen extends StatefulWidget {
  const LearningDashboardScreen({super.key});

  @override
  State<LearningDashboardScreen> createState() =>
      _LearningDashboardScreenState();
}

class _LearningDashboardScreenState extends State<LearningDashboardScreen> {
  bool _isLoading = true;
  XpState _xpState = const XpState(xp: 0, level: 1);
  int _docCount = 0;
  int _flashcardCount = 0;
  int _checkinStreak = 0;
  int _gamesPlayed = 0;
  double _avgStars = 0;
  List<int> _last7DaysCounts = List.filled(7, 0);

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);

    final xp = await XpService.instance.loadXp();
    final docs = await ScannedDocumentService.instance.getDocuments();
    final cards = await CustomFlashcardService.instance.getAllFlashcards();

    int streak = 0;
    int gamesCount = 0;
    double avgStars = 0;
    final dayCounts = List<int>.filled(7, 0);
    final now = DateTime.now();

    // Đếm tài liệu tạo trong 7 ngày gần nhất
    for (final d in docs) {
      final diff = DateTime(now.year, now.month, now.day)
          .difference(DateTime(d.createdAt.year, d.createdAt.month, d.createdAt.day))
          .inDays;
      if (diff >= 0 && diff < 7) {
        dayCounts[6 - diff] += 1;
      }
    }

    final supabase = SupabaseService.instance;
    if (supabase.isOfflineDemoMode || supabase.isConfigured) {
      try {
        final checkedDates = await supabase.getCheckinDates();
        streak = CheckinLogic.calculateStreak(checkedDates, now);
      } catch (e) {
        debugPrint('LearningDashboardScreen checkin error: $e');
      }
    }

    if (supabase.isOfflineDemoMode || supabase.isConfigured) {
      try {
        List<dynamic> scoreList = const [];
        if (supabase.isOfflineDemoMode) {
          scoreList = await supabase.getScores();
        } else {
          final uid = supabase.client.auth.currentUser?.id;
          if (uid != null) {
            final scores = await supabase.client
                .from('game_scores')
                .select('stars, completed_at')
                .eq('profile_id', uid);
            scoreList = scores as List;
          }
        }

        gamesCount = scoreList.length;
        if (gamesCount > 0) {
          final totalStars = scoreList.fold<int>(
            0,
            (sum, e) => sum + ((e['stars'] as num?)?.toInt() ?? 0),
          );
          avgStars = totalStars / gamesCount;
        }
        for (final s in scoreList) {
          final dt =
              DateTime.tryParse(s['completed_at']?.toString() ?? '')?.toLocal();
          if (dt != null) {
            final diff = DateTime(now.year, now.month, now.day)
                .difference(DateTime(dt.year, dt.month, dt.day))
                .inDays;
            if (diff >= 0 && diff < 7) {
              dayCounts[6 - diff] += 1;
            }
          }
        }
      } catch (e) {
        debugPrint('LearningDashboardScreen game_scores error: $e');
      }
    }

    if (!mounted) return;
    setState(() {
      _xpState = xp;
      _docCount = docs.length;
      _flashcardCount = cards.length;
      _checkinStreak = streak;
      _gamesPlayed = gamesCount;
      _avgStars = avgStars;
      _last7DaysCounts = dayCounts;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Dashboard Tiến Độ Học',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildXpCard(),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _StatTile(
                        icon: Icons.document_scanner_rounded,
                        color: const Color(0xFF0047AB),
                        label: 'Tài liệu đã quét',
                        value: '$_docCount',
                      ),
                      _StatTile(
                        icon: Icons.style_rounded,
                        color: const Color(0xFF7C3AED),
                        label: 'Từ vựng đã tạo',
                        value: '$_flashcardCount',
                      ),
                      _StatTile(
                        icon: Icons.sports_esports_rounded,
                        color: const Color(0xFFD97706),
                        label: 'Lượt chơi Game',
                        value: '$_gamesPlayed (${_avgStars.toStringAsFixed(1)}⭐)',
                      ),
                      _StatTile(
                        icon: Icons.local_fire_department_rounded,
                        color: const Color(0xFFDC2626),
                        label: 'Ngày điểm danh',
                        value: '$_checkinStreak ngày',
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildWeeklyChart(),
                ],
              ),
            ),
    );
  }

  Widget _buildXpCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                child: Text(
                  'Lv.${_xpState.level}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cấp độ học tập',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    '${_xpState.xp} XP',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _xpState.progress,
              minHeight: 10,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_xpState.xpInCurrentLevel}/100 XP để lên Level ${_xpState.level + 1}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    final maxY = (_last7DaysCounts.reduce((a, b) => a > b ? a : b) + 2)
        .toDouble();
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hoạt động 7 ngày gần nhất',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: BarChart(
              BarChartData(
                maxY: maxY < 5 ? 5 : maxY,
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx > 6) return const SizedBox.shrink();
                        final day = now.subtract(Duration(days: 6 - idx));
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${day.day}/${day.month}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(7, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: _last7DaysCounts[i].toDouble(),
                        color: const Color(0xFF2563EB),
                        width: 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
