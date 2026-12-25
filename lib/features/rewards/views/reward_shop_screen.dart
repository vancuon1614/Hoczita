import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/reward_shop_preview.dart';
import '../services/reward_shop_service.dart';
import 'reward_shop_widgets.dart';

/// Embedded in ProfileTab so the application's navigation remains available.
class RewardShopScreen extends StatefulWidget {
  const RewardShopScreen({
    super.key,
    required this.preview,
    required this.onClose,
    this.service,
  });
  final RewardShopPreview preview;
  final VoidCallback onClose;
  final RewardShopService? service;

  @override
  State<RewardShopScreen> createState() => _RewardShopScreenState();
}

class _RewardShopScreenState extends State<RewardShopScreen> {
  int _filter = 0;
  bool _confirming = false;
  bool _loading = true;
  bool _working = false;
  bool _failed = false;
  bool _isLocal = true;
  String? _loadedUserId;
  late final RewardShopService _service;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? RewardShopService.instance;
    _load();
  }

  void _apply(RewardShopState state) {
    if (!mounted || state.userId != _service.currentUserId) return;
    widget.preview.applyState(state);
    setState(() {
      _isLocal = state.isLocal;
      _loadedUserId = state.userId;
      _loading = false;
      _failed = false;
    });
  }

  Future<void> _load() async {
    try {
      _apply(await _service.load());
    } catch (_) {
      if (!mounted) return;
      widget.preview.applyState(
        RewardShopState(userId: _service.currentUserId),
      );
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _equip(RewardOffer offer) async {
    if (_working || _loading || _failed) return;
    if (_loadedUserId != _service.currentUserId) {
      _message('Tài khoản đã đổi. Hãy mở lại cửa hàng.');
      return;
    }
    setState(() => _working = true);
    try {
      final action = await _service.equip(offer.id);
      _apply(action.state);
      if (action.status != RewardActionStatus.success) {
        _message('Bạn chưa sở hữu danh hiệu này.');
      }
    } catch (error) {
      _message(
        error is RewardShopException
            ? error.message
            : 'Chưa thể trang bị danh hiệu. Hãy thử lại.',
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _redeem(RewardOffer offer) async {
    if (_confirming || _working || _loading || _failed) return;
    if (_loadedUserId != _service.currentUserId) {
      _message('Tài khoản đã đổi. Hãy mở lại cửa hàng.');
      return;
    }
    _confirming = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          offer.kind == RewardKind.title
              ? 'Quy đổi danh hiệu?'
              : 'Đổi gói gợi ý?',
        ),
        content: SingleChildScrollView(
          child: Text(
            '${offer.name}\n\nDùng ${offer.price} điểm quy đổi. XP và điểm bảng xếp hạng được giữ nguyên.'
            '${offer.kind == RewardKind.hint ? '\nGói được lưu trong kho; sử dụng trong trò chơi sẽ được bổ sung sau.' : ''}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm-reward'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận đổi'),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!mounted || confirmed != true) return;
    if (_loadedUserId != _service.currentUserId) {
      _message('Tài khoản đã đổi. Hãy mở lại cửa hàng.');
      return;
    }
    setState(() => _working = true);
    try {
      final result = await _service.redeem(
        offer.id,
        idempotencyKey: _service.newRedemptionKey(),
      );
      _apply(result.state);
      _message(switch (result.status) {
        RewardActionStatus.success ||
        RewardActionStatus.duplicate => 'Đã đổi ${offer.name}',
        RewardActionStatus.insufficientPoints => 'Chưa đủ điểm quy đổi.',
        RewardActionStatus.locked =>
          'Danh hiệu này cần chuỗi điểm danh ít nhất ${offer.minimumStreak} ngày.',
        RewardActionStatus.alreadyOwned => 'Bạn đã sở hữu danh hiệu này.',
        _ => 'Vật phẩm chưa thể quy đổi. Hãy tải lại cửa hàng.',
      });
    } catch (error) {
      _message(
        error is RewardShopException
            ? error.message
            : 'Chưa hoàn tất giao dịch. Hãy thử lại sau.',
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.preview,
    builder: (context, _) => Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.primary),
        leading: IconButton(
          tooltip: 'Quay lại hồ sơ',
          onPressed: widget.onClose,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 0,
        title: const Text(
          'Cửa hàng quy đổi',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const RewardShopIcon(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Điểm quy đổi',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              _loading
                                  ? 'Đang tải...'
                                  : '${widget.preview.balance} điểm',
                              key: const Key('reward-balance'),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _failed
                              ? 'Chưa tải được ví. Hãy kết nối lại và mở lại cửa hàng.'
                              : _isLocal
                              ? 'Ví trên thiết bị · Tách biệt với ví trực tuyến.\nĐiểm và vật phẩm được lưu trên thiết bị, không chuyển lên máy chủ.'
                              : 'Ví điểm quy đổi · Tách biệt với XP và điểm bảng xếp hạng.\nGói gợi ý được lưu trong kho; sử dụng trong trò chơi sẽ được bổ sung sau.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.preview.activeTitle case final title?) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Danh hiệu đang dùng',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: RewardTitleChip(offer: title),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EDF7),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      for (var index = 0; index < 3; index++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: TextButton(
                              key: Key('reward-filter-$index'),
                              onPressed: () => setState(() => _filter = index),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 10,
                                ),
                                backgroundColor: _filter == index
                                    ? AppColors.primary
                                    : Colors.transparent,
                                foregroundColor: _filter == index
                                    ? Colors.white
                                    : AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                [
                                  'Tất cả',
                                  'Đổi gợi ý',
                                  'Quy đổi danh hiệu',
                                ][index],
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_filter != 2)
                  ..._section(
                    RewardKind.hint,
                    'Đổi gợi ý',
                    Icons.lightbulb_rounded,
                  ),
                if (_filter != 1)
                  ..._section(
                    RewardKind.title,
                    'Quy đổi danh hiệu',
                    Icons.workspace_premium_rounded,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _section(RewardKind kind, String title, IconData icon) {
    final offers = widget.preview.offers
        .where((offer) => offer.kind == kind)
        .toList();
    return [
      const SizedBox(height: 20),
      Row(
        children: [
          Icon(
            icon,
            color: kind == RewardKind.hint
                ? const Color(0xFFB86500)
                : AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          Text(
            '${offers.length} ${kind == RewardKind.hint ? 'gói' : 'danh hiệu'}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      for (final offer in offers) ...[
        _offerCard(offer),
        const SizedBox(height: 10),
      ],
    ];
  }

  Widget _offerCard(RewardOffer offer) {
    final visual = rewardVisual(offer.symbol);
    final owned = widget.preview.ownedCount(offer.id);
    final titleOwned = offer.kind == RewardKind.title && owned > 0;
    final active = widget.preview.activeTitle?.id == offer.id;
    final affordable = widget.preview.balance >= offer.price;
    final locked =
        !titleOwned && widget.preview.currentStreak < offer.minimumStreak;
    final label = titleOwned
        ? (active ? 'Đang dùng' : 'Dùng')
        : locked
        ? 'Cần ${offer.minimumStreak} ngày'
        : affordable
        ? (offer.kind == RewardKind.hint ? 'Đổi gói' : 'Quy đổi')
        : 'Chưa đủ điểm';
    final action = OutlinedButton(
      key: Key('redeem-${offer.id}'),
      onPressed:
          _loading ||
              _working ||
              _failed ||
              active ||
              locked ||
              (!titleOwned && !affordable)
          ? null
          : () {
              if (titleOwned) {
                _equip(offer);
              } else {
                _redeem(offer);
              }
            },
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(80, 48),
        maximumSize: const Size(110, double.infinity),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        backgroundColor: offer.kind == RewardKind.hint && affordable
            ? AppColors.primary
            : AppColors.primaryLight,
        foregroundColor: offer.kind == RewardKind.hint
            ? Colors.white
            : AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.15;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: visual.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(visual.icon, color: visual.ink, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          offer.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          offer.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF52627A),
                          ),
                        ),
                        if (offer.minimumStreak > 0) ...[
                          const SizedBox(height: 4),
                          RewardUnlockNote(days: offer.minimumStreak),
                        ],
                        if (owned > 0 && offer.kind == RewardKind.hint) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Đang có $owned lượt',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!stacked) ...[const SizedBox(width: 8), action],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    titleOwned
                        ? Icons.check_circle_outline_rounded
                        : Icons.star_rounded,
                    size: 16,
                    color: visual.ink,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      titleOwned ? 'Đã sở hữu' : '${offer.price} điểm',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: visual.ink,
                      ),
                    ),
                  ),
                  if (stacked) action,
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
