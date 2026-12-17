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
import 'scanned_documents_screen.dart';
import 'math_document_screen.dart';
import '../../../core/theme/app_theme.dart';

class LearningDashboardScreen extends StatefulWidget {
  const LearningDashboardScreen({super.key, this.embedded = false});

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
    int gamesCount = 0;
    double avgStars = 0;
    final dayCounts = List<int>.filled(7, 0);
    final now = DateTime.now();

    // Đếm tài liệu tạo trong 7 ngày gần nhất
    for (final d in docs) {
      final diff = DateTime(now.year, now.month, now.day)
          .difference(
            DateTime(d.createdAt.year, d.createdAt.month, d.createdAt.day),
          )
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
          final dt = DateTime.tryParse(
            s['completed_at']?.toString() ?? '',
          )?.toLocal();
          if (dt != null) {
            final diff = DateTime(
              now.year,
              now.month,
              now.day,
            ).difference(DateTime(dt.year, dt.month, dt.day)).inDays;
            if (diff >= 0 && diff < 7) {
              dayCounts[6 - diff] += 1;
            }
          }
        }
      } catch (e) {
        debugPrint('LearningDashboardScreen game_scores error: $e');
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Thống kê học tập',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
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
        const LearningGoalsCard(expandLessonsInitially: false),
        const SizedBox(height: 16),
        Material(
          color: AppColors.primaryLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.18)),
          ),
          child: ListTile(
            key: const Key('journey-due-review'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: const Icon(Icons.style_outlined, color: AppColors.primary),
            title: Text(
              _isLoading
                  ? 'Đang tải thẻ ôn tập…'
                  : _dueCards.isEmpty
                  ? 'Ôn tập tài liệu OCR'
                  : '${_dueCards.length} thẻ OCR cần ôn hôm nay',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _dueCards.isEmpty
                  ? 'Mở đề Toán hoặc ôn thẻ Tiếng Anh.'
                  : 'Ôn thẻ đến hạn từ nội dung tài liệu đã quét.',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _isLoading
                ? null
                : _dueCards.isNotEmpty
                ? _openDueReview
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ScannedDocumentsScreen(),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatistics() => _isLoading
      ? const Center(child: CircularProgressIndicator())
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildXpCard(),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                spacing: 12,
                runSpacing: 12,
                children:
                    [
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
                            value:
                                '$_gamesPlayed (${_avgStars.toStringAsFixed(1)}⭐)',
                          ),
                          _StatTile(
                            icon: Icons.local_fire_department_rounded,
                            color: const Color(0xFFDC2626),
                            label: 'Ngày điểm danh',
                            value: '$_checkinStreak ngày',
                          ),
                        ]
                        .map(
                          (tile) => SizedBox(
                            width:
                                constraints.maxWidth < 320 ||
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        18
                                ? constraints.maxWidth
                                : (constraints.maxWidth - 12) / 2,
                            child: tile,
                          ),
                        )
                        .toList(),
              ),
            ),
            const SizedBox(height: 18),
            _buildWeeklyChart(),
          ],
        );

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
              Expanded(
                child: Column(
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
          const Text(
            'Tài liệu đã quét và lượt chơi mỗi ngày',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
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

class LearningGoalsCard extends StatefulWidget {
  const LearningGoalsCard({super.key, this.expandLessonsInitially = true});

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
  int _request = 0;
  int _scheduleRequest = 0;
  StudySchedule? _schedule;

  Future<void> _loadSchedule() async {
    final request = ++_scheduleRequest;
    final schedule = await StudyScheduleService.instance.load();
    if (!mounted || request != _scheduleRequest) return;
    setState(() => _schedule = schedule);
  }

  Widget _scheduleControl() => Material(
    color: AppColors.primaryLight,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.18)),
    ),
    child: ListTile(
      key: const Key('study-plan-schedule'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.calendar_month_outlined,
          color: AppColors.primary,
        ),
      ),
      title: const Text(
        'Lịch học cá nhân',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
      subtitle: Text(
        _schedule == null
            ? 'Đang tải lịch học…'
            : _schedule!.enabled
            ? '${_schedule!.subject} lúc ${_schedule!.timeLabel}'
            : 'Chưa bật nhắc học',
        style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
      ),
      trailing: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(
          Icons.edit_outlined,
          size: 20,
          color: AppColors.primary,
        ),
      ),
      onTap: () => StudyScheduleSheet.show(context),
    ),
  );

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
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$step',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (!last)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(4, 0, 0, 12),
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: Text(
                detail,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.primary,
              ),
              onTap: onTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjectHeading(
    String title,
    IconData icon, {
    required VoidCallback onEdit,
    required Key editKey,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF002D77),
            ),
          ),
        ),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 112),
          child: Tooltip(
            message: 'Chỉnh sửa mục tiêu $title',
            child: TextButton(
              key: editKey,
              onPressed: onEdit,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.edit_outlined, size: 16),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text('Chỉnh sửa', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _progressSummary(String label, String value) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 8,
    runSpacing: 4,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
      ),
      Text(
        value,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    ],
  );

  Widget _subjectSection(List<Widget> children) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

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
        Row(
          children: [
            const Expanded(
              child: Text(
                'Kế hoạch & Tiến độ học tập',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF002D77),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Kho tài liệu học tập',
              style: IconButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const ScannedDocumentsScreen(),
                ),
              ),
              icon: const Icon(Icons.folder_open_outlined),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _scheduleControl(),
        const SizedBox(height: 12),
        Container(
          key: const Key('journey-today'),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '2 môn học',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('journey-continue'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  shape: const StadiumBorder(),
                ),
                onPressed: _progress == null || _englishProgress == null
                    ? null
                    : _chooseLesson,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Bắt đầu học hôm nay'),
              ),
            ],
          ),
        ),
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
                    _subjectHeading(
                      'Toán học',
                      Icons.calculate_outlined,
                      onEdit: _editGoal,
                      editKey: const Key('edit-math-goal'),
                    ),
                    const SizedBox(height: 12),
                    _progressSummary(
                      'Mục tiêu hôm nay',
                      '${_progress?['count'] ?? 0}/${_progress?['target'] ?? 20} câu đúng',
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_progress?['ratio'] as double?) ?? 0,
                      semanticsLabel: 'Tiến độ mục tiêu Toán hôm nay',
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryLight,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    ExpansionTile(
                      key: const Key('journey-math-lessons'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 8),
                      initiallyExpanded: widget.expandLessonsInitially,
                      title: const Text(
                        'Bài học Toán',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      children: [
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
                      ],
                    ),
                  ]),
                  const Divider(height: 8, color: AppColors.border),
                  _subjectSection([
                    _subjectHeading(
                      'Tiếng Anh',
                      Icons.translate_rounded,
                      onEdit: () => _editGoal(english: true),
                      editKey: const Key('edit-english-goal'),
                    ),
                    const SizedBox(height: 12),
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
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryLight,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(height: 8),
                    ExpansionTile(
                      key: const Key('journey-english-lessons'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 8),
                      initiallyExpanded: widget.expandLessonsInitially,
                      title: const Text(
                        'Bài học Tiếng Anh',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      children: [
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
                        Text(
                          englishWeak.isNotEmpty
                              ? 'Chủ đề Tiếng Anh cần cải thiện'
                              : englishSuggestions.isNotEmpty
                              ? 'Ôn tập Tiếng Anh củng cố'
                              : 'Gợi ý học Tiếng Anh',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                        ],
                        for (final topic in englishSuggestions)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Ôn ${topicNames[(topic['topic'] as String).toLowerCase()] ?? topic['topic']}',
                            ),
                            subtitle: Text(
                              '${topic['correct']}/${topic['attempts']} từ đúng',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RandomFlashcardScreen(
                                  selectedCategory: topic['topic'] as String,
                                  topicTitle:
                                      topicNames[(topic['topic'] as String)
                                          .toLowerCase()] ??
                                      topic['topic'] as String,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ],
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
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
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
