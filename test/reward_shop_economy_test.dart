import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hoczita_app/features/rewards/models/reward_shop_preview.dart';
import 'package:hoczita_app/features/rewards/services/reward_shop_service.dart';

class _Remote extends RewardShopRemote {
  RewardShopState state = RewardShopState(
    userId: 'a',
    balance: 500,
    isLocal: false,
  );
  Object? loadError;
  Future<RewardShopAction> Function(String offer, String key)? onRedeem;
  final keys = <String>[];
  int loads = 0;
  int equips = 0;
  @override
  Future<RewardShopState> load(String userId) async {
    loads++;
    if (loadError case final error?) throw error;
    return state;
  }

  @override
  Future<RewardShopAction> redeem(
    String userId,
    String offerId,
    String key,
  ) async {
    keys.add(key);
    return onRedeem == null
        ? RewardShopAction(RewardActionStatus.success, state)
        : onRedeem!(offerId, key);
  }

  @override
  Future<RewardShopAction> equip(String userId, String offerId) async {
    equips++;
    return RewardShopAction(RewardActionStatus.success, state);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String user;
  late DateTime now;
  late Set<DateTime> dates;
  RewardShopService service({bool online = false, RewardShopRemote? remote}) =>
      RewardShopService(
        userIdProvider: () => user,
        onlineProvider: () => online,
        nowProvider: () => now,
        checkedDatesProvider: () async => dates,
        remote: remote,
      );
  Future<void> seed(
    int balance, {
    Map<String, int> inventory = const {},
    String? active,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      RewardShopService.localCacheKey(user),
      jsonEncode(
        RewardShopState(
          userId: user,
          balance: balance,
          inventory: inventory,
          activeTitleId: active,
        ).toJson(),
      ),
    );
  }

  void streak(int days, {bool includeToday = true}) {
    final today = RewardShopService.today(now);
    dates = {
      for (var i = includeToday ? 0 : 1; i < days + (includeToday ? 0 : 1); i++)
        today.subtract(Duration(days: i)),
    };
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    user = 'a';
    now = DateTime.utc(2026, 12, 25, 3);
    dates = {};
  });

  test(
    'wallet starts at zero and never imports XP or leaderboard score',
    () async {
      SharedPreferences.setMockInitialValues({
        'hoczita_xp_a': 900,
        'hoczita_total_score_a': 9999,
      });
      final wallet = service();
      expect((await wallet.load()).balance, 0);
      await wallet.grantRewardPoints(
        RewardSource.miniGame,
        eventId: 'g',
        stars: 3,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('hoczita_xp_a'), 900);
      expect(prefs.getInt('hoczita_total_score_a'), 9999);
    },
  );
  for (final stars in [1, 2, 3]) {
    test('a $stars-star mini-game earns exactly $stars points', () async {
      final result = await service().grantRewardPoints(
        RewardSource.miniGame,
        eventId: 'g',
        stars: stars,
      );
      expect(result.awardedPoints, stars);
      expect(result.state.balance, stars);
    });
  }
  test(
    'mini-game cap is 15, partial awards and capped retries persist',
    () async {
      final wallet = service();
      for (var i = 0; i < 14; i++) {
        await wallet.grantRewardPoints(RewardSource.miniGame, eventId: 'g$i');
      }
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.miniGame,
          eventId: 'partial',
          stars: 3,
        )).awardedPoints,
        1,
      );
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.miniGame,
          eventId: 'capped',
          stars: 3,
        )).status,
        RewardActionStatus.dailyCap,
      );
      now = now.add(const Duration(days: 1));
      expect(
        (await service().grantRewardPoints(
          RewardSource.miniGame,
          eventId: 'capped',
          stars: 3,
        )).status,
        RewardActionStatus.duplicate,
      );
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.miniGame,
          eventId: 'new-day',
          stars: 3,
        )).state.balance,
        18,
      );
    },
  );
  test(
    'OCR documents +3 and card sets +2 share the same 10-point cap',
    () async {
      final wallet = service();
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.ocrDocument,
          eventId: 'doc',
        )).awardedPoints,
        3,
      );
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.ocrCards,
          eventId: 'cards',
        )).awardedPoints,
        2,
      );
      for (var i = 0; i < 4; i++) {
        await wallet.grantRewardPoints(
          RewardSource.ocrDocument,
          eventId: 'doc$i',
        );
      }
      expect((await wallet.load()).balance, 10);
      now = now.add(const Duration(days: 1));
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.ocrDocument,
          eventId: 'doc',
        )).status,
        RewardActionStatus.duplicate,
      );
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.ocrCards,
          eventId: 'new-cards',
        )).state.balance,
        12,
      );
    },
  );
  test(
    'daily goal is +5 once per Vietnam day, regardless of caller key',
    () async {
      final wallet = service();
      await wallet.grantRewardPoints(RewardSource.dailyGoal, eventId: 'goal-a');
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.dailyGoal,
          eventId: 'goal-b',
        )).status,
        RewardActionStatus.duplicate,
      );
      now = DateTime.utc(2026, 12, 25, 17);
      expect(RewardShopService.dayKey(now), '2026-12-26');
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.dailyGoal,
          eventId: 'goal-a',
        )).state.balance,
        10,
      );
    },
  );
  test(
    'checkin +2 and milestone +5 are atomic and unique at days 7 and 14',
    () async {
      streak(7);
      final wallet = service();
      final seventh = await wallet.grantRewardPoints(
        RewardSource.checkin,
        eventId: 'checkin',
      );
      expect(seventh.awardedPoints, 7);
      expect(seventh.state.ledger, hasLength(2));
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.streakMilestone,
          eventId: 'manual',
        )).status,
        RewardActionStatus.duplicate,
      );
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.checkin,
          eventId: 'different',
        )).status,
        RewardActionStatus.duplicate,
      );
      now = now.add(const Duration(days: 1));
      streak(8);
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.checkin,
          eventId: 'day8',
        )).awardedPoints,
        2,
      );
      now = now.add(const Duration(days: 6));
      streak(14);
      expect(
        (await wallet.grantRewardPoints(
          RewardSource.checkin,
          eventId: 'day14',
        )).awardedPoints,
        7,
      );
    },
  );
  test(
    'yesterday streak alone cannot claim today checkin or milestone',
    () async {
      streak(7, includeToday: false);
      final wallet = service();
      expect((await wallet.load()).currentStreak, 7);
      for (final source in [
        RewardSource.checkin,
        RewardSource.streakMilestone,
      ]) {
        expect(
          (await wallet.grantRewardPoints(
            source,
            eventId: 'missing-today',
          )).status,
          RewardActionStatus.locked,
        );
      }
      expect((await wallet.load()).balance, 0);
    },
  );
  test(
    'wallet, inventory and title survive restart and stay isolated by user',
    () async {
      await seed(300);
      final wallet = service();
      await wallet.redeem('little_mathematician', idempotencyKey: 'title');
      var loaded = await service().load();
      expect(loaded.balance, 180);
      expect(loaded.activeTitleId, 'little_mathematician');
      user = 'b';
      expect((await wallet.load()).balance, 0);
      await wallet.grantRewardPoints(RewardSource.ocrCards, eventId: 'cards');
      expect((await wallet.load()).balance, 2);
      user = 'a';
      loaded = await wallet.load();
      expect(loaded.balance, 180);
      expect(loaded.inventory['little_mathematician'], 1);
    },
  );
  test(
    'parallel same-key redemptions debit once across service instances',
    () async {
      await seed(100);
      final results = await Future.wait(
        List.generate(
          20,
          (_) => service().redeem('math_hint', idempotencyKey: 'same'),
        ),
      );
      expect(
        results.where((r) => r.status == RewardActionStatus.success),
        hasLength(1),
      );
      final state = await service().load();
      expect(state.balance, 70);
      expect(state.inventory['math_hint'], 3);
      expect(state.ledger, hasLength(1));
    },
  );
  test(
    'parallel purchases never overspend; hints accumulate by quantity',
    () async {
      await seed(40);
      final wallet = service();
      final results = await Future.wait([
        wallet.redeem('math_hint', idempotencyKey: 'one'),
        wallet.redeem('math_hint', idempotencyKey: 'two'),
      ]);
      expect(results.last.status, RewardActionStatus.insufficientPoints);
      expect((await wallet.load()).balance, 10);
      await seed(100);
      await wallet.redeem('math_hint', idempotencyKey: 'three');
      final second = await wallet.redeem('math_hint', idempotencyKey: 'four');
      expect(second.state.inventory['math_hint'], 6);
      expect(second.state.balance, 40);
    },
  );
  test(
    'owned titles cannot be charged twice, and equipping costs nothing',
    () async {
      await seed(400);
      final wallet = service();
      await wallet.redeem('little_mathematician', idempotencyKey: 'one');
      expect(
        (await wallet.redeem(
          'little_mathematician',
          idempotencyKey: 'two',
        )).status,
        RewardActionStatus.alreadyOwned,
      );
      await wallet.redeem('word_collector', idempotencyKey: 'three');
      final equipped = await wallet.equip('little_mathematician');
      expect(equipped.state.balance, 130);
      expect(equipped.state.activeTitleId, 'little_mathematician');
      expect(
        (await wallet.equip('math_hint')).status,
        RewardActionStatus.notOwned,
      );
      expect(
        (await wallet.equip('streak_warrior')).status,
        RewardActionStatus.notOwned,
      );
    },
  );
  test(
    'streak title requires 7 days to buy, stays usable after a broken streak',
    () async {
      await seed(250);
      streak(6);
      final wallet = service();
      expect(
        (await wallet.redeem(
          'streak_warrior',
          idempotencyKey: 'locked',
        )).status,
        RewardActionStatus.locked,
      );
      expect((await wallet.load()).balance, 250);
      streak(7);
      expect(
        (await wallet.redeem(
          'streak_warrior',
          idempotencyKey: 'unlocked',
        )).state.balance,
        50,
      );
      dates = {};
      expect(
        (await wallet.equip('streak_warrior')).status,
        RewardActionStatus.success,
      );
      expect((await wallet.load()).balance, 50);
    },
  );
  test(
    'conflicting transaction key cannot change an already committed purchase',
    () async {
      await seed(100);
      final wallet = service();
      await wallet.redeem('math_hint', idempotencyKey: 'key');
      await expectLater(
        wallet.redeem('vocabulary_hint', idempotencyKey: 'key'),
        throwsA(isA<RewardShopException>()),
      );
      expect((await wallet.load()).balance, 70);
    },
  );
  test(
    'account switch during an awaited load cannot write to the new account',
    () async {
      final gate = Completer<Set<DateTime>>();
      final wallet = RewardShopService(
        userIdProvider: () => user,
        onlineProvider: () => false,
        checkedDatesProvider: () => gate.future,
      );
      final operation = wallet.load();
      // Allow the preferences read to reach the controlled native/data boundary.
      await Future<void>.delayed(Duration.zero);
      user = 'b';
      gate.complete({});
      await expectLater(operation, throwsA(isA<RewardShopException>()));
      expect((await service().load()).balance, 0);
    },
  );
  test(
    'online grant is server-managed and does not expose a mint RPC',
    () async {
      final remote = _Remote();
      final result = await service(online: true, remote: remote)
          .grantRewardPoints(
            RewardSource.miniGame,
            eventId: 'client-claim',
            stars: 3,
          );
      expect(result.status, RewardActionStatus.serverManaged);
      expect(result.awardedPoints, 0);
      expect(result.state.balance, 500);
      expect(remote.loads, 1);
      expect(remote.keys, isEmpty);
    },
  );
  test(
    'online catalog and RPC response are authoritative, not bundled prices',
    () async {
      final remote = _Remote();
      final online = RewardShopState(
        userId: 'a',
        isLocal: false,
        balance: 4,
        inventory: {'math_hint': 3},
        offers: [
          const RewardOffer(
            id: 'math_hint',
            name: 'Server offer',
            description: 'Catalog',
            price: 1,
            kind: RewardKind.hint,
            symbol: RewardSymbol.math,
            quantity: 3,
          ),
        ],
      );
      remote.state = online;
      final result = await service(
        online: true,
        remote: remote,
      ).redeem('math_hint', idempotencyKey: 'server-price');
      expect(result.state.balance, 4);
      expect(result.state.offers.single.price, 1);
      expect(remote.keys, ['server-price']);
    },
  );
  test(
    'lost remote acknowledgement retries the original key after restart',
    () async {
      await seed(100);
      final remote = _Remote();
      var attempts = 0;
      remote.onRedeem = (_, _) async {
        if (attempts++ == 0) {
          throw TimeoutException('response lost after commit');
        }
        return RewardShopAction(
          RewardActionStatus.duplicate,
          RewardShopState(
            userId: 'a',
            balance: 70,
            isLocal: false,
            inventory: {'math_hint': 3},
          ),
        );
      };
      await expectLater(
        service(
          online: true,
          remote: remote,
        ).redeem('math_hint', idempotencyKey: 'first'),
        throwsA(isA<RewardShopException>()),
      );
      expect(
        (await service().load()).balance,
        100,
        reason: 'No offline double-spend fallback',
      );
      final retry = await service(
        online: true,
        remote: remote,
      ).redeem('math_hint', idempotencyKey: 'new-key-after-restart');
      expect(remote.keys, ['first', 'first']);
      expect(retry.state.balance, 70);
    },
  );
  test(
    'network load fallback never merges local and server balances',
    () async {
      final remote = _Remote();
      final wallet = service(online: true, remote: remote);
      await wallet.load();
      remote.loadError = const SocketException('offline');
      expect((await wallet.load()).balance, 0);
      await wallet.grantRewardPoints(
        RewardSource.ocrDocument,
        eventId: 'offline-doc',
      );
      expect((await wallet.load()).balance, 3);
      remote.loadError = null;
      expect((await wallet.load()).balance, 500);
      expect((await service().load()).balance, 3);
    },
  );
  test(
    'permission/business failures never mint a local replacement wallet',
    () async {
      await seed(100);
      final remote = _Remote()
        ..onRedeem = (_, _) async {
          throw const RewardShopException('Server rejected transaction');
        };
      await expectLater(
        service(
          online: true,
          remote: remote,
        ).redeem('math_hint', idempotencyKey: 'denied'),
        throwsA(isA<RewardShopException>()),
      );
      final local = await service().load();
      expect(local.balance, 100);
      expect(local.inventory, isEmpty);
    },
  );
  test(
    'invalid stars, event IDs and offers leave the wallet unchanged',
    () async {
      final wallet = service();
      for (final stars in [0, 4]) {
        await expectLater(
          wallet.grantRewardPoints(
            RewardSource.miniGame,
            eventId: 'invalid',
            stars: stars,
          ),
          throwsArgumentError,
        );
      }
      await expectLater(
        wallet.grantRewardPoints(RewardSource.ocrDocument, eventId: ''),
        throwsArgumentError,
      );
      expect(
        (await wallet.redeem('invented', idempotencyKey: 'key')).status,
        RewardActionStatus.invalidOffer,
      );
      expect((await wallet.load()).balance, 0);
    },
  );
  test(
    'deterministic weekly model: maximum 229, casual 26, no random rewards',
    () async {
      var maximum = 0;
      for (var day = 0; day < 7; day++) {
        now = DateTime.utc(2026, 12, 19 + day, 3);
        streak(day + 1);
        final wallet = service();
        for (var i = 0; i < 8; i++) {
          maximum += (await wallet.grantRewardPoints(
            RewardSource.miniGame,
            eventId: 'game-$day-$i',
            stars: 3,
          )).awardedPoints;
          maximum += (await wallet.grantRewardPoints(
            RewardSource.ocrDocument,
            eventId: 'ocr-$day-$i',
          )).awardedPoints;
        }
        maximum += (await wallet.grantRewardPoints(
          RewardSource.dailyGoal,
          eventId: 'goal',
        )).awardedPoints;
        maximum += (await wallet.grantRewardPoints(
          RewardSource.checkin,
          eventId: 'checkin',
        )).awardedPoints;
      }
      expect(maximum, 229);
      user = 'casual';
      var casual = 0;
      for (var day = 0; day < 7; day++) {
        now = DateTime.utc(2026, 12, 19 + day, 3);
        streak(day + 1);
        final wallet = service();
        casual += (await wallet.grantRewardPoints(
          RewardSource.miniGame,
          eventId: 'game-$day',
        )).awardedPoints;
        casual += (await wallet.grantRewardPoints(
          RewardSource.checkin,
          eventId: 'checkin',
        )).awardedPoints;
      }
      expect(casual, 26);
    },
  );
  test(
    'SQL seed matches the bundled catalog prices, quantities and streak gate',
    () {
      final sql = File(
        'supabase/migrations/20261225_reward_shop_economy.sql',
      ).readAsStringSync();
      final rows = RegExp(
        r"\('([^']+)', '[^']*', '[^']*', (\d+), (\d+), '(hint|title)', '([^']+)', (\d+), (\d+)\)",
      ).allMatches(sql).toList();
      expect(rows, hasLength(rewardOffers.length));
      for (final offer in rewardOffers) {
        final row = rows.singleWhere((row) => row[1] == offer.id);
        expect(int.parse(row[2]!), offer.price);
        expect(int.parse(row[3]!), offer.quantity);
        expect(row[4], offer.kind.name);
        expect(row[5], offer.symbol.name);
        expect(int.parse(row[6]!), offer.minimumStreak);
      }
      expect(sql, contains('unique (user_id, idempotency_key)'));
      expect(sql, contains('where id = v_user for update'));
      expect(
        sql,
        contains(
          'from public, anon, authenticated;\ngrant execute on function public.grant_reward_points',
        ),
      );
    },
  );
}
