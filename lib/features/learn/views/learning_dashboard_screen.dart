import '../../../core/widgets/app_heading.dart';
import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../services/custom_flashcard_service.dart';
import '../services/scanned_document_service.dart';
import 'widgets/checkin_logic.dart';
import '../models/custom_flashcard.dart';
import '../models/scanned_document.dart';
import '../../game/views/custom_ocr_game_hub_screen.dart';
import '../services/learning_progress_service.dart';
import '../services/study_schedule_service.dart';
import '../models/study_schedule.dart';
import 'counting_lesson_screen.dart';
import 'math_ops_lesson_screen.dart';
import 'widgets/study_schedule_sheet.dart';
import 'random_flashcard_screen.dart';
import 'topic_selection_sheet.dart';
import 'advanced_flashcard_screen.dart';
import 'math_document_screen.dart';
import '../../../core/theme/app_theme.dart';

class LearningDashboardScreen extends StatefulWidget {
  const LearningDashboardScreen({
    super.key,
    this.embedded = false,
    this.studyTools,
  });

  final Widget? studyTools;

  /// Hiển thị kế hoạch và tiến độ trong tab Học tập; route riêng mở thống kê.
  final bool embedded;

  @override
  State<LearningDashboardScreen> createState() =>
      _LearningDashboardScreenState();
}

class _LearningDashboardScreenState extends State<LearningDashboardScreen> {
  bool _isLoading = true;
  XpState _xpState = const XpState(xp: 0, level: 1);
  int _docCount = 0;
  int _flashcardCount = 0;
  List<CustomFlashcard> _dueCards = [];
  List<ScannedDocument> _documents = [];
  int _checkinStreak = 0;
  int _bestStreak = 0;
  int _globalPeakCount = 0;
  String _globalPeakName = 'Người học HocZiTa';
  String? _globalPeakAvatarUrl;
  DateTime? _globalPeakDate;
  int _gamesPlayed = 0;
  double _avgStars = 0;
  List<int> _last7DaysCounts = List.filled(7, 0);
  int _loadRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    CustomFlashcardService.instance.reviewVersion.addListener(_loadDashboard);
    LearningProgressService.instance.progressVersion.addListener(
      _loadDashboard,
    );
  }

  @override
  void dispose() {
    CustomFlashcardService.instance.reviewVersion.removeListener(
      _loadDashboard,
    );
    LearningProgressService.instance.progressVersion.removeListener(
      _loadDashboard,
    );
    super.dispose();
  }

  Future<void> _openDueReview() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final doc in _documents.where(
              (doc) => _dueCards.any((card) => card.documentId == doc.id),
            ))
              ListTile(
                title: Text(doc.title),
                subtitle: Text(doc.subject),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => doc.isMath
                          ? MathDocumentScreen(document: doc)
                          : CustomOcrGameHubScreen(
                              documentTitle: doc.title,
                              subject: doc.subject,
                              cards: _dueCards
                                  .where((card) => card.documentId == doc.id)
                                  .toList(),
                              dueOnly: true,
                            ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadDashboard() async {
    final request = ++_loadRequest;

    final xp = await XpService.instance.loadXp();
    final docs = await ScannedDocumentService.instance.getDocuments();
    final cards = await CustomFlashcardService.instance.getAllFlashcards();

    int streak = 0;
    int bestStreak = 0;
    int gamesCount = 0;
    double avgStars = 0;
    final dayCounts = List<int>.filled(7, 0);
    final allDayCounts = <DateTime, int>{};
    final now = DateTime.now();

    // Đếm tài liệu tạo trong 7 ngày gần nhất và toàn bộ lịch sử
    for (final d in docs) {
      final day = DateTime(
        d.createdAt.year,
        d.createdAt.month,
        d.createdAt.day,
      );
      allDayCounts[day] = (allDayCounts[day] ?? 0) + 1;
      final diff = DateTime(
        now.year,
        now.month,
        now.day,
      ).difference(day).inDays;
      if (diff >= 0 && diff < 7) {
        dayCounts[6 - diff] += 1;
      }
    }

    final supabase = SupabaseService.instance;
    if (supabase.isOfflineDemoMode || supabase.isConfigured) {
      try {
        final checkedDates = await supabase.getCheckinDates();
        streak = CheckinLogic.calculateStreak(checkedDates, now);
        final sorted =
            checkedDates
                .map((d) => DateTime(d.year, d.month, d.day))
                .toSet()
                .toList()
              ..sort();
        int run = 0;
        DateTime? prev;
        for (final d in sorted) {
          run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
          if (run > bestStreak) bestStreak = run;
          prev = d;
        }
        if (streak > bestStreak) bestStreak = streak;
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
          final dt = DateTime.tryParse(
            s['completed_at']?.toString() ?? '',
          )?.toLocal();
          if (dt != null) {
            final day = DateTime(dt.year, dt.month, dt.day);
            allDayCounts[day] = (allDayCounts[day] ?? 0) + 1;
            final diff = DateTime(
              now.year,
              now.month,
              now.day,
            ).difference(day).inDays;
            if (diff >= 0 && diff < 7) {
              dayCounts[6 - diff] += 1;
            }
          }
        }
      } catch (e) {
        debugPrint('LearningDashboardScreen game_scores error: $e');
      }
    }

    int bestActivityCount = 0;
    DateTime? bestActivityDate;
    for (final entry in allDayCounts.entries) {
      // Chỉ tính trong năm dương lịch hiện tại: sang năm mới tự reset về 0
      if (entry.key.year != now.year) {
        continue;
      }
      if (entry.value > bestActivityCount ||
          (entry.value == bestActivityCount &&
              (bestActivityDate == null ||
                  entry.key.isAfter(bestActivityDate)))) {
        bestActivityCount = entry.value;
        bestActivityDate = entry.key;
      }
    }

    int globalPeakCount = bestActivityCount;
    String globalPeakName = 'Bạn';
    String? globalPeakAvatarUrl;
    DateTime? globalPeakDate = bestActivityDate;

    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final res = await supabase.client.rpc(
          'get_global_yearly_activity_peak',
        );
        if (res is List && res.isNotEmpty) {
          final row = Map<String, dynamic>.from(res.first as Map);
          final count = (row['activity_count'] as num?)?.toInt() ?? 0;
          final date = DateTime.tryParse(
            row['activity_date']?.toString() ?? '',
          );
          final name = row['display_name']?.toString().trim();
          final avatar = row['avatar_url']?.toString().trim();
          if (count > 0 && date != null) {
            globalPeakCount = count;
            globalPeakDate = date;
            globalPeakName = (name != null && name.isNotEmpty)
                ? name
                : 'Người học HocZiTa';
            globalPeakAvatarUrl = (avatar != null && avatar.isNotEmpty)
                ? avatar
                : null;
          }
        }
      } catch (e) {
        debugPrint('get_global_yearly_activity_peak fallback to local: $e');
      }
    }

    if (!mounted || request != _loadRequest) return;
    final mathDocumentIds = docs
        .where((doc) => doc.isMath)
        .map((doc) => doc.id)
        .toSet();
    setState(() {
      _xpState = xp;
      _docCount = docs.length;
      _flashcardCount = cards.length;
      _dueCards = cards
          .where(
            (card) =>
                !mathDocumentIds.contains(card.documentId) &&
                card.needsReview(now),
          )
          .toList();
      _documents = docs;
      _checkinStreak = streak;
      _bestStreak = bestStreak;
      _globalPeakCount = globalPeakCount;
      _globalPeakName = globalPeakName;
      _globalPeakAvatarUrl = globalPeakAvatarUrl;
      _globalPeakDate = globalPeakDate;
      _gamesPlayed = gamesCount;
      _avgStars = avgStars;
      _last7DaysCounts = dayCounts;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _buildJourney();
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FC),
      appBar: AppBar(
        title: const AppHeading(
          'Thống kê hoạt động',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: _buildStatistics(),
        ),
      ),
    );
  }

  Widget _buildJourney() {
    return Column(
      key: const Key('learning-journey'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LearningGoalsCard(
          expandLessonsInitially: false,
          afterToday: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_dueCards.isNotEmpty) ...[
                const SizedBox(height: 12),
                Material(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    key: const Key('journey-due-review'),
                    leading: const Icon(
                      Icons.style_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      '${_dueCards.length} thẻ cần ôn hôm nay',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openDueReview,
                  ),
                ),
              ],
              if (widget.studyTools != null) ...[
                const SizedBox(height: 12),
                widget.studyTools!,
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatistics() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildXpCard(),
        const SizedBox(height: 16),
        // Asymmetric Metrics: 2 Highlight Cards
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildHighlightMetricCard(
                  bgColor: const Color(0xFFFEF7E0),
                  icon: Icons.sports_esports_rounded,
                  iconColor: const Color(0xFF5F1C00),
                  badge: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _avgStars.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1B22),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: Color(0xFFF59E0B),
                      ),
                    ],
                  ),
                  value: '$_gamesPlayed',
                  label: 'Lượt chơi Game',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHighlightMetricCard(
                  bgColor: const Color(0xFFFCE7F3),
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFBA1A1A),
                  badge: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 13,
                        color: Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'Kỷ lục $_bestStreak',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1B22),
                        ),
                      ),
                    ],
                  ),
                  value: '$_checkinStreak ngày',
                  label: 'Ngày điểm danh',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Secondary Strip: Docs & Vocab
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: const Color(0xFFC3C6D5).withValues(alpha: 0.4),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F002D77),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _buildStripMetric(
                    iconBg: const Color(0xFFE8F0FE),
                    icon: Icons.document_scanner_rounded,
                    iconColor: const Color(0xFF0047AB),
                    value: '$_docCount',
                    label: 'Tài liệu đã quét',
                  ),
                ),
                Container(
                  width: 1,
                  color: const Color(0xFFC3C6D5).withValues(alpha: 0.35),
                ),
                Expanded(
                  child: _buildStripMetric(
                    iconBg: const Color(0xFFF3E8FF),
                    icon: Icons.style_rounded,
                    iconColor: const Color(0xFF1E3A8A),
                    value: '$_flashcardCount',
                    label: 'Từ vựng đã tạo',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildWeeklyChart(),
      ],
    );
  }

  Widget _buildHighlightMetricCard({
    required Color bgColor,
    required IconData icon,
    required Color iconColor,
    required Widget badge,
    required String value,
    required String label,
  }) {
    return Container(
      key: ValueKey('activity-metric-$label'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFC3C6D5).withValues(alpha: 0.3),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F002D77),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: badge,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1B22),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF434653),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStripMetric({
    required Color iconBg,
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1B22),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF434653),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildXpCard() {
    final remainingXp = 100 - _xpState.xpInCurrentLevel;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFC3C6D5).withValues(alpha: 0.4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F002D77),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Radial XP Ring
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: _xpState.progress.clamp(0.03, 1.0),
                    strokeWidth: 8,
                    strokeCap: StrokeCap.round,
                    backgroundColor: const Color(0xFFE8F0FE),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF0047AB),
                    ),
                  ),
                ),
                Text(
                  'Lv.${_xpState.level}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0047AB),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Cấp độ học tập',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF434653),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F0FE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Lv.${_xpState.level + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0047AB),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_xpState.xp} XP',
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1B22),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cần thêm $remainingXp XP để lên cấp mới',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF434653),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyChart() {
    final now = DateTime.now();
    int maxCount = 0;
    int maxIdx = 6;
    for (int i = 0; i < _last7DaysCounts.length; i++) {
      if (_last7DaysCounts[i] >= maxCount) {
        maxCount = _last7DaysCounts[i];
        maxIdx = i;
      }
    }
    final int scalePeak = maxCount > _globalPeakCount
        ? maxCount
        : _globalPeakCount;
    final double yStep = scalePeak <= 4 ? 2.0 : (scalePeak / 3).ceilToDouble();
    final double chartMax = yStep * 3;
    final bestDay = now.subtract(Duration(days: 6 - maxIdx));
    final bestLabel =
        '${bestDay.day.toString().padLeft(2, '0')}/${bestDay.month.toString().padLeft(2, '0')} · $maxCount hoạt động';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFC3C6D5).withValues(alpha: 0.4),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F002D77),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nhịp độ 7 ngày',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1B22),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tài liệu đã quét và lượt chơi',
                      style: TextStyle(fontSize: 13, color: Color(0xFF434653)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Cao nhất: $maxCount',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0047AB),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 270,
            child: BarChart(
              BarChartData(
                maxY: chartMax,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yStep,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: const Color(0xFFC3C6D5).withValues(alpha: 0.45),
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: const Border(
                    bottom: BorderSide(color: Color(0xFFC3C6D5), width: 1),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: yStep,
                      getTitlesWidget: (val, _) {
                        final isTop = (val - chartMax).abs() < 0.01;
                        final canTapPeak =
                            isTop &&
                            _globalPeakCount > 0 &&
                            _globalPeakDate != null;
                        final label = Text(
                          canTapPeak ? '$_globalPeakCount' : '${val.round()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: canTapPeak
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: canTapPeak
                                ? const Color(0xFF0047AB)
                                : const Color(0xFF434653),
                            decoration: canTapPeak
                                ? TextDecoration.underline
                                : TextDecoration.none,
                          ),
                        );
                        if (!canTapPeak) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: label,
                          );
                        }
                        return GestureDetector(
                          onTap: _showGlobalPeakDialog,
                          behavior: HitTestBehavior.opaque,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: label,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx > 6) return const SizedBox.shrink();
                        final day = now.subtract(Duration(days: 6 - idx));
                        final isActive = _last7DaysCounts[idx] > 0;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isActive
                                  ? const Color(0xFF0047AB)
                                  : const Color(0xFF434653),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(7, (i) {
                  final count = _last7DaysCounts[i];
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: count == 0 ? 0.18 : count.toDouble(),
                        color: count == 0
                            ? const Color(0xFFE8E7F0)
                            : (i == maxIdx
                                  ? const Color(0xFF0047AB)
                                  : const Color(0xFF1E60D0)),
                        width: 10,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(999),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: const Color(0xFFC3C6D5).withValues(alpha: 0.35),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Ngày tích cực nhất',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF434653),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  bestLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0047AB),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeakAvatar(String? avatarUrl) {
    const fallback = Icon(Icons.person_rounded, color: Colors.white, size: 24);
    if (avatarUrl == null || avatarUrl.isEmpty) return fallback;
    if (avatarUrl.startsWith('data:image')) {
      try {
        final base64Part = avatarUrl.split(',').last;
        return Image.memory(
          base64Decode(base64Part),
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        );
      } catch (_) {
        return fallback;
      }
    }
    return Image.network(
      avatarUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  void _showGlobalPeakDialog() {
    final date = _globalPeakDate;
    if (date == null || _globalPeakCount <= 0) return;
    final dateText =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final avatarUrl = _globalPeakAvatarUrl;

    showDialog<void>(
      context: context,
      barrierColor: const Color(0x8C1A1B22),
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        backgroundColor: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Celebratory Top Banner
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF7E0),
                border: Border(
                  bottom: BorderSide(
                    color: const Color(0xFFC3C6D5).withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFF59E0B),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kỷ lục toàn hệ thống · ${date.year}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5F1C00),
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Mốc hoạt động cao nhất',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1B22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Modal Body
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Record Holder Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F0FE),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0047AB),
                            shape: BoxShape.circle,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _buildPeakAvatar(avatarUrl),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Người giữ kỷ lục',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF001848),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _globalPeakName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0047AB),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2 Key Metrics
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F3FC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(
                                  0xFFC3C6D5,
                                ).withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.bolt_rounded,
                                      size: 16,
                                      color: Color(0xFF0047AB),
                                    ),
                                    SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Số hoạt động',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF434653),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '$_globalPeakCount',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0047AB),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'lượt/ngày',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF434653),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F3FC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(
                                  0xFFC3C6D5,
                                ).withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 14,
                                      color: Color(0xFF434653),
                                    ),
                                    SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        'Ngày đạt',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF434653),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  dateText,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A1B22),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // System Reset Notice
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F3FC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: Color(0xFF434653),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kỷ lục này được tồn tại trong năm (tính theo thời gian thực). Sau khi qua năm mới hệ thống sẽ reset về mốc ban đầu',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: Color(0xFF434653),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Primary Action
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0047AB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text(
                        'Đóng',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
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
    );
  }
}

class LearningGoalsCard extends StatefulWidget {
  const LearningGoalsCard({
    super.key,
    this.expandLessonsInitially = false,
    this.afterToday,
  });

  final Widget? afterToday;

  final bool expandLessonsInitially;
  @override
  State<LearningGoalsCard> createState() => _LearningGoalsCardState();
}

class _LearningGoalsCardState extends State<LearningGoalsCard> {
  Map<String, dynamic>? _progress;
  Map<String, dynamic>? _englishProgress;
  Map<String, dynamic>? _englishVocabulary;
  List<Map<String, dynamic>> _reviewTopics = [];
  List<Map<String, dynamic>> _englishTopics = [];
  bool _mathOpen = false;
  bool _englishOpen = false;
  int _request = 0;
  int _scheduleRequest = 0;
  StudySchedule? _schedule;

  Future<void> _loadSchedule() async {
    final request = ++_scheduleRequest;
    final schedule = await StudyScheduleService.instance.load();
    if (!mounted || request != _scheduleRequest) return;
    setState(() => _schedule = schedule);
  }

  Widget _miniGoalTile({
    required IconData icon,
    required String label,
    required String valueText,
    required double ratio,
    required Color barColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: AppColors.primary),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            semanticsLabel: 'Tiến độ $label',
            value: ratio.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.primaryLight,
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }

  Future<void> _openLesson(Widget lesson) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => lesson),
    );
    if (mounted) _load();
  }

  Future<void> _chooseLesson() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Chọn bài học hôm nay',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Toán học',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            ListTile(
              key: const Key('choose-counting'),
              title: const Text('Đếm số'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, 'counting'),
            ),
            ListTile(
              key: const Key('choose-math-ops'),
              title: const Text('Cộng và trừ'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, 'math_ops'),
            ),
            const Divider(),
            const Text(
              'Tiếng Anh',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            ListTile(
              key: const Key('choose-english-basic'),
              title: const Text('Từ vựng theo chủ đề'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, 'english_basic'),
            ),
            ListTile(
              key: const Key('choose-english-advanced'),
              title: const Text('Từ vựng nâng cao'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, 'english_advanced'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'english_basic') {
      await TopicSelectionSheet.show(context);
      if (mounted) _load();
    } else {
      await _openLesson(switch (choice) {
        'counting' => const CountingLessonScreen(),
        'math_ops' => const MathOpsLessonScreen(),
        _ => const AdvancedFlashcardScreen(),
      });
    }
  }

  Widget _pathStep(
    int step,
    String title,
    String detail,
    VoidCallback onTap, {
    bool last = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFDEE5ED)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 2,
          ),
          leading: CircleAvatar(
            radius: 15,
            backgroundColor: const Color(0xFFEEF2FC),
            child: Text(
              '$step',
              style: const TextStyle(fontSize: 13, color: Color(0xFF263D82)),
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            detail,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            size: 18,
            color: AppColors.primary,
          ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _progressSummary(String label, String value) => SizedBox(
    width: double.infinity,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.left,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _reviewPanel(List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDEE5ED)),
    ),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.lightbulb, size: 16, color: Color(0xFFF59E0B)),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Gợi ý ôn tập',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF253B86),
                  ),
                ),
              ),
              Text(
                'Đề xuất',
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );

  Widget _subjectSection(List<Widget> children, {bool english = false}) {
    final color = english ? const Color(0xFF253B86) : const Color(0xFF0D7C78);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: english ? const Color(0xFFF7F5FF) : const Color(0xFFF2FBFB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: color.withValues(alpha: 0.18)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: Key(english ? 'subject-english' : 'subject-math'),
            onExpansionChanged: (open) => setState(() {
              if (english) {
                _englishOpen = open;
              } else {
                _mathOpen = open;
              }
            }),
            initiallyExpanded: widget.expandLessonsInitially,
            tilePadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            childrenPadding: const EdgeInsets.symmetric(horizontal: 10),
            showTrailingIcon: false,
            title: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    english
                        ? Icons.translate_rounded
                        : Icons.calculate_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      english ? 'Tiếng Anh' : 'Toán học',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: Colors.white,
                    child: Icon(
                      (english ? _englishOpen : _mathOpen)
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: color,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            children: children,
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    LearningProgressService.instance.progressVersion.addListener(_load);
    StudyScheduleService.instance.version.addListener(_loadSchedule);
    _load();
    _loadSchedule();
  }

  Future<void> _load() async {
    final request = ++_request;
    final progress = await LearningProgressService.instance
        .getMathTodayProgress();
    final topics = await LearningProgressService.instance.getReviewTopics();
    final englishProgress = await LearningProgressService.instance
        .getEnglishTodayProgress();
    final englishTopics = await LearningProgressService.instance
        .getEnglishReviewTopics();
    final vocabulary = await LearningProgressService.instance
        .getEnglishBasicProgress();
    if (!mounted || request != _request) return;
    setState(() {
      _progress = progress;
      _reviewTopics = topics;
      _englishProgress = englishProgress;
      _englishTopics = englishTopics;
      _englishVocabulary = vocabulary;
    });
  }

  @override
  void dispose() {
    LearningProgressService.instance.progressVersion.removeListener(_load);
    StudyScheduleService.instance.version.removeListener(_loadSchedule);
    super.dispose();
  }

  Future<void> _editGoal({bool english = false}) async {
    final target = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final target
                in (english
                    ? LearningProgressService.dailyEnglishTargets
                    : LearningProgressService.dailyMathTargets))
              ListTile(
                title: Text('$target ${english ? 'từ' : 'câu'}/ngày'),
                selected:
                    target ==
                    (english ? _englishProgress : _progress)?['target'],
                onTap: () => Navigator.pop(context, target),
              ),
          ],
        ),
      ),
    );
    if (target != null) {
      if (english) {
        await LearningProgressService.instance.setDailyEnglishTarget(target);
      } else {
        await LearningProgressService.instance.setDailyMathTarget(target);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final weak = _reviewTopics
        .where(
          (topic) =>
              (topic['correct'] as int) / (topic['attempts'] as int) <
              LearningProgressService.weakTopicAccuracyThreshold,
        )
        .toList();
    final suggestions = weak.isNotEmpty ? weak : _reviewTopics;
    final englishWeak = _englishTopics
        .where(
          (topic) =>
              (topic['correct'] as int) / (topic['attempts'] as int) <
              LearningProgressService.weakTopicAccuracyThreshold,
        )
        .toList();
    final englishSuggestions = englishWeak.isNotEmpty
        ? englishWeak
        : _englishTopics;
    final topicNames = {
      for (final topic in TopicSelectionSheet.topics)
        if (topic.category != null) topic.category!.toLowerCase(): topic.title,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('journey-today'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.14),
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Mục tiêu hôm nay',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<bool>(
                    key: const Key('edit-daily-goals'),
                    tooltip: 'Chỉnh sửa mục tiêu',
                    onSelected: (english) => _editGoal(english: english),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: false,
                        key: Key('edit-math-goal'),
                        child: Text('Mục tiêu Toán'),
                      ),
                      PopupMenuItem(
                        value: true,
                        key: Key('edit-english-goal'),
                        child: Text('Mục tiêu Tiếng Anh'),
                      ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        maxWidth: 130,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Chỉnh sửa mục tiêu',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _miniGoalTile(
                icon: Icons.calculate_outlined,
                label: 'Toán',
                valueText:
                    '${_progress?['count'] ?? 0}/${_progress?['target'] ?? 20} câu',
                ratio: (_progress?['ratio'] as double?) ?? 0.0,
                barColor: AppColors.primary,
              ),
              const SizedBox(height: 10),
              _miniGoalTile(
                icon: Icons.translate_rounded,
                label: 'Tiếng Anh',
                valueText:
                    '${_englishProgress?['count'] ?? 0}/${_englishProgress?['target'] ?? 10} từ',
                ratio: (_englishProgress?['ratio'] as double?) ?? 0.0,
                barColor: AppColors.secondary,
              ),

              const SizedBox(height: 10),
              FilledButton.icon(
                key: const Key('journey-continue'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _progress == null || _englishProgress == null
                    ? null
                    : _chooseLesson,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text(
                  'Bắt đầu học hôm nay',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const Key('study-plan-schedule'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => StudyScheduleSheet.show(context),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _schedule == null
                            ? 'Lịch học: Đang tải…'
                            : _schedule!.enabled
                            ? 'Lịch học: ${_schedule!.subject} lúc ${_schedule!.timeLabel}'
                            : 'Lịch học: Chưa bật nhắc học',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Sửa'),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.afterToday != null) widget.afterToday!,
        const StudyReminderBanner(),
        const SizedBox(height: 12),
        Container(
          key: const Key('study-plan-card'),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.surface, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.border.withValues(alpha: 0.7),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _subjectSection([
                    _progressSummary(
                      'Mục tiêu hôm nay',
                      '${_progress?['count'] ?? 0}/${_progress?['target'] ?? 20} câu đúng',
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_progress?['ratio'] as double?) ?? 0,
                      semanticsLabel: 'Tiến độ mục tiêu Toán hôm nay',
                      color: const Color(0xFF0D7C78),
                      backgroundColor: const Color(0xFFDDF3F2),
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Column(
                      key: const Key('journey-math-lessons'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.subdirectory_arrow_right,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Bài học Toán',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Text(
                              '2 phần',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _pathStep(
                          1,
                          'Làm quen với số',
                          'Đếm số và nhận biết số lượng',
                          () => _openLesson(const CountingLessonScreen()),
                        ),
                        _pathStep(
                          2,
                          'Luyện cộng và trừ',
                          'Thực hành phép tính trong phạm vi 100',
                          () => _openLesson(const MathOpsLessonScreen()),
                          last: true,
                        ),
                        const SizedBox(height: 12),
                        _reviewPanel([
                          Text(
                            weak.isNotEmpty
                                ? 'Chủ đề cần cải thiện'
                                : suggestions.isNotEmpty
                                ? 'Ôn tập củng cố'
                                : 'Gợi ý ôn tập',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          if (suggestions.isEmpty) ...[
                            const Text(
                              'Bạn có thể ôn ngay bên dưới. Gợi ý theo kết quả sẽ xuất hiện sau ít nhất 3 câu mỗi chủ đề.',
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Ôn đếm số'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const CountingLessonScreen(),
                                ),
                              ),
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Ôn cộng và trừ'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const MathOpsLessonScreen(),
                                ),
                              ),
                            ),
                          ],
                          if (suggestions.isNotEmpty && weak.isEmpty)
                            const Text(
                              'Bạn đang làm tốt các chủ đề đã luyện. Ôn lại để ghi nhớ vững hơn.',
                            ),
                          for (final topic in suggestions)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(topic['topic'] as String),
                              subtitle: Text(
                                '${topic['correct']}/${topic['attempts']} câu đúng',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      topic['subject'] == 'math_counting'
                                      ? const CountingLessonScreen()
                                      : const MathOpsLessonScreen(),
                                ),
                              ),
                            ),
                        ]),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 4),
                  _subjectSection([
                    _progressSummary(
                      'Vốn từ đã thuộc',
                      '${_englishVocabulary?['count'] ?? 0}/${_englishVocabulary?['total'] ?? LearningProgressService.totalBasicVocabCount} từ',
                    ),
                    const SizedBox(height: 8),
                    _progressSummary(
                      'Mục tiêu hôm nay',
                      '${_englishProgress?['count'] ?? 0}/${_englishProgress?['target'] ?? LearningProgressService.dailyEnglishTarget} từ đúng',
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_englishProgress?['ratio'] as double?) ?? 0,
                      semanticsLabel: 'Tiến độ mục tiêu Tiếng Anh hôm nay',
                      color: const Color(0xFF253B86),
                      backgroundColor: AppColors.primaryLight,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    Column(
                      key: const Key('journey-english-lessons'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.subdirectory_arrow_right,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'Bài học Tiếng Anh',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Text(
                              '3 phần',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _pathStep(
                          1,
                          'Khám phá từ vựng',
                          'Chọn chủ đề và học tối đa 10 thẻ',
                          () => TopicSelectionSheet.show(context),
                        ),
                        _pathStep(
                          2,
                          'Nhìn hình, đoán tên',
                          'Làm trắc nghiệm sau lượt học thẻ',
                          () => _openLesson(const RandomFlashcardScreen()),
                        ),
                        _pathStep(
                          3,
                          'Mở rộng vốn từ',
                          'Luyện từ nâng cao, phiên âm và ví dụ',
                          () => _openLesson(const AdvancedFlashcardScreen()),
                          last: true,
                        ),
                        const SizedBox(height: 12),
                        _reviewPanel([
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  englishWeak.isNotEmpty
                                      ? 'Chủ đề Tiếng Anh cần cải thiện'
                                      : englishSuggestions.isNotEmpty
                                      ? 'Ôn tập Tiếng Anh củng cố'
                                      : 'Gợi ý học Tiếng Anh',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              if (englishSuggestions.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${englishSuggestions.length} chủ đề',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (englishSuggestions.isEmpty) ...[
                            const Text(
                              'Học thẻ và hoàn thành kiểm tra từ vựng. Gợi ý theo chủ đề xuất hiện sau ít nhất 3 từ đã kiểm tra.',
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Học từ vựng tiếng Anh'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RandomFlashcardScreen(),
                                ),
                              ),
                            ),
                          ] else
                            _buildEnglishTopicGrid(
                              topics: englishSuggestions,
                              topicNames: topicNames,
                              isWeak: englishWeak.isNotEmpty,
                            ),
                        ]),
                      ],
                    ),
                  ], english: true),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  ({IconData icon, Color bg}) _englishTopicVisual(String rawCategory) {
    switch (rawCategory.toLowerCase()) {
      case 'space':
        return (icon: Icons.rocket_launch_rounded, bg: const Color(0xFFE0E7FF));
      case 'animal':
        return (icon: Icons.pets_rounded, bg: const Color(0xFFFEF7E0));
      case 'fruits':
        return (icon: Icons.local_florist_rounded, bg: const Color(0xFFFCE7F3));
      case 'vegatable':
      case 'vegetable':
        return (icon: Icons.eco_rounded, bg: const Color(0xFFE0F7F4));
      case 'transportation':
        return (
          icon: Icons.directions_car_rounded,
          bg: const Color(0xFFE0E7FF),
        );
      case 'school':
        return (icon: Icons.school_rounded, bg: const Color(0xFFFFEDD5));
      case 'home':
        return (icon: Icons.home_rounded, bg: const Color(0xFFFEF7E0));
      case 'nature':
        return (icon: Icons.forest_rounded, bg: const Color(0xFFE0F7F4));
      case 'sea':
        return (icon: Icons.waves_rounded, bg: const Color(0xFFF3E8FF));
      case 'food':
        return (icon: Icons.restaurant_rounded, bg: const Color(0xFFFCE7F3));
      case 'toy':
        return (icon: Icons.toys_rounded, bg: const Color(0xFFFCE7F3));
      case 'clothing':
        return (icon: Icons.checkroom_rounded, bg: const Color(0xFFFFEDD5));
      default:
        return (icon: Icons.menu_book_rounded, bg: AppColors.primaryLight);
    }
  }

  Widget _buildEnglishTopicGrid({
    required List<Map<String, dynamic>> topics,
    required Map<String, String> topicNames,
    required bool isWeak,
  }) {
    Widget buildTile(Map<String, dynamic> topic) {
      final rawCategory = (topic['topic'] as String? ?? '').trim();
      final title = topicNames[rawCategory.toLowerCase()] ?? rawCategory;
      final correct = topic['correct'] as int? ?? 0;
      final attempts = topic['attempts'] as int? ?? 0;
      final visual = _englishTopicVisual(rawCategory);
      final countColor = isWeak
          ? const Color(0xFF5F1C00)
          : (attempts > 0 && correct >= attempts
                ? AppColors.primary
                : AppColors.textSecondary);

      return Semantics(
        button: true,
        label: 'Ôn $title, $correct trên $attempts từ đúng',
        child: Material(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RandomFlashcardScreen(
                  selectedCategory: rawCategory,
                  topicTitle: title,
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: visual.bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      visual.icon,
                      size: 18,
                      color: const Color(0xFF002D77),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$correct/$attempts từ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: countColor,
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
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final singleColumn =
            constraints.maxWidth < 260 ||
            MediaQuery.textScalerOf(context).scale(12) > 18;
        if (singleColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < topics.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                buildTile(topics[i]),
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < topics.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: buildTile(topics[i])),
                  const SizedBox(width: 8),
                  Expanded(
                    child: i + 1 < topics.length
                        ? buildTile(topics[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
