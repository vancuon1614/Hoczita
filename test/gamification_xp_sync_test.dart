import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hoczita_app/core/services/game_score_sync_service.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/core/services/xp_service.dart';
import 'package:hoczita_app/features/profile/views/profile_tab.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    GameScoreSyncService.instance.resetXpDedupeForTest();
    await XpService.instance.loadXp();
  });

  group('T-09 Gamification XP Sync (ADR-06)', () {
    test('xpRewardForStars maps 0/1/2/3 stars to 0/10/15/25 XP', () {
      expect(GameScoreSyncService.xpRewardForStars(0), 0);
      expect(GameScoreSyncService.xpRewardForStars(1), 10);
      expect(GameScoreSyncService.xpRewardForStars(2), 15);
      expect(GameScoreSyncService.xpRewardForStars(3), 25);
    });

    test('saveScoreParallel grants XP by stars, levels up, and deduplicates rapid repeat', () async {
      expect(XpService.instance.notifier.value.xp, 0);
      expect(XpService.instance.notifier.value.level, 1);

      // 0 stars -> +0 XP
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'picture_guess',
        score: 8,
        stars: 0,
      );
      expect(XpService.instance.notifier.value.xp, 0);

      // 1 star -> +10 XP
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'picture_guess',
        score: 20,
        stars: 1,
      );
      expect(XpService.instance.notifier.value.xp, 10);

      // Exact duplicate call within 2s -> deduped (still 10 XP)
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'picture_guess',
        score: 20,
        stars: 1,
      );
      expect(XpService.instance.notifier.value.xp, 10);

      // 2 stars -> +15 XP (total 25)
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'word_scramble',
        score: 35,
        stars: 2,
      );
      expect(XpService.instance.notifier.value.xp, 25);

      // 3 stars -> +25 XP (total 50)
      await GameScoreSyncService.instance.saveScoreParallel(
        gameCodeOrName: 'math_ops',
        score: 48,
        stars: 3,
      );
      expect(XpService.instance.notifier.value.xp, 50);

      // Add 60 XP more -> 110 XP -> Level 2
      await XpService.instance.addXp(60, reason: 'lesson_counting');
      expect(XpService.instance.notifier.value.xp, 110);
      expect(XpService.instance.notifier.value.level, 2);
    });

    testWidgets('ProfileTab reactively displays Level and XP bar from XpService.notifier', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: ProfileTab()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('profile-level-badge')), findsOneWidget);
      expect(find.text('Lv.1'), findsOneWidget);
      expect(find.text('0/100 XP'), findsOneWidget);
      expect(find.byKey(const Key('profile-xp-progress')), findsOneWidget);

      await XpService.instance.addXp(125, reason: 'test_sync');
      await tester.pump();

      expect(find.text('Lv.2'), findsOneWidget);
      expect(find.text('25/100 XP'), findsOneWidget);
    });
  });
}
