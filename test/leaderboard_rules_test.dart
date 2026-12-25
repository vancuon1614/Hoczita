import 'package:hoczita_app/features/game/views/common/mini_game_leaderboard_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/core/services/supabase_service.dart';
import 'package:hoczita_app/features/profile/views/profile_tab.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/utils/leaderboard_rules.dart';

Map<String, dynamic> row(
  String game,
  int score, {
  String id = 'a',
  String date = '2026-12-22',
}) => {
  'game_name': game,
  'score': score,
  'profile_id': id,
  'completed_at': date,
  'profiles': {'username': 'Same name'},
};
void main() {
  testWidgets('result board exposes modes only for mode games', (tester) async {
    GoogleFonts.config.allowRuntimeFetching=false;
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    for (final game in ['sudoku_hard','picture_guess']) {
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:MiniGameLeaderboardSheet(
        key:ValueKey(game),gameName:game,gameTitle:game,
        initialLeaderboard:const [{'username':'Người chơi','total_score':80}],
      ))));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('result-leaderboard-mode')),game == 'sudoku_hard' ? findsOneWidget : findsNothing);
      expect(tester.takeException(),isNull);
    }
  });

  testWidgets('mode filter appears only for games with selectable modes', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    SupabaseService.instance.enableOfflineDemoMode();
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ProfileTab())),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    final game = find.byKey(const Key('leaderboard-game-filter'));
    await tester.ensureVisible(game);
    await tester.tap(game);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sudoku'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Sudoku').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sudoku').last);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khó').last);
    await tester.pumpAndSettle();
    await tester.tap(game);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Đếm Số Nhanh'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Đếm Số Nhanh').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đếm Số Nhanh').last);
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('result banner retains the personal record after a lower replay',() async {
    final db=SupabaseService.instance;
    db.enableOfflineDemoMode();
    await db.saveScore(gameName:'sudoku_hard',stars:3,score:987);
    await db.saveScore(gameName:'sudoku_hard',stars:1,score:50);
    await db.saveScore(gameName:'sudoku_easy',stars:3,score:999);
    final rank=await db.getGameRankInfo(gameName:'sudoku_hard',currentScore:50);
    expect(rank['score'],987);
    final filtered=await db.getFilteredLeaderboard(gameName:'sudoku',mode:'hard');
    final mine=filtered.firstWhere((row)=>(row['username'] as String).contains('(Bạn)'));
    expect(mine['total_score'],987);
  });

  final rows = [
    row('sudoku_easy', 40),
    row('sudoku_easy', 60),
    row('sudoku_hard', 100),
    row('sudoku_hard', 100),
    row('flashcard_speed', 25),
    row('flashcard_speed', 30),
    row('sudoku_hard', 80, id: 'b'),
  ];
  test('game board uses maximum, never sums repeated attempts', () {
    final ranked = LeaderboardRules.bestScores(rows, game: 'sudoku');
    expect(ranked.map((r) => r['total_score']), [100, 80]);
    expect(
      ranked.length,
      2,
      reason: 'Two distinct accounts can share a display name.',
    );
  });
  test('mode board excludes other modes and old mode-free scores', () {
    final ranked = LeaderboardRules.bestScores(
      [...rows, row('M05', 999)],
      game: 'sudoku',
      mode: 'easy',
    );
    expect(ranked.single['total_score'], 60);
    expect(LeaderboardRules.matches('sudoku_hard', 'sudoku_easy'), isFalse);
    expect(
      LeaderboardRules.matches('M05 - 2', 'sudoku', mode: 'medium'),
      isTrue,
    );
  });
  test('overall sums each game record once across all modes', () {
    final ranked = LeaderboardRules.bestScores(rows);
    expect(ranked.first['total_score'], 130);
    expect(ranked.last['total_score'], 80);
  });
  test('month and year use only scores in the selected period', () {
    final dated = [
      row('sudoku_easy', 900, date: '2025-12-01'),
      row('sudoku_easy', 700, date: '2026-11-01'),
      row('sudoku_easy', 60),
    ];
    expect(
      LeaderboardRules.bestScores(
        dated,
        game: 'sudoku',
        timePeriod: 'month',
        now: DateTime(2026, 12, 22),
      ).single['total_score'],
      60,
    );
    expect(
      LeaderboardRules.bestScores(
        dated,
        game: 'sudoku',
        timePeriod: 'year',
        now: DateTime(2026, 12, 22),
      ).single['total_score'],
      700,
    );
  });
  test('separate games sharing M02 never mix', () {
    expect(
      LeaderboardRules.bestScores([
        row('math_ops', 20),
        row('multiplication_table_easy', 48),
        row('math_bubbles', 36),
      ], game: 'math_ops').single['total_score'],
      20,
    );
    expect(
      LeaderboardRules.bestScores([
        row('math_ops', 20),
        row('multiplication_table_easy', 48),
        row('math_bubbles', 36),
      ]).single['total_score'],
      104,
    );
  });
}
