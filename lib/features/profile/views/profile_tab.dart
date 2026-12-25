import '../../../core/utils/leaderboard_rules.dart';
import '../../../core/widgets/app_heading.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/utils/avatar_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/services/xp_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'profile_detail_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../rewards/models/reward_shop_preview.dart';
import '../../rewards/views/reward_shop_screen.dart';
import '../../rewards/views/reward_shop_widgets.dart';

class ProfileTab extends ConsumerStatefulWidget {
  const ProfileTab({super.key});

  @override
  ConsumerState<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<ProfileTab> {
  final SupabaseService _db = SupabaseService.instance;
  late Future<List<Map<String, dynamic>>> _leaderboardFuture;
  late Future<int> _totalScoreFuture;
  String? _avatarPath;

  String? _selectedGameFilter;
  String? _selectedModeFilter;
  String _selectedTimeFilter =
      'month'; // default matches the monthly leaderboard
  bool _showFullLeaderboard = false;

  // Local caching variables
  String? _cachedName;
  String? _cachedAvatar;
  int? _cachedPoint;
  RewardShopPreview? _rewardShopPreview;
  bool _showRewardShop = false;
  bool _openingRewardShop = false;

  @override
  void dispose() {
    _rewardShopPreview?.dispose();
    super.dispose();
  }

  Future<void> _openRewardShop() async {
    if (_openingRewardShop) return;
    _openingRewardShop = true;
    final account = ref.read(authProvider).email;
    try {
      final points = await _totalScoreFuture;
      if (!mounted || ref.read(authProvider).email != account) return;
      setState(() {
        _rewardShopPreview ??= RewardShopPreview(initialBalance: points);
        _showRewardShop = true;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa tải được số dư. Bạn thử lại nhé.'),
          ),
        );
      }
    } finally {
      _openingRewardShop = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    _loadCachedUserData();
    XpService.instance.loadXp();
    ref.read(authProvider.notifier).refreshProfileName();
    setState(() {
      _leaderboardFuture = _db.getFilteredLeaderboard(
        gameName: _selectedGameFilter,
        mode: _selectedModeFilter,
        timePeriod: _selectedTimeFilter,
      );
      _totalScoreFuture = _db.getTotalScore().then((score) {
        // Sync point back to cache
        final email = ref.read(authProvider).email?.trim().toLowerCase() ?? '';
        if (email.isNotEmpty) {
          SharedPreferences.getInstance().then((prefs) {
            prefs.setInt('cached_user_point_$email', score);
          });
          setState(() {
            _cachedPoint = score;
          });
        }
        return score;
      });
    });
    _loadAvatarPath();
  }

  void _updateLeaderboard() {
    setState(() {
      _leaderboardFuture = _db.getFilteredLeaderboard(
        gameName: _selectedGameFilter,
        mode: _selectedModeFilter,
        timePeriod: _selectedTimeFilter,
      );
    });
  }

  Future<void> _loadCachedUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = ref.read(authProvider).email?.trim().toLowerCase() ?? '';
      if (email.isNotEmpty) {
        setState(() {
          _cachedName = prefs.getString('cached_user_name_$email');
          _cachedAvatar = prefs.getString('cached_user_avatar_$email');
          _cachedPoint = prefs.getInt('cached_user_point_$email');
        });
      }
    } catch (e) {
      debugPrint('Error loading cached user data: $e');
    }
  }

  Future<void> _loadAvatarPath() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = ref.read(authProvider).email?.trim().toLowerCase();
      String? avatarPath;
      if (email != null && email.isNotEmpty) {
        avatarPath = prefs.getString('profile_avatar_path_$email');
      }

      // Fallback: lấy avatar_url từ Supabase profiles nếu local chưa có
      if (avatarPath == null || avatarPath.isEmpty) {
        try {
          final supabaseService = SupabaseService.instance;
          if (supabaseService.hasSession) {
            final userId = supabaseService.client.auth.currentUser?.id;
            if (userId != null) {
              final row = await supabaseService.client
                  .from('profiles')
                  .select('avatar_url')
                  .eq('id', userId)
                  .maybeSingle();
              final url = row?['avatar_url']?.toString();
              if (url != null && url.isNotEmpty) {
                avatarPath = url;
                // Cache lại cho lần sau
                if (email != null && email.isNotEmpty) {
                  await prefs.setString('profile_avatar_path_$email', url);
                }
              }
            }
          }
        } catch (e) {
          debugPrint('Error fetching avatar from Supabase: $e');
        }
      }

      setState(() {
        _avatarPath = avatarPath;
      });
    } catch (e) {
      debugPrint('Error loading avatar path: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen(authProvider, (previous, next) {
      if (previous?.email != next.email) {
        _rewardShopPreview?.dispose();
        _rewardShopPreview = null;
        _showRewardShop = false;
        _refreshData();
      }
    });

    final username = authState.username ?? 'Học sinh';
    final email = authState.email ?? 'guest@hoczita.edu.vn';

    if (_showRewardShop && _rewardShopPreview != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) setState(() => _showRewardShop = false);
        },
        child: RewardShopScreen(
          preview: _rewardShopPreview!,
          onClose: () => setState(() => _showRewardShop = false),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshData();
                await Future.wait([_leaderboardFuture, _totalScoreFuture]);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppHeading(
                          'Hồ sơ của bạn',
                          style: GoogleFonts.baloo2(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openProfileDetails,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.border),
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(
                          Icons.manage_accounts_outlined,
                          size: 16,
                        ),
                        label: const Text('Chi tiết'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildUserCard(username),
                  const SizedBox(height: 12),
                  _buildRewardShopEntry(),
                  const SizedBox(height: 12),

                  // Filter Dropdowns Row
                  Row(
                    children: [
                      // Game Filter
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String?>(
                              key: const Key('leaderboard-game-filter'),
                              value: _selectedGameFilter,
                              hint: Text(
                                'Tất cả trò chơi',
                                style: GoogleFonts.baloo2(fontSize: 12),
                              ),
                              isExpanded: true,
                              style: GoogleFonts.baloo2(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              items: const [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('Tất cả trò chơi'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'multiplication_table',
                                  child: Text('Bảng Cửu Chương'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'flashcard_speed',
                                  child: Text('Flashcard Speed Run'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'memory_match',
                                  child: Text('Memory Match'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'picture_guess',
                                  child: Text('Picture Guess'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'counting',
                                  child: Text('Đếm Số Nhanh'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'math_ops',
                                  child: Text('Thêm Bớt Vui Nhộn'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'comparison',
                                  child: Text('So Sánh Trái Phải'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'math_crossword',
                                  child: Text('Ô Chữ Toán Học'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'english_crossword',
                                  child: Text('Ô Chữ Tiếng Anh'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'word_scramble',
                                  child: Text('Word Scramble'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'magic_words',
                                  child: Text('Magic Words'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'magic_number_path',
                                  child: Text('Magic Number Path'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'math_bubbles',
                                  child: Text('Bong bóng Toán học'),
                                ),
                                DropdownMenuItem<String?>(
                                  value: 'sudoku',
                                  child: Text('Sudoku'),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedGameFilter = val;
                                  _selectedModeFilter = null;
                                  _updateLeaderboard();
                                });
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Time Filter
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedTimeFilter,
                              isExpanded: true,
                              style: GoogleFonts.baloo2(
                                color: AppColors.textPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              items: const [
                                DropdownMenuItem<String>(
                                  value: 'all',
                                  child: Text('Tất cả thời gian'),
                                ),
                                DropdownMenuItem<String>(
                                  value: 'month',
                                  child: Text('Tháng này'),
                                ),
                                DropdownMenuItem<String>(
                                  value: 'year',
                                  child: Text('Năm nay'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedTimeFilter = val;
                                    _updateLeaderboard();
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (LeaderboardRules.modeGames.contains(
                    _selectedGameFilter,
                  )) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey('leaderboard-mode-$_selectedGameFilter'),
                      initialValue: _selectedModeFilter ?? 'all',
                      decoration: const InputDecoration(
                        labelText: 'Chế độ',
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'all',
                          child: Text('Tất cả chế độ'),
                        ),
                        ...LeaderboardRules.modes.entries.map(
                          (mode) => DropdownMenuItem(
                            value: mode.key,
                            child: Text(mode.value),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        _selectedModeFilter = value == 'all' ? null : value;
                        _updateLeaderboard();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _leaderboardFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final list = snapshot.data ?? <Map<String, dynamic>>[];
                      return _buildPodiumLeaderboard(list, username, email);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openProfileDetails() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => const ProfileDetailScreen()),
    );
    if (mounted && ref.read(authProvider).status == AuthStatus.authenticated) {
      _refreshData();
    }
  }

  String _getInitials(String name) {
    final clean = name.replaceAll('(Bạn)', '').replaceAll('(ban)', '').trim();
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      final f = parts.first.isNotEmpty ? parts.first[0] : '';
      final l = parts.last.isNotEmpty ? parts.last[0] : '';
      return (f + l).toUpperCase();
    }
    return clean.substring(0, min(2, clean.length)).toUpperCase();
  }

  Widget _buildPodiumLeaderboard(
    List<Map<String, dynamic>> list,
    String currentUsername,
    String currentEmail,
  ) {
    final rank1 = list.isNotEmpty ? list[0] : null;
    final rank2 = list.length > 1 ? list[1] : null;
    final rank3 = list.length > 2 ? list[2] : null;

    // Tìm thứ hạng và điểm của người dùng hiện tại dựa trên dữ liệu thật
    int? myRank;
    int? myScore;
    final myCleanName = currentUsername.trim().toLowerCase();
    final myCleanEmail = currentEmail.trim().toLowerCase();
    final emailPrefix = myCleanEmail.contains('@')
        ? myCleanEmail.split('@')[0]
        : '';

    for (int i = 0; i < list.length; i++) {
      final u = (list[i]['username'] as String? ?? '').trim().toLowerCase();
      if (u.isNotEmpty &&
          (u == myCleanName ||
              u == '$myCleanName (bạn)' ||
              u.contains('(bạn)') ||
              (emailPrefix.isNotEmpty && u == emailPrefix))) {
        myRank = i + 1;
        myScore = list[i]['total_score'] as int? ?? 0;
        break;
      }
    }

    final thirdScore = rank3 != null ? (rank3['total_score'] as int? ?? 0) : 0;
    final currentUserScore = myScore ?? (_cachedPoint ?? 0);
    final pointsNeededToTop3 = max(1, thirdScore - currentUserScore + 1);

    String rankStatusText;
    if (myRank == 1) {
      rankStatusText = 'Bạn đang dẫn đầu!';
    } else if (myRank == 2 || myRank == 3) {
      rankStatusText = 'Bạn đang trong Top 3!';
    } else if (rank3 != null) {
      rankStatusText = 'Cần +$pointsNeededToTop3 điểm để vào Top 3';
    } else {
      rankStatusText = 'Tham gia chơi để ghi tên vào Top 3';
    }

    final periodTitle = _selectedTimeFilter == 'month'
        ? 'Bảng Xếp Hạng Tháng'
        : (_selectedTimeFilter == 'year'
              ? 'Bảng Xếp Hạng Năm'
              : 'Bảng Xếp Hạng Tổng Hợp');

    const thirdAvatarSize = 36.0;
    const secondAvatarSize = thirdAvatarSize * 1.05;
    const firstAvatarSize = secondAvatarSize * 1.449;
    final secondPodiumHeight =
        60 * MediaQuery.textScalerOf(context).scale(12) / 12;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                color: AppColors.accent,
                size: 17,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  periodTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.baloo2(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.emoji_events_rounded,
                color: AppColors.accent,
                size: 17,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildPodiumColumn(
                rank: 2,
                player: rank2,
                isMe: myRank == 2,
                avatarSize: secondAvatarSize,
                title: 'SILVER',
                podiumColor: AppColors.background,
                ringColor: const Color(0xFFC3C6D5),
                scoreColor: AppColors.primaryLight,
                blockHeight: secondPodiumHeight,
              ),
              const SizedBox(width: 4),
              _buildPodiumColumn(
                rank: 1,
                player: rank1,
                isMe: myRank == 1,
                avatarSize: firstAvatarSize,
                title: 'WINNER',
                podiumColor: const Color(0xFFF59E0B),
                ringColor: const Color(0xFFF59E0B),
                scoreColor: const Color(0xFFFEF7E0),
                blockHeight: secondPodiumHeight * 1.449,
              ),
              const SizedBox(width: 4),
              _buildPodiumColumn(
                rank: 3,
                player: rank3,
                isMe: myRank == 3,
                avatarSize: thirdAvatarSize,
                title: 'BRONZE',
                podiumColor: const Color(0xFFFFDBCF),
                ringColor: const Color(0xFF965138),
                scoreColor: AppColors.background,
                blockHeight: secondPodiumHeight - 8,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'Thứ hạng của bạn: ',
                    children: [
                      TextSpan(
                        text: myRank != null ? '#$myRank' : '—',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  rankStatusText,
                  style: GoogleFonts.baloo2(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),

          // Danh sách mở rộng cho các thứ hạng tiếp theo (Hạng 4 đến 10) nếu có
          if (list.length > 3) ...[
            if (!_showFullLeaderboard) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showFullLeaderboard = true;
                    });
                  },
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Xem thêm hạng 4 - ${min(10, list.length)}',
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
            if (_showFullLeaderboard) ...[
              const Divider(height: 16, color: Color(0xFFF1F5F9)),
              ...List.generate(min(10, list.length) - 3, (idx) {
                final itemIndex = idx + 3;
                final entry = list[itemIndex];
                final r = itemIndex + 1;
                final name = entry['username'] as String? ?? 'Ẩn danh';
                final s = entry['total_score'] as int? ?? 0;
                final isMe = r == myRank;

                String? itemAvatar =
                    entry['avatar_url'] as String? ??
                    entry['avatar'] as String?;
                if ((itemAvatar == null || itemAvatar.isEmpty) && isMe) {
                  final activeAvatar = _cachedAvatar ?? _avatarPath ?? '';
                  if (activeAvatar.isNotEmpty) {
                    itemAvatar = activeAvatar;
                  }
                }
                final ImageProvider? itemAvatarImage = resolveAvatarImage(
                  itemAvatar,
                );

                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isMe ? const Color(0xFFEFF6FF) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isMe
                        ? Border.all(color: const Color(0xFFBFDBFE))
                        : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isMe
                              ? AppColors.primary
                              : const Color(0xFFE2E8F0),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$r',
                          style: GoogleFonts.baloo2(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isMe
                                ? Colors.white
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Avatar nhỏ người chơi
                      ClipOval(
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: itemAvatarImage != null
                              ? Image(
                                  image: itemAvatarImage,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        color: const Color(0xFFE2E8F0),
                                        alignment: Alignment.center,
                                        child: Text(
                                          _getInitials(name),
                                          style: GoogleFonts.baloo2(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                )
                              : Container(
                                  color: const Color(0xFFE2E8F0),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _getInitials(name),
                                    style: GoogleFonts.baloo2(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name + (isMe ? ' (Bạn)' : ''),
                              style: GoogleFonts.baloo2(
                                fontSize: 13,
                                fontWeight: isMe
                                    ? FontWeight.bold
                                    : FontWeight.w600,
                                color: isMe
                                    ? AppColors.primary
                                    : const Color(0xFF334155),
                              ),
                            ),
                            if (isMe && _rewardShopPreview?.activeTitle != null)
                              RewardTitleChip(
                                offer: _rewardShopPreview!.activeTitle!,
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '$s điểm',
                        style: GoogleFonts.baloo2(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: isMe
                              ? AppColors.primary
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _showFullLeaderboard = false;
                    });
                  },
                  icon: const Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    'Thu gọn bảng xếp hạng',
                    style: GoogleFonts.baloo2(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildPodiumColumn({
    required int rank,
    required Map<String, dynamic>? player,
    required bool isMe,
    required double avatarSize,
    required String title,
    required Color podiumColor,
    required Color ringColor,
    required Color scoreColor,
    required double blockHeight,
  }) {
    final name = player == null
        ? '—'
        : player['username'] as String? ?? 'Ẩn danh';
    final score = player?['total_score'] as int? ?? 0;
    String? path =
        player?['avatar_url'] as String? ?? player?['avatar'] as String?;
    if ((path == null || path.isEmpty) && isMe) {
      path = _cachedAvatar ?? _avatarPath;
    }
    final avatar = resolveAvatarImage(path);
    final labelStyle = GoogleFonts.baloo2(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );

    return Expanded(
      child: Column(
        children: [
          if (rank == 1 && player != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.accent,
                size: 18,
              ),
            ),
          Container(
            width: avatarSize,
            height: avatarSize,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: rank == 3 ? podiumColor : scoreColor,
            ),
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ringColor, width: 2),
            ),
            child: CircleAvatar(
              backgroundColor: Colors.transparent,
              foregroundImage: avatar,
              onForegroundImageError: avatar == null ? null : (_, _) {},
              child: Text(
                player == null ? '—' : _getInitials(name),
                style: labelStyle,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (isMe && _rewardShopPreview?.activeTitle != null) ...[
            RewardTitleChip(offer: _rewardShopPreview!.activeTitle!),
            const SizedBox(height: 4),
          ],
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: labelStyle,
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: scoreColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              player == null ? '—' : '$score điểm',
              textAlign: TextAlign.center,
              style: labelStyle.copyWith(
                color: rank == 2 ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            height: blockHeight,
            decoration: BoxDecoration(
              color: podiumColor,
              border: rank == 2 ? Border.all(color: AppColors.border) : null,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$rank',
                  style: labelStyle.copyWith(
                    fontSize: rank == 1 ? 18 : 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(title, textAlign: TextAlign.center, style: labelStyle),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRewardShopEntry() => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: const Key('open-reward-shop'),
      onTap: _openRewardShop,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const RewardShopIcon(),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cửa hàng quy đổi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  FutureBuilder<int>(
                    future: _totalScoreFuture,
                    builder: (context, snapshot) => Text(
                      '${_rewardShopPreview?.balance ?? snapshot.data ?? _cachedPoint ?? 0} điểm · Xem thử',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92500B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Đổi gợi ý học tập và khám phá danh hiệu nổi bật',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildUserCard(String username) {
    final String displayName =
        (username.trim().isNotEmpty && username != 'Học sinh')
        ? username
        : (_cachedName ?? username);
    final String activeAvatar = _cachedAvatar ?? _avatarPath ?? '';
    final ImageProvider? avatarImage = resolveAvatarImage(activeAvatar);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.8),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              backgroundColor: AppColors.primaryLight,
              foregroundImage: avatarImage,
              onForegroundImageError: avatarImage == null ? null : (_, _) {},
              child: const Icon(
                Icons.person_rounded,
                size: 32,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // User details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      displayName,
                      style: GoogleFonts.baloo2(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (_rewardShopPreview?.activeTitle case final title?)
                      RewardTitleChip(offer: title),
                  ],
                ),
                const SizedBox(height: 6),
                // Score info
                ValueListenableBuilder<XpState>(
                  valueListenable: XpService.instance.notifier,
                  builder: (context, xpState, _) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                key: const Key('profile-level-badge'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Lv.${xpState.level}',
                                  style: GoogleFonts.baloo2(
                                    color: const Color(0xFF002D77),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${xpState.xpInCurrentLevel}/${xpState.xpForNextLevel} XP',
                                  key: const Key('profile-xp-label'),
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.baloo2(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              key: const Key('profile-xp-progress'),
                              value: xpState.progress.clamp(0.0, 1.0),
                              semanticsLabel:
                                  'Tiến độ kinh nghiệm cấp ${xpState.level}, ${xpState.xpInCurrentLevel} trên ${xpState.xpForNextLevel} XP',
                              minHeight: 6,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.25,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                FutureBuilder<int>(
                  future: _totalScoreFuture,
                  builder: (context, snapshot) {
                    final points = snapshot.hasData
                        ? snapshot.data!
                        : (_cachedPoint ?? 0);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.stars_rounded,
                            color: AppColors.accent,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '$points điểm tích lũy',
                              style: GoogleFonts.baloo2(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
