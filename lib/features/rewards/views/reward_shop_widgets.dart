import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/reward_shop_preview.dart';

class RewardUnlockNote extends StatelessWidget {
  const RewardUnlockNote({super.key, required this.days});
  final int days;
  @override
  Widget build(BuildContext context) => Text(
    'Mở khóa khi chuỗi điểm danh đạt ít nhất $days ngày.',
    style: const TextStyle(
      fontSize: 12,
      color: AppColors.primary,
      fontWeight: FontWeight.w600,
    ),
  );
}

({Color ink, Color background, IconData icon}) rewardVisual(
  RewardSymbol symbol,
) => switch (symbol) {
  RewardSymbol.math => (
    ink: const Color(0xFF92500B),
    background: const Color(0xFFFFF6DF),
    icon: Icons.calculate_rounded,
  ),
  RewardSymbol.vocabulary => (
    ink: const Color(0xFF284391),
    background: const Color(0xFFE8EDFF),
    icon: Icons.spellcheck_rounded,
  ),
  RewardSymbol.skip => (
    ink: const Color(0xFF087475),
    background: const Color(0xFFE0F6F3),
    icon: Icons.skip_next_rounded,
  ),
  RewardSymbol.trophy => (
    ink: const Color(0xFF7126A6),
    background: const Color(0xFFF3E8FF),
    icon: Icons.emoji_events_rounded,
  ),
  RewardSymbol.collection => (
    ink: const Color(0xFF92500B),
    background: const Color(0xFFFFEEDA),
    icon: Icons.auto_stories_rounded,
  ),
  RewardSymbol.streak => (
    ink: const Color(0xFFA91C59),
    background: const Color(0xFFFDE7F0),
    icon: Icons.workspace_premium_rounded,
  ),
  RewardSymbol.alphabet => (
    ink: const Color(0xFF284391),
    background: const Color(0xFFE8EDFF),
    icon: Icons.abc_rounded,
  ),
  RewardSymbol.star => (
    ink: const Color(0xFF92500B),
    background: const Color(0xFFFFF6DF),
    icon: Icons.auto_awesome_rounded,
  ),
};

/// A learning reward, consistently used at both store entry and store header.
class RewardShopIcon extends StatelessWidget {
  const RewardShopIcon({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.school_rounded,
            color: AppColors.primary,
            size: size * 0.64,
          ),
          Positioned(
            right: size * 0.1,
            bottom: size * 0.08,
            child: Icon(
              Icons.star_rounded,
              color: const Color(0xFFB86500),
              size: size * 0.32,
            ),
          ),
        ],
      ),
    ),
  );
}

class RewardTitleChip extends StatelessWidget {
  const RewardTitleChip({super.key, required this.offer});
  final RewardOffer offer;
  @override
  Widget build(BuildContext context) {
    final visual = rewardVisual(offer.symbol);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(visual.icon, color: visual.ink, size: 12),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              offer.name,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: visual.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
